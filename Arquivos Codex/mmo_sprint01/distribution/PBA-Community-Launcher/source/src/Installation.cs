using System;
using System.IO;
using System.Linq;
using System.Diagnostics;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
namespace PbaCommunity {
 public class Installation {
  public const string OriginalHash="ad34adbe2e8ea337517d012eb7f8158ce9bc70f74ae38819ae4045273ffbbcb0";
  public const string ExeHash="3942b4c9d26655d0184ebe739d5d063f1893b5dd668ab4a0fa01166a2b852254";
  public static string Inspect(string folder) {if(!File.Exists(Path.Combine(folder,"PokemonBattleAdvanced.exe")))return "missing";if(Util.HashFile(Path.Combine(folder,"PokemonBattleAdvanced.exe"))!=ExeHash)return "incompatible";var p=Path.Combine(folder,"PokemonBattleAdvanced.pck");if(!File.Exists(p))return "missing";var h=Util.HashFile(p);if(h==OriginalHash)return "original-0.6.2a";if(File.Exists(Path.Combine(folder,"installation.json"))){var m=Json.Read<Dictionary<string,object>>(Path.Combine(folder,"installation.json"));if(m.ContainsKey("coop_pack_sha256")&&(string)m["coop_pack_sha256"]==h)return "modified-verified";}return "incompatible";}
  public static void Closed(string root) {foreach(var p in Process.GetProcessesByName("PokemonBattleAdvanced")){try{Util.Require(!p.MainModule.FileName.StartsWith(Path.GetFullPath(root).TrimEnd('\\')+"\\",StringComparison.OrdinalIgnoreCase),"Close game before updating");}catch(System.ComponentModel.Win32Exception){throw new IOException("Unable to verify game process. Close all game instances.");}finally{p.Dispose();}}}
  public static async Task RunPS(string script,string args,Action<string> progress) {var si=new ProcessStartInfo("powershell.exe","-NoProfile -ExecutionPolicy Bypass -File "+Util.Quote(script)+" "+args){UseShellExecute=false,CreateNoWindow=true,RedirectStandardOutput=true,RedirectStandardError=true};using(var p=new Process {StartInfo=si}){var lines=new Queue<string>();Action<string> output=line=>{if(line==null)return;lock(lines){lines.Enqueue(line);while(lines.Count>15)lines.Dequeue();}progress(line);};p.OutputDataReceived+=(s,e)=>output(e.Data);p.ErrorDataReceived+=(s,e)=>output(e.Data);p.Start();p.BeginOutputReadLine();p.BeginErrorReadLine();await Task.Run(()=>p.WaitForExit());lock(lines)Util.Require(p.ExitCode==0,"Operation failed; previous version preserved.\n"+String.Join("\n",lines));}}
  public static async Task<string> Install(string archive,string original,string store,string migration,bool translation,ReleaseManifest manifest,Action<string> progress) {
   Util.Require(Inspect(original)=="original-0.6.2a","Select ORIGINAL 0.6.2a, not modified installation");Util.Require(manifest.compatible_bases.Any(b=>b.pck_sha256==OriginalHash&&b.exe_sha256==ExeHash),"Incompatible base");
   Directory.CreateDirectory(store);var state=Path.Combine(store,"active.json");var journal=Path.Combine(store,"transaction.json");var old=File.Exists(state)?Json.Read<Dictionary<string,string>>(state):new Dictionary<string,string>();
   if(old.ContainsKey("directory"))Closed(old["directory"]);Closed(original);
   long required=2*new FileInfo(Path.Combine(original,"PokemonBattleAdvanced.pck")).Length+new FileInfo(Path.Combine(original,"PokemonBattleAdvanced.exe")).Length+256L*1024*1024;foreach(var dll in Directory.GetFiles(original,"*.dll"))required+=2*new FileInfo(dll).Length;Util.Require(new DriveInfo(Path.GetPathRoot(Path.GetFullPath(store))).AvailableFreeSpace>=required,"Insufficient disk space for separate recoverable installation; previous version preserved");
   // Serial installs and atomic pointer activation: no writes to existing installation or saves.
   using(var locked=new FileStream(Path.Combine(store,"update.lock"),FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)) {
    var destination=Path.Combine(store,"versions",manifest.mod_version+"-"+(translation?"translation":"coop")+"-"+Guid.NewGuid().ToString("N").Substring(0,8));var temp=Path.Combine(store,"staging",Guid.NewGuid().ToString("N"));
    Json.Write(journal,new {phase="preparing",previous=old,destination=destination});Updates.Extract(archive,temp);var scripts=Directory.GetFiles(temp,"Instalar.ps1",SearchOption.AllDirectories);Util.Require(scripts.Length==1,"Expected one installer");var arguments="-Origem "+Util.Quote(original)+" -Destino "+Util.Quote(destination)+(translation?" -SomenteTraducao -SemMigracao":String.IsNullOrEmpty(migration)?" -SemMigracao":" -MigrarDe "+Util.Quote(migration));
    if(!String.IsNullOrEmpty(migration))Closed(migration);
    Directory.CreateDirectory(Path.GetDirectoryName(destination));await RunPS(scripts[0],arguments,progress);
    string expected;Util.Require(manifest.installed_packs.TryGetValue(translation?"translation":"coop",out expected),"Missing final hash");Util.Require(Util.HashFile(Path.Combine(destination,"PokemonBattleAdvanced.pck"))==expected&&Inspect(destination)=="modified-verified","Final installation validation failed");
    var next=new Dictionary<string,string>{{"directory",destination},{"version",manifest.mod_version},{"mode",translation?"translation":"coop"}};if(old.ContainsKey("directory")){next["previous"]=old["directory"];next["previous_version"]=old["version"];next["previous_mode"]=old["mode"];}
    Json.Write(state,next);Json.Write(journal,new {phase="committed",destination=destination});return destination;
   }
  }
  public static string Rollback(string store) {var f=Path.Combine(store,"active.json");var a=Json.Read<Dictionary<string,string>>(f);Util.Require(a.ContainsKey("previous"),"No previous version");Closed(a["directory"]);Closed(a["previous"]);Util.Require(Inspect(a["previous"])=="modified-verified","Previous version invalid");var next=new Dictionary<string,string>{{"directory",a["previous"]},{"version",a["previous_version"]},{"mode",a["previous_mode"]},{"previous",a["directory"]},{"previous_version",a["version"]},{"previous_mode",a["mode"]}};Json.Write(f,next);return next["directory"];}
 }
}
