using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Web.Script.Serialization;
namespace PbaCommunity {
 public static class Json {
  public static JavaScriptSerializer Codec=new JavaScriptSerializer { MaxJsonLength=4*1024*1024,RecursionLimit=32 };
  public static T Read<T>(string path) {return Codec.Deserialize<T>(File.ReadAllText(path,Encoding.UTF8));}
  public static void Write(string path,object value) {Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(path))); Atomic(path,Codec.Serialize(value));}
  public static void Atomic(string path,string text) {var tmp=path+".new";File.WriteAllText(tmp,text,new UTF8Encoding(false));if(File.Exists(path))File.Replace(tmp,path,null);else File.Move(tmp,path);}
 }
 public static class Util {
  public static string Hash(byte[] b) {using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(b)).Replace("-","").ToLowerInvariant();}
  public static string HashFile(string path) {using(var f=File.OpenRead(path))using(var h=SHA256.Create())return BitConverter.ToString(h.ComputeHash(f)).Replace("-","").ToLowerInvariant();}
  public static void Require(bool ok,string why) {if(!ok)throw new InvalidDataException(why);}
  public static bool Equal(string a,string b) {if(a==null||b==null)return false;var x=Encoding.UTF8.GetBytes(a);var y=Encoding.UTF8.GetBytes(b);int d=x.Length^y.Length;for(int i=0;i<Math.Min(x.Length,y.Length);i++)d|=x[i]^y[i];return d==0;}
  public static string Quote(string v) {Require(v!=null&&!v.Contains("\"")&&!v.Contains("\r")&&!v.Contains("\n"),"Invalid argument");int trailing=v.Length-v.TrimEnd('\\').Length;return "\""+v+new string('\\',trailing)+"\"";}
  public static string Inside(string root,string relative) {Require(!Path.IsPathRooted(relative)&&!relative.Contains(":")&&!relative.Contains("\\")&&!relative.Split('/').Contains(".."),"Unsafe path: "+relative);foreach(var part in relative.Split('/'))if(part!="")Require(!part.EndsWith(" ")&&!part.EndsWith(".")&&!System.Text.RegularExpressions.Regex.IsMatch(part,"^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\\.|$)",System.Text.RegularExpressions.RegexOptions.IgnoreCase),"Unsafe Windows filename");var full=Path.GetFullPath(Path.Combine(root,relative.Replace('/',Path.DirectorySeparatorChar)));Require(full.StartsWith(Path.GetFullPath(root).TrimEnd('\\')+"\\",StringComparison.OrdinalIgnoreCase),"Path escaped destination");return full;}
  public static string Protect(string text) {return Convert.ToBase64String(ProtectedData.Protect(Encoding.UTF8.GetBytes(text),null,DataProtectionScope.CurrentUser));}
  public static string Unprotect(string text) {return String.IsNullOrEmpty(text)?"":Encoding.UTF8.GetString(ProtectedData.Unprotect(Convert.FromBase64String(text),null,DataProtectionScope.CurrentUser));}
 }
 public sealed class SemVer : IComparable<SemVer> {
  public int Major,Minor,Patch; public string Pre;
  public SemVer(string s) {var m=System.Text.RegularExpressions.Regex.Match(s??"","^(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)(?:-([0-9A-Za-z.-]+))?(?:\\+[0-9A-Za-z.-]+)?$");Util.Require(m.Success,"Invalid semantic version: "+s);Major=int.Parse(m.Groups[1].Value);Minor=int.Parse(m.Groups[2].Value);Patch=int.Parse(m.Groups[3].Value);Pre=m.Groups[4].Value;foreach(var p in Pre.Split('.'))Util.Require(Pre==""||p!=""&&!(p.Length>1&&p[0]=='0'&&p.All(Char.IsDigit)),"Invalid prerelease");}
  public int CompareTo(SemVer o) {int n=Major.CompareTo(o.Major);if(n==0)n=Minor.CompareTo(o.Minor);if(n==0)n=Patch.CompareTo(o.Patch);if(n!=0)return n;if(Pre==o.Pre)return 0;if(Pre=="")return 1;if(o.Pre=="")return -1;var a=Pre.Split('.');var b=o.Pre.Split('.');for(int i=0;i<Math.Min(a.Length,b.Length);i++){long x,y;bool ax=long.TryParse(a[i],out x),by=long.TryParse(b[i],out y);n=ax&&by?x.CompareTo(y):ax?-1:by?1:String.CompareOrdinal(a[i],b[i]);if(n!=0)return n;}return a.Length.CompareTo(b.Length);}
 }
 public class Package {public string kind,url,sha256;public long size;}
 public class BaseBuild {public string version,exe_sha256,pck_sha256;}
 public class ReleaseManifest {public int schema;public string launcher_version,mod_version,protocol,min_client,channel,notes;public BaseBuild[] compatible_bases;public Package[] packages;public string[] dependencies;public Dictionary<string,string> installed_packs;}
 public class LauncherSettings {
  public string original="",installation="",migration="",repository="",channel="alpha",language="pt_BR",server="",pin="",room="",identity="",secret="",role="host",display_name="Treinador",profile="coop";public int port=44330;
 }
}
