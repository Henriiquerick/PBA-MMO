using System;
using System.IO;
using System.Threading.Tasks;
using System.Collections.Generic;
using PbaCommunity;
public static class InstallTest {
 public static int Main(string[] args){try{Run(args).GetAwaiter().GetResult();return 0;}catch(Exception e){Console.WriteLine(e);return 1;}}
 static async Task Run(string[] a){var zip=Path.GetFullPath(a[0]);var original=Path.GetFullPath(a[1]);var store=Path.GetFullPath(a[2]);var fixture=Path.GetFullPath(a[3]);var manifest=Json.Read<ReleaseManifest>(a[4]);Util.Require(!Directory.Exists(store),"Fresh lab required");
 var translated=await Installation.Install(zip,original,store,"",true,manifest,s=>{});Util.Require(Installation.Inspect(translated)=="modified-verified","Translation install");
 var previous=Path.Combine(store,"synthetic-previous");var to=Path.Combine(previous,"userdata","coop");foreach(var file in Directory.GetFiles(fixture,"*",SearchOption.AllDirectories)){var rel=file.Substring(fixture.Length).TrimStart('\\');var dest=Path.Combine(to,rel);Directory.CreateDirectory(Path.GetDirectoryName(dest));File.Copy(file,dest);}
 var first=await Installation.Install(zip,original,store,previous,false,manifest,s=>{});var firstProfile=Directory.GetFiles(Path.Combine(first,"userdata"),"profile.json",SearchOption.AllDirectories)[0];var saved=Util.HashFile(firstProfile);
 manifest.mod_version="2.5.0-alpha.2";var second=await Installation.Install(zip,original,store,first,false,manifest,s=>{});var secondProfile=Directory.GetFiles(Path.Combine(second,"userdata"),"profile.json",SearchOption.AllDirectories)[0];Util.Require(Util.HashFile(firstProfile)==saved&&Util.HashFile(secondProfile)==saved,"Saves changed");
 var before=File.ReadAllText(Path.Combine(store,"active.json"));manifest.mod_version="2.5.0-alpha.3";manifest.installed_packs["coop"]=new string('0',64);bool failed=false;try{await Installation.Install(zip,original,store,second,false,manifest,s=>{});}catch{failed=true;}Util.Require(failed&&before==File.ReadAllText(Path.Combine(store,"active.json")),"Failed update activated");
 Util.Require(Installation.Rollback(store)==first&&Util.HashFile(firstProfile)==saved&&Util.HashFile(secondProfile)==saved,"Rollback touched saves");
 var nativeData=Path.Combine(store,"native-solo");var nativeUser=Path.Combine(nativeData,"Godot","app_userdata","Pok\u00e9mon Battle Advanced");Directory.CreateDirectory(nativeUser);File.Copy(a[5],Path.Combine(nativeUser,"save.json"));var priorData=Environment.GetEnvironmentVariable("APPDATA");var priorSilent=Environment.GetEnvironmentVariable("PBA_AGENT_SILENT");Environment.SetEnvironmentVariable("APPDATA",nativeData);Environment.SetEnvironmentVariable("PBA_AGENT_SILENT","1");try{await Installation.RunPS(Path.Combine(translated,"Jogar.ps1"),"-Modo original -Validar",s=>{});await Installation.RunPS(Path.Combine(first,"Jogar.ps1"),"-Modo offline -Validar",s=>{});}finally{Environment.SetEnvironmentVariable("APPDATA",priorData);Environment.SetEnvironmentVariable("PBA_AGENT_SILENT",priorSilent);}
 Util.Require(Json.Read<Dictionary<string,object>>(Path.Combine(nativeUser,"solo_result.json"))["passed"].Equals(true),"Native solo failed");
 Json.Write(Path.Combine(store,"result.json"),new {passed=true,translation_install=true,full_install=true,simulated_two_versions_same_payload=true,failed_update_keeps_active=true,rollback=true,old_and_new_profiles_unchanged=true,native_solo_launch=true,coop_offline_launch=true,original_sha256=Util.HashFile(Path.Combine(original,"PokemonBattleAdvanced.pck"))});Console.WriteLine("Installation integration PASS");
 }
}
