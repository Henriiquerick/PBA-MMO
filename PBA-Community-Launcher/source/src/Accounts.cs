using System;
using System.Net;
using System.Collections.Generic;
namespace PbaCommunity {
 public class AccessError : Exception {public string Code;public AccessError(string code):base(code){Code=code;}}
 public class Accounts {
  readonly ServerConfig cfg;readonly string path;readonly Dictionary<string,int> failures=new Dictionary<string,int>();DateTime reset=DateTime.UtcNow.AddMinutes(5);int globalFailures;
  public Accounts(ServerConfig c,string p){cfg=c;path=p;}
  public string Enroll(Hello h,IPAddress address){lock(cfg){if(DateTime.UtcNow>reset){failures.Clear();globalFailures=0;reset=DateTime.UtcNow.AddMinutes(5);}string ip=address.ToString();int count;failures.TryGetValue(ip,out count);if(count>=5||globalFailures>=30)throw new AccessError("RATE_LIMIT");
   if(h.display_name==null||h.display_name.Trim().Length<1||h.display_name.Length>24||h.display_name.IndexOfAny(new[]{'\r','\n','\0'})>=0)throw new AccessError("NAME_INVALID");Guid id;if(!Guid.TryParseExact(h.identity,"N",out id))throw new AccessError("AUTH_INVALID");
   if(cfg.code_required){DateTime expires;if(!DateTime.TryParse(cfg.code_expires,out expires)||expires.ToUniversalTime()<DateTime.UtcNow)throw new AccessError("CODE_EXPIRED");bool valid=System.Text.RegularExpressions.Regex.IsMatch(h.access_code??"","^[0-9]{6}$")&&Util.Equal(Access.CodeHash(h.access_code,cfg.code_salt),cfg.code_hash);if(!valid){failures[ip]=count+1;globalFailures++;throw new AccessError("CODE_INVALID");}}
   else if(!IPAddress.IsLoopback(address))throw new AccessError("CODE_INVALID");
   var token=Access.NewToken();cfg.invites[h.identity]=new Invite{token_sha256=Util.Hash(Wire.Text(token)),room="default",role="auto",display_name=h.display_name.Trim(),epoch=cfg.auth_epoch};Persist();return token;
  }}
  public Invite Authorize(Hello h){lock(cfg){Invite i;if(h.identity==null||!cfg.invites.TryGetValue(h.identity,out i)||!i.enabled||i.epoch!=cfg.auth_epoch||h.token==null||h.token.Length>128||!Util.Equal(Util.Hash(Wire.Text(h.token)),i.token_sha256))throw new AccessError("AUTH_INVALID");return i;}}
  void Persist(){if(path!=null)Json.Write(path,cfg);}
 }
}
