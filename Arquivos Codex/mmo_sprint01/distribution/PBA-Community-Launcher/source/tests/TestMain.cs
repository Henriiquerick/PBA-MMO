using System;
using System.IO;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Security.Cryptography;
using System.Collections.Generic;
using System.IO.Compression;
using PbaCommunity;
class Fake : HttpMessageHandler {
 public int Calls;public Func<HttpRequestMessage,CancellationToken,Task<HttpResponseMessage>> Handle;
 protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage r,CancellationToken ct){Calls++;return Handle(r,ct);}
 public static Task<HttpResponseMessage> Reply(HttpRequestMessage r,byte[] data,HttpStatusCode code=HttpStatusCode.OK){return Task.FromResult(new HttpResponseMessage(code){RequestMessage=r,Content=new ByteArrayContent(data)});}
}
public static class TestMain {
 static List<string> passed=new List<string>();static void Check(bool v,string name){Util.Require(v,name);passed.Add(name);}
 static void Reject(Action a,string name){bool failed=false;try{a();}catch{failed=true;}Check(failed,name);}
 static byte[] Bytes(string s){return Encoding.UTF8.GetBytes(s);}
 static ReleaseManifest Manifest(string version,string channel){return new ReleaseManifest{schema=1,mod_version=version,launcher_version="0.1.0",protocol="pba-consolidation-2.4",min_client="2.5.0",channel=channel,notes="synthetic",dependencies=new string[0],compatible_bases=new[]{new BaseBuild{version="0.6.2a",pck_sha256=Installation.OriginalHash,exe_sha256=Installation.ExeHash}},installed_packs=new Dictionary<string,string>(),packages=new Package[0]};}
 public static int Main(string[] args){try{Run(args[0]).GetAwaiter().GetResult();return 0;}catch(Exception e){Console.WriteLine(e);return 1;}}
 static async Task Run(string path){Directory.CreateDirectory(path);using(var rsa=new RSACryptoServiceProvider(2048)){rsa.PersistKeyInCsp=false;var fake=new Fake();var updater=new Updates(Path.Combine(path,"cache"),rsa.ToXmlString(false),fake);Func<ReleaseManifest,byte[]> raw=m=>Bytes(Json.Codec.Serialize(m));Func<byte[],byte[]> sign=b=>rsa.SignData(b,CryptoConfig.MapNameToOID("SHA256"));
 Check(new SemVer("2.10.0").CompareTo(new SemVer("2.9.0"))>0,"numeric_semver");Check(new SemVer("2.5.0-alpha.10").CompareTo(new SemVer("2.5.0-alpha.2"))>0,"prerelease_numeric");Check(new SemVer("2.5.0").CompareTo(new SemVer("2.5.0-alpha.10"))>0,"stable_after_alpha");Reject(()=>new SemVer("2.5"),"invalid_semver");
 var m1=Manifest("2.5.0","stable");var a=raw(m1);Check(updater.Verify(a,sign(a)).mod_version=="2.5.0","valid_signature");var bad=(byte[])a.Clone();bad[10]^=1;Reject(()=>updater.Verify(bad,sign(a)),"tampered_manifest");var mBad=Manifest("2.6.0","alpha");mBad.protocol="wrong";var bb=raw(mBad);Reject(()=>updater.Verify(bb,sign(bb)),"protocol_mismatch");
 var alpha=raw(Manifest("2.6.0-alpha.2","alpha"));var stable=raw(m1);var releases=Bytes("[{\"draft\":false,\"prerelease\":true,\"assets\":[{\"name\":\"pba-update.json\",\"browser_download_url\":\"https://test.invalid/a\"},{\"name\":\"pba-update.sig\",\"browser_download_url\":\"https://test.invalid/as\"}]},{\"draft\":false,\"prerelease\":false,\"assets\":[{\"name\":\"pba-update.json\",\"browser_download_url\":\"https://test.invalid/b\"},{\"name\":\"pba-update.sig\",\"browser_download_url\":\"https://test.invalid/bs\"}]}] ");
 fake.Handle=(r,ct)=>Fake.Reply(r,r.RequestUri.AbsolutePath=="/a"?alpha:r.RequestUri.AbsolutePath=="/as"?Bytes(Convert.ToBase64String(sign(alpha))):r.RequestUri.AbsolutePath=="/b"?stable:r.RequestUri.AbsolutePath=="/bs"?Bytes(Convert.ToBase64String(sign(stable))):r.RequestUri.Query.Contains("page=2")?Bytes("[]"):releases);
 Check((await updater.Latest("tester/project","alpha",Installation.OriginalHash,CancellationToken.None)).mod_version=="2.6.0-alpha.2","release_prerelease_channel");Check((await updater.Latest("tester/project","stable",Installation.OriginalHash,CancellationToken.None)).mod_version=="2.5.0","stable_excludes_prerelease");
 var content=Bytes("package test");var p=new Package{kind="mod",url="https://test.invalid/file",sha256=Util.Hash(content),size=content.Length};fake.Handle=(r,ct)=>Fake.Reply(r,content);var file=await updater.Download(p,s=>{},CancellationToken.None);int calls=fake.Calls;await updater.Download(p,s=>{},CancellationToken.None);Check(fake.Calls==calls&&File.ReadAllText(file)=="package test","download_cache");File.Delete(file);
 fake.Handle=(r,ct)=>Fake.Reply(r,Bytes("bad package!"));bool corrupt=false;try{await updater.Download(p,s=>{},CancellationToken.None);}catch{corrupt=true;}Check(corrupt&&!File.Exists(file)&&!File.Exists(file+".partial"),"corrupt_download_refused");
 var cancel=new CancellationTokenSource();fake.Handle=async(r,ct)=>{await Task.Delay(2000,ct);return await Fake.Reply(r,content);};cancel.CancelAfter(20);bool cancelled=false;try{await updater.Download(p,s=>{},cancel.Token);}catch(OperationCanceledException){cancelled=true;}Check(cancelled&&!File.Exists(file),"cancelled_download");fake.Handle=(r,ct)=>Fake.Reply(r,content);await updater.Download(p,s=>{},CancellationToken.None);Check(File.Exists(file),"retry_after_cancel");
 File.Delete(file);fake.Handle=(r,ct)=>Fake.Reply(r,Bytes("tiny"));bool truncated=false;try{await updater.Download(p,s=>{},CancellationToken.None);}catch{truncated=true;}Check(truncated&&!File.Exists(file),"incomplete_download_refused");
 fake.Handle=(r,ct)=>{var response=new HttpResponseMessage(HttpStatusCode.Redirect){RequestMessage=r};response.Headers.Location=new Uri("http://test.invalid/unsafe");return Task.FromResult(response);};int initialCalls=fake.Calls;bool redirect=false;try{await updater.Download(p,s=>{},CancellationToken.None);}catch{redirect=true;}Check(redirect&&fake.Calls==initialCalls+1,"https_downgrade_never_requested");
 fake.Handle=(r,ct)=>Fake.Reply(r,Bytes("rate limited"),HttpStatusCode.Forbidden);bool limited=false;try{await updater.Latest("tester/project","alpha",Installation.OriginalHash,CancellationToken.None);}catch(HttpRequestException){limited=true;}Check(limited,"api_rate_limit_preserves_files");
 var z=Path.Combine(path,"malicious.zip");using(var zip=ZipFile.Open(z,ZipArchiveMode.Create)){using(var w=new StreamWriter(zip.CreateEntry("../escape").Open()))w.Write("bad");}Reject(()=>Updates.Extract(z,Path.Combine(path,"extract")),"zip_slip_refused");Reject(()=>Util.Inside(path,"C:/escape"),"absolute_path_refused");
 Reject(()=>Util.Inside(path,".. /escape"),"windows_trim_escape_refused");Reject(()=>Util.Inside(path,"NUL.txt"),"windows_device_refused");Check(Installation.Inspect(Path.Combine(path,"missing"))=="missing","first_run_no_game");var wrong=Path.Combine(path,"wrong");Directory.CreateDirectory(wrong);File.WriteAllText(Path.Combine(wrong,"PokemonBattleAdvanced.exe"),"not supported");Check(Installation.Inspect(wrong)=="incompatible","wrong_game_refused");
 Check(Util.Unprotect(Util.Protect("synthetic-secret"))=="synthetic-secret","credential_dpapi_roundtrip");
 Json.Write(Path.Combine(path,"result.json"),new {passed=true,cases=passed,scope="unit_with_injected_http_no_public_github"});Console.WriteLine("Core tests PASS: "+passed.Count);
 }}
}
