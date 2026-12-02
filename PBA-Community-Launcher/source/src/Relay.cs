using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Net.Security;
using System.Security.Authentication;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Collections.Generic;
using System.Diagnostics;
namespace PbaCommunity {
 public class ServerConfig {public string bind="0.0.0.0",certificate_thumbprint="",protocol="pba-consolidation-2.4",min_client="2.5.0",code_salt="",code_hash="",code_protected="",code_expires="";public bool code_required=true;public int auth_epoch=0,port=44330,max_connections=16,max_rooms=4,idle_seconds=60;public Dictionary<string,Invite> invites=new Dictionary<string,Invite>();}
 public class Invite {public string token_sha256,room,role,display_name;public int epoch;public bool enabled=true;}
 public class Hello {public string op="join",protocol="pba-consolidation-2.4",client="2.5.0",identity,token,room,role,display_name,access_code;}
 public static class Wire {
  public static byte[] Read(Stream s,int max) {var b=new byte[4];Exact(s,b);int n=IPAddress.NetworkToHostOrder(BitConverter.ToInt32(b,0));Util.Require(n>0&&n<=max,"Invalid frame length");b=new byte[n];Exact(s,b);return b;}
  public static void Exact(Stream s,byte[] b) {int at=0;while(at<b.Length){int n=s.Read(b,at,b.Length-at);if(n==0)throw new EndOfStreamException();at+=n;}}
  public static void Send(Stream s,byte[] b) {lock(s){var n=BitConverter.GetBytes(IPAddress.HostToNetworkOrder(b.Length));s.Write(n,0,4);s.Write(b,0,b.Length);s.Flush();}}
  public static byte[] Text(string s){return Encoding.UTF8.GetBytes(s);}
  public static string Status(LauncherSettings c) {using(var tcp=Connect(c))using(var ssl=Secure(tcp,c)){Wire.Send(ssl,Text(Json.Codec.Serialize(new Hello{op="status"})));return Encoding.UTF8.GetString(Read(ssl,4096));}}
  public static TcpClient Connect(LauncherSettings c) {var tcp=new TcpClient();var task=tcp.ConnectAsync(c.server,c.port);if(!task.Wait(10000)){tcp.Close();throw new IOException("Server timeout");}tcp.NoDelay=true;tcp.ReceiveTimeout=15000;tcp.SendTimeout=15000;return tcp;}
  public static SslStream Secure(TcpClient tcp,LauncherSettings c) {Util.Require(c.pin!=null&&c.pin.Length==64,"Configure trusted certificate SHA256 from operator");var ssl=new SslStream(tcp.GetStream(),false,(sender,cert,chain,error)=>cert!=null&&Util.Equal(Util.Hash(cert.GetRawCertData()),c.pin.ToLowerInvariant())&&DateTime.UtcNow>=DateTime.Parse(cert.GetEffectiveDateString()).ToUniversalTime()&&DateTime.UtcNow<=DateTime.Parse(cert.GetExpirationDateString()).ToUniversalTime());ssl.ReadTimeout=15000;ssl.WriteTimeout=15000;ssl.AuthenticateAsClient(c.server,null,SslProtocols.Tls12,false);return ssl;}
 }
 public class RelayServer {
  class Peer {public SslStream Stream;public TcpClient Tcp;public string Role,Room,Id,Name;public long Bytes;public DateTime Connected=DateTime.UtcNow;}
  class Room {public Peer Host,Guest;public string HostId,GuestId;public DateTime HostHold,GuestHold;}
  readonly object gate=new object();readonly Dictionary<string,Room> rooms=new Dictionary<string,Room>();readonly SemaphoreSlim slots;readonly ServerConfig cfg;readonly string logs;readonly Accounts accounts;long packets,bytes;
  public RelayServer(ServerConfig c,string l):this(c,l,null){}
  public RelayServer(ServerConfig c,string l,string configPath){cfg=c;logs=l;accounts=new Accounts(c,configPath);Directory.CreateDirectory(l);Util.Require(c.code_required||IPAddress.IsLoopback(IPAddress.Parse(c.bind)),"Modo sem código exige bind127.0.0.1.");Util.Require(c.port>1023&&c.port<65536&&c.max_connections>0&&c.max_connections<=64&&c.max_rooms>0&&c.max_rooms<=32,"Invalid server limits");slots=new SemaphoreSlim(c.max_connections);new SemVer(c.min_client);}
  public void Run() {
   X509Certificate2 cert=null;using(var store=new X509Store(StoreName.My,StoreLocation.CurrentUser)){store.Open(OpenFlags.ReadOnly);foreach(var c in store.Certificates)if(c.Thumbprint==cfg.certificate_thumbprint)cert=c;}
   Util.Require(cert!=null&&cert.HasPrivateKey,"Install server certificate for this Windows account");var listener=new TcpListener(IPAddress.Parse(cfg.bind),cfg.port);listener.Start(cfg.max_connections);Console.WriteLine("Relay TLS listening "+cfg.bind+":"+cfg.port+"; client host retains authority");
   using(var statusTimer=new Timer(o=>WriteStatus(),null,0,2000)){while(true){var tcp=listener.AcceptTcpClient();if(!slots.Wait(0)){tcp.Close();continue;}Task.Run(()=>Serve(tcp,cert));}}
  }
  void Serve(TcpClient tcp,X509Certificate2 cert) {
   Peer peer=null;string session=null;SslStream stream=null;try {
    tcp.NoDelay=true;tcp.ReceiveTimeout=10000;tcp.SendTimeout=10000;var ssl=new SslStream(tcp.GetStream(),false);{stream=ssl;ssl.ReadTimeout=10000;ssl.WriteTimeout=10000;ssl.AuthenticateAsServer(cert,false,SslProtocols.Tls12,false);
     var h=Json.Codec.Deserialize<Hello>(Encoding.UTF8.GetString(Wire.Read(ssl,4096)));Util.Require(h!=null,"Missing hello");if(h.op=="status"){Wire.Send(ssl,Wire.Text(Json.Codec.Serialize(new {service="pba-relay",version="0.1.1",protocol=cfg.protocol,min_client=cfg.min_client,authority="client-host",rooms=RoomCount(),simple_access=true,code_required=cfg.code_required})));return;}
     if(h.protocol!=cfg.protocol||new SemVer(h.client).CompareTo(new SemVer(cfg.min_client))<0){Wire.Send(ssl,Wire.Text("{\"error\":\"VERSION\"}"));return;}
     if(h.op=="enroll"){try{var token=accounts.Enroll(h,((IPEndPoint)tcp.Client.RemoteEndPoint).Address);Wire.Send(ssl,Wire.Text(Json.Codec.Serialize(new {token=token})));}catch(AccessError e){Wire.Send(ssl,Wire.Text(Json.Codec.Serialize(new {error=e.Code})));}return;}
     if(h.op!="join"&&h.op!="join_auto")throw new AccessError("VERSION");var invite=accounts.Authorize(h);bool automatic=h.op=="join_auto";if(automatic){h.room="default";h.role="auto";}else Util.Require(h.room==invite.room&&h.role==invite.role&&(h.role=="host"||h.role=="guest"),"Invalid legacy role");
     Util.Require(System.Text.RegularExpressions.Regex.IsMatch(h.room??"","^[a-zA-Z0-9_-]{1,40}$"),"Invalid room");
     peer=new Peer{Stream=ssl,Tcp=tcp,Role=h.role,Room=h.room,Id=h.identity,Name=invite.display_name??"Jogador"};lock(gate){Room r;if(!rooms.TryGetValue(h.room,out r)){Util.Require(rooms.Count<cfg.max_rooms,"Room limit");r=new Room();rooms[h.room]=r;}if(r.Host==null&&r.Guest==null&&r.HostHold<DateTime.UtcNow&&r.GuestHold<DateTime.UtcNow){r.HostId=null;r.GuestId=null;}
      if(automatic){if(r.Host!=null&&r.HostId==peer.Id||r.Guest!=null&&r.GuestId==peer.Id)throw new AccessError("ROOM_FULL");if(r.HostId==peer.Id&&r.Host==null)h.role="host";else if(r.GuestId==peer.Id&&r.Guest==null)h.role="guest";else if(r.Host==null&&(r.HostId==null||r.HostHold<DateTime.UtcNow)&&r.Guest==null)h.role="host";else if(r.Guest==null&&(r.GuestId==null||r.GuestHold<DateTime.UtcNow))h.role="guest";else throw new AccessError("ROOM_FULL");}
      if(h.role=="host"?r.Host!=null:r.Guest!=null)throw new AccessError("ROOM_FULL");peer.Role=h.role;Wire.Send(ssl,automatic?Wire.Text(Json.Codec.Serialize(new {ready=true,role=h.role,room=h.room})):Wire.Text("READY"));if(h.role=="host"){r.Host=peer;r.HostId=peer.Id;}else{r.Guest=peer;r.GuestId=peer.Id;}}
     session=Path.Combine(logs,h.room+"-"+DateTime.UtcNow.ToString("yyyyMMdd-HHmmss-fff")+"-"+Guid.NewGuid().ToString("N").Substring(0,6)+".json");ssl.ReadTimeout=cfg.idle_seconds*1000;var window=Stopwatch.StartNew();int rateBytes=0,ratePackets=0;
     while(true){var data=Wire.Read(ssl,65507);if(data.Length==1&&data[0]==0){Wire.Send(ssl,new byte[]{0});continue;}rateBytes+=data.Length;ratePackets++;if(window.ElapsedMilliseconds>=1000){rateBytes=data.Length;ratePackets=1;window.Restart();}Util.Require(rateBytes<=1024*1024&&ratePackets<=1500,"Rate exceeded");Peer other=null;lock(gate){Room r;if(rooms.TryGetValue(peer.Room,out r))other=peer.Role=="host"?r.Guest:r.Host;}if(other!=null)Wire.Send(other.Stream,data);peer.Bytes+=data.Length;Interlocked.Add(ref bytes,data.Length);Interlocked.Increment(ref packets);}
    }
   }catch(AccessError e){try{if(stream!=null)Wire.Send(stream,Wire.Text(Json.Codec.Serialize(new {error=e.Code})));}catch{}Console.WriteLine("Access rejected: "+e.Code);}catch(Exception e){Console.WriteLine("Connection ended: "+e.GetType().Name);}finally{
    if(peer!=null){Peer abortGuest=null;lock(gate){Room r;if(rooms.TryGetValue(peer.Room,out r)){if(r.Host==peer){r.Host=null;r.HostHold=DateTime.UtcNow.AddSeconds(30);abortGuest=r.Guest;}if(r.Guest==peer){r.Guest=null;r.GuestHold=DateTime.UtcNow.AddSeconds(30);}}}if(abortGuest!=null)abortGuest.Tcp.Close();
     if(session!=null)Json.Write(session,new {room=peer.Room,role=peer.Role,bytes=peer.Bytes,duration_seconds=(DateTime.UtcNow-peer.Connected).TotalSeconds,total_frames=Interlocked.Read(ref packets),total_bytes=Interlocked.Read(ref bytes)});
    }if(stream!=null)stream.Dispose();tcp.Close();slots.Release();
   }
  }
  int RoomCount(){lock(gate)return rooms.Count;}
  void WriteStatus(){try{lock(gate){var players=new List<object>();foreach(var r in rooms.Values){if(r.Host!=null)players.Add(new {name=r.Host.Name,role="host"});if(r.Guest!=null)players.Add(new {name=r.Guest.Name,role="guest"});}Json.Write(Path.Combine(Path.GetDirectoryName(logs),"admin-status.json"),new {updated=DateTime.UtcNow.ToString("o"),players=players,bytes=Interlocked.Read(ref bytes),frames=Interlocked.Read(ref packets)});}}catch{}}
 }
 public static class Bridge {
  public static void Run(LauncherSettings c,int udpPort,string readyFile) {
   using(var tcp=Wire.Connect(c))using(var ssl=Wire.Secure(tcp,c)) {
    var h=new Hello{op=c.role=="auto"?"join_auto":"join",identity=c.identity,token=Util.Unprotect(c.secret),room=c.room,role=c.role};Wire.Send(ssl,Wire.Text(Json.Codec.Serialize(h)));var reply=Wire.Read(ssl,4096);if(c.role=="auto")c.role=(string)Access.Reply(reply)["role"];else Util.Require(Encoding.UTF8.GetString(reply)=="READY","Invitation rejected");h.token=null;ssl.ReadTimeout=60000;
    using(var udp=new UdpClient(new IPEndPoint(IPAddress.Loopback,c.role=="guest"?udpPort:0))){
    IPEndPoint endpoint=c.role=="host"?new IPEndPoint(IPAddress.Loopback,udpPort):null;var endpointGate=new object();
    using(var timer=new Timer(o=>{try{Wire.Send(ssl,new byte[]{0});}catch{tcp.Close();}},null,5000,5000)) {
     var sender=Task.Run(()=>{try {while(true){var from=new IPEndPoint(IPAddress.Any,0);var data=udp.Receive(ref from);if(!IPAddress.IsLoopback(from.Address))continue;lock(endpointGate){if(c.role=="host"&&from.Port!=udpPort)continue;if(endpoint==null)endpoint=from;if(!endpoint.Equals(from))continue;}Wire.Send(ssl,data);}}catch{tcp.Close();}});
     if(readyFile!=null)Json.Write(readyFile,new {ready=true,port=udpPort,role=c.role});try{while(true){var data=Wire.Read(ssl,65507);if(data.Length==1&&data[0]==0)continue;lock(endpointGate){if(endpoint!=null)udp.Send(data,data.Length,endpoint);}}}finally{udp.Close();tcp.Close();try{sender.Wait(2000);}catch{}}
    }
   }}
  }
 }
 public static class ServerMain {
  public static int Main(string[] args) {try {if(args.Length==2&&args[0]=="--status"){Console.WriteLine(Wire.Status(Json.Read<LauncherSettings>(args[1])));return 0;}if(args.Length>=4&&args[0]=="--bridge"){try{Bridge.Run(Json.Read<LauncherSettings>(args[1]),int.Parse(args[2]),args[3]);}catch(Exception e){Json.Write(args[3],new {ready=false,error=Access.Friendly(e)});throw;}return 0;}Util.Require(args.Length==1,"Usage: PBA-Relay.exe server.json");var folder=Path.Combine(Path.GetDirectoryName(Path.GetFullPath(args[0])),"logs");Directory.CreateDirectory(folder);var logStream=File.AppendText(Path.Combine(folder,"server-"+DateTime.UtcNow.ToString("yyyyMMdd-HHmmss-fff")+".log"));logStream.AutoFlush=true;var writer=TextWriter.Synchronized(logStream);Console.SetOut(writer);Console.SetError(writer);new RelayServer(Json.Read<ServerConfig>(args[0]),Path.Combine(Path.GetDirectoryName(Path.GetFullPath(args[0])),"logs"),Path.GetFullPath(args[0])).Run();return 0;}catch(Exception e){Console.Error.WriteLine(e.Message);return 1;}}
 }
}
