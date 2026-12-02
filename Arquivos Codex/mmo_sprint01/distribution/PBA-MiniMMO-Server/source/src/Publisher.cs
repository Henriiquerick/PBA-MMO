using System;
using System.IO;
using System.Text;
using System.Security.Cryptography;
namespace PbaCommunity {
 public static class Publisher {
  public static int Main(string[] args){try{
   if(args[0]=="keygen"){Util.Require(!File.Exists(args[1]),"Private key already exists");using(var rsa=new RSACryptoServiceProvider(3072)){rsa.PersistKeyInCsp=false;Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(args[1])));File.WriteAllBytes(args[1],ProtectedData.Protect(Encoding.UTF8.GetBytes(rsa.ToXmlString(true)),null,DataProtectionScope.CurrentUser));File.WriteAllText(args[2],rsa.ToXmlString(false));}Console.WriteLine("DPAPI publisher key created outside distribution; back up under same Windows account.");return 0;}
   if(args[0]=="sign"){using(var rsa=new RSACryptoServiceProvider()){rsa.PersistKeyInCsp=false;rsa.FromXmlString(Encoding.UTF8.GetString(ProtectedData.Unprotect(File.ReadAllBytes(args[1]),null,DataProtectionScope.CurrentUser)));File.WriteAllText(args[3],Convert.ToBase64String(rsa.SignData(File.ReadAllBytes(args[2]),CryptoConfig.MapNameToOID("SHA256"))),Encoding.ASCII);}return 0;}
   if(args[0]=="protect"){var c=Json.Read<LauncherSettings>(args[1]);c.secret=Util.Protect(Console.ReadLine());Json.Write(args[1],c);return 0;}
   if(args[0]=="verify"){var u=new Updates(Path.Combine(Path.GetTempPath(),"pba-verify"),File.ReadAllText(args[1]));u.Verify(File.ReadAllBytes(args[2]),Convert.FromBase64String(File.ReadAllText(args[3]).Trim()));Console.WriteLine("Signature and manifest PASS");return 0;}
   throw new Exception("keygen private.dpapi public.xml | sign private manifest signature | verify public manifest signature");
  }catch(Exception e){Console.Error.WriteLine(e.Message);return 1;}}
 }
}
