using System;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Linq;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Security.Cryptography;
using System.IO.Compression;
using System.Collections.Generic;
namespace PbaCommunity {
 public class Updates {
  public readonly string Cache; public readonly string PublicKey; readonly HttpClient http; public byte[] LastManifest,LastSignature; readonly Dictionary<ReleaseManifest,byte[][]> verified=new Dictionary<ReleaseManifest,byte[][]>();
  public Updates(string cache,string key):this(cache,key,null){}
  public Updates(string cache,string key,HttpMessageHandler handler) {Cache=cache;PublicKey=key;Directory.CreateDirectory(cache);http=handler==null?new HttpClient(new HttpClientHandler{AllowAutoRedirect=false}):new HttpClient(handler);http.Timeout=TimeSpan.FromSeconds(90);http.DefaultRequestHeaders.UserAgent.ParseAdd("PBA-Community-Launcher/"+BuildInfo.Version);http.DefaultRequestHeaders.Accept.ParseAdd("application/vnd.github+json");}
  async Task<HttpResponseMessage> Request(string url,CancellationToken ct){for(int i=0;i<6;i++){Https(url);var response=await http.GetAsync(url,HttpCompletionOption.ResponseHeadersRead,ct);int code=(int)response.StatusCode;if(code!=301&&code!=302&&code!=303&&code!=307&&code!=308)return response;var location=response.Headers.Location;response.Dispose();Util.Require(location!=null,"Redirect without location");url=new Uri(new Uri(url),location).AbsoluteUri;}throw new IOException("Too many HTTPS redirects");}
  public ReleaseManifest Verify(byte[] raw,byte[] signature) {Util.Require(raw.Length<1024*1024,"Manifest too large");using(var rsa=new RSACryptoServiceProvider()){rsa.FromXmlString(PublicKey);Util.Require(rsa.VerifyData(raw,CryptoConfig.MapNameToOID("SHA256"),signature),"Manifest signature invalid");}var m=Json.Codec.Deserialize<ReleaseManifest>(Encoding.UTF8.GetString(raw));Util.Require(m.schema==1&&m.channel!=null&&m.compatible_bases!=null&&m.packages!=null&&m.installed_packs!=null,"Unsupported manifest");new SemVer(m.mod_version);new SemVer(m.launcher_version);new SemVer(m.min_client);Util.Require(new SemVer("2.5.0").CompareTo(new SemVer(m.min_client))>=0,"Client update required");Util.Require(m.protocol=="pba-consolidation-2.4","Incompatible multiplayer protocol");Util.Require(m.channel=="alpha"||m.channel=="stable","Unknown channel");Util.Require(m.dependencies!=null&&m.dependencies.Length==0,"Patch dependencies unsupported: standalone delta required");foreach(var p in m.packages){Util.Require(p.size>0&&p.size<256*1024*1024&&System.Text.RegularExpressions.Regex.IsMatch(p.sha256??"","^[a-f0-9]{64}$"),"Invalid package");if(!String.IsNullOrEmpty(p.url))Https(p.url);}LastManifest=raw;LastSignature=signature;verified[m]=new[]{raw,signature};return m;}
  public static void Https(string url) {Uri u;Util.Require(Uri.TryCreate(url,UriKind.Absolute,out u)&&u.Scheme=="https"&&u.UserInfo=="","HTTPS URL required");}
  async Task<byte[]> GetSmall(string url,CancellationToken ct) {Https(url);using(var r=await Request(url,ct)){if((int)r.StatusCode==403||(int)r.StatusCode==429)throw new HttpRequestException("GitHub indisponível ou limite da API atingido. Tente novamente depois; instalação preservada.");if((int)r.StatusCode==404)throw new HttpRequestException("GitHub: repositório ou asset não disponível (privado, inexistente ou release incompleta).");r.EnsureSuccessStatusCode();Https(r.RequestMessage.RequestUri.AbsoluteUri);using(var s=await r.Content.ReadAsStreamAsync())using(var b=new MemoryStream()){byte[] block=new byte[8192];int n;while((n=await s.ReadAsync(block,0,block.Length,ct))>0){Util.Require(b.Length+n<=1024*1024,"Metadata too large");b.Write(block,0,n);}return b.ToArray();}}}
  public async Task<ReleaseManifest> Latest(string repo,string channel,string baseHash,CancellationToken ct) {
   Util.Require(System.Text.RegularExpressions.Regex.IsMatch(repo??"","^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$"),"Configure GitHub owner/repository");var url="https://api.github.com/repos/"+repo+"/releases?per_page=50";var all=new List<ReleaseManifest>();
   // Bounded pagination; asset names form the public signed release contract.
   for(int page=1;page<=4;page++) {var raw=await GetSmall(url+"&page="+page,ct);var releases=Json.Codec.DeserializeObject(Encoding.UTF8.GetString(raw)) as object[];if(releases==null||releases.Length==0)break;
    foreach(Dictionary<string,object> release in releases) {if((bool)release["draft"]||channel=="stable"&&(bool)release["prerelease"])continue;var assets=(object[])release["assets"];string manifest=null,sig=null;foreach(Dictionary<string,object> asset in assets){if((string)asset["name"]=="pba-update.json")manifest=(string)asset["browser_download_url"];if((string)asset["name"]=="pba-update.sig")sig=(string)asset["browser_download_url"];}if(manifest==null||sig==null)continue;
     var m=Verify(await GetSmall(manifest,ct),Convert.FromBase64String(Encoding.ASCII.GetString(await GetSmall(sig,ct)).Trim()));if(m.packages.Any(p=>String.IsNullOrEmpty(p.url)))throw new IOException("Release incompleta: URL HTTPS do pacote ausente no manifesto assinado.");if((channel=="alpha"||m.channel=="stable")&&m.compatible_bases.Any(b=>b.pck_sha256==baseHash))all.Add(m);
    }
   }Util.Require(all.Count>0,"Nenhuma release assinada compatível: publique pba-update.json, pba-update.sig e o ZIP indicado no manifesto; uma tag ou ZIP isolado não basta.");var selected=all.OrderByDescending(m=>new SemVer(m.mod_version)).ThenByDescending(m=>new SemVer(m.launcher_version)).First();LastManifest=verified[selected][0];LastSignature=verified[selected][1];return selected;
  }
  public async Task<string> Download(Package p,Action<string> progress,CancellationToken ct) {
   var final=Path.Combine(Cache,p.sha256+".zip");if(File.Exists(final)&&new FileInfo(final).Length==p.size&&Util.HashFile(final)==p.sha256)return final;
   var tmp=final+".partial";try {Https(p.url);using(var r=await Request(p.url,ct)){r.EnsureSuccessStatusCode();Https(r.RequestMessage.RequestUri.AbsoluteUri);using(var s=await r.Content.ReadAsStreamAsync())using(var f=new FileStream(tmp,FileMode.Create,FileAccess.Write,FileShare.None,65536,true)){var b=new byte[65536];long total=0;int n;while((n=await s.ReadAsync(b,0,b.Length,ct))>0){total+=n;Util.Require(total<=p.size,"Package exceeds signed size");await f.WriteAsync(b,0,n,ct);progress((100*total/p.size)+"% ("+total+"/"+p.size+")");}f.Flush(true);Util.Require(total==p.size,"Incomplete download");}}Util.Require(Util.HashFile(tmp)==p.sha256,"Package checksum invalid");if(File.Exists(final))File.Delete(final);File.Move(tmp,final);return final;}catch{if(File.Exists(tmp))File.Delete(tmp);throw;}
  }
  public static void Extract(string archive,string target) {
   Directory.CreateDirectory(target);using(var zip=ZipFile.OpenRead(archive)){Util.Require(zip.Entries.Count<2000,"Too many files");long total=0;var seen=new HashSet<string>(StringComparer.OrdinalIgnoreCase);foreach(var e in zip.Entries){var dest=Util.Inside(target,e.FullName);Util.Require(seen.Add(dest),"Duplicate path");total+=e.Length;Util.Require(total<256*1024*1024&&e.Length<128*1024*1024,"Expanded package too large");Util.Require((e.ExternalAttributes>>16&0xF000)!=0xA000,"Symlink refused");if(e.FullName.EndsWith("/")){Directory.CreateDirectory(dest);continue;}Directory.CreateDirectory(Path.GetDirectoryName(dest));using(var s=e.Open())using(var f=new FileStream(dest,FileMode.CreateNew))s.CopyTo(f);}}
  }
 }
}
