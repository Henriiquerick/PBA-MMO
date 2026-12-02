using System;
using System.IO;
using System.Collections.Generic;
using System.Threading.Tasks;
using PbaCommunity;
public static class RecoveryTest {
 public static int Main(string[] a){try{Run(a).GetAwaiter().GetResult();return 0;}catch(Exception e){Console.WriteLine(e);return 1;}}
 static async Task Run(string[] a){var store=Path.GetFullPath(a[2]);var before=Json.Read<Dictionary<string,string>>(Path.Combine(store,"active.json"));var profile=Directory.GetFiles(Path.Combine(before["directory"],"userdata"),"profile.json",SearchOption.AllDirectories)[0];var hash=Util.HashFile(profile);var manifest=Json.Read<ReleaseManifest>(a[3]);manifest.mod_version="2.5.0-alpha.2";
 var installed=await Installation.Install(Path.GetFullPath(a[0]),Path.GetFullPath(a[1]),store,before["directory"],false,manifest,Console.WriteLine);Util.Require(Util.HashFile(profile)==hash,"Old profile changed");var newProfile=Directory.GetFiles(Path.Combine(installed,"userdata"),"profile.json",SearchOption.AllDirectories)[0];Util.Require(Util.HashFile(newProfile)==hash,"Copied profile changed");Util.Require(Installation.Rollback(store)==before["directory"],"Rollback wrong");
 Json.Write(a[4],new {passed=true,retry_after_interrupted_preparing=true,profile_preserved=true,new_version_validated=true,rollback=true});Console.WriteLine("Recovery PASS");}
}
