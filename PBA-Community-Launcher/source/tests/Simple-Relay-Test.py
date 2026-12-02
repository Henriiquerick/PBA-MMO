from pathlib import Path
import json,hashlib,secrets,base64,uuid,subprocess,ssl,socket,struct,time,os,sys,shutil
ROOT=Path(__file__).resolve().parents[1];WORK=ROOT.parent
def send(s,b):s.sendall(struct.pack('!I',len(b))+b)
def exact(s,n):
 out=b''
 while len(out)<n:
  b=s.recv(n-len(out))
  if not b:raise EOFError()
  out+=b
 return out
def receive(s):return exact(s,struct.unpack('!I',exact(s,4))[0])
def main():
 lab=ROOT/'lab'/('simple'+(sys.argv[1] if len(sys.argv)>1 else '1'));lab.mkdir(parents=True,exist_ok=False)
 cfg=json.loads((WORK/'mmo_sprint01/lab/server/server.json').read_text(encoding='utf-8-sig'));public=json.loads((WORK/'mmo_sprint01/lab/server/server-public.json').read_text(encoding='utf-8-sig'))
 salt=secrets.token_bytes(32);code='012345';cfg.update(bind='127.0.0.1',port=44332,invites={},auth_epoch=0,code_required=True,code_salt=base64.b64encode(salt).decode(),code_hash=base64.b64encode(hashlib.pbkdf2_hmac('sha1',code.encode(),salt,100000,32)).decode(),code_expires='2099-01-01T00:00:00Z')
 cfgpath=lab/'server.json';cfgpath.write_text(json.dumps(cfg));exe=ROOT/'bin/PBA-Relay.exe';processes=[];files=[];checks={};ids=[uuid.uuid4().hex for _ in range(3)];tokens=[]
 def launch(args,name):
  f=(lab/name).open('w');files.append(f);p=subprocess.Popen(args,stdout=f,stderr=f,creationflags=0x08000000);processes.append(p);return p
 def connect():
  raw=socket.create_connection(('127.0.0.1',44332),timeout=5);ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT);ctx.check_hostname=False;ctx.verify_mode=ssl.CERT_NONE;s=ctx.wrap_socket(raw,server_hostname='localhost');assert hashlib.sha256(s.getpeercert(binary_form=True)).hexdigest()==public['pin'];return s
 def request(payload):
  payload.update(protocol='pba-consolidation-2.4',client='2.5.0');s=connect();send(s,json.dumps(payload).encode());return s
 def join(i):return request({'op':'join_auto','identity':ids[i],'token':tokens[i]})
 try:
  server=launch([str(exe),str(cfgpath)],'server.log');time.sleep(.7)
  for i in range(3):
   with request({'op':'enroll','identity':ids[i],'display_name':'Mesmo nome','access_code':code}) as s:tokens.append(json.loads(receive(s))['token'])
  persisted=json.loads(cfgpath.read_text());assert all(t not in cfgpath.read_text() for t in tokens);checks['individual_persistent_hashed_credentials']=True
  with request({'op':'enroll','identity':uuid.uuid4().hex,'display_name':'Invalid','access_code':'999999'}) as s:assert json.loads(receive(s))['error']=='CODE_INVALID';checks['clear_wrong_code']=True
  h=join(0);g=join(1);assert json.loads(receive(h))['role']=='host';assert json.loads(receive(g))['role']=='guest';checks['automatic_roles_two_players']=True
  with join(2) as s:assert json.loads(receive(s))['error']=='ROOM_FULL';checks['clear_room_full']=True
  send(h,b'ENet opaque');assert receive(g)==b'ENet opaque';g.close();time.sleep(.3);g=join(1);assert json.loads(receive(g))['role']=='guest';checks['same_credential_same_role_reconnect']=True
  h.close()
  try:receive(g);raise AssertionError('Guest stayed connected after host loss')
  except (EOFError,ssl.SSLError,ConnectionError):checks['host_loss_closes_guest_no_authority_migration']=True
  g.close();time.sleep(.4)
  h=join(0);g=join(1);assert json.loads(receive(h))['role']=='host' and json.loads(receive(g))['role']=='guest';h.close();g.close();time.sleep(.3)
  server.terminate();server.wait(timeout=10);server=launch([str(exe),str(cfgpath)],'restart.log');time.sleep(.6)
  # Existing token works after restart; code deliberately not sent again.
  with join(0) as s:assert json.loads(receive(s))['role']=='host';checks['persistent_reconnect_without_code_after_restart']=True
  time.sleep(.3)
  for role,i,port in [('host',0,24630),('guest',1,24631)]:
   c=lab/(role+'.json');c.write_text(json.dumps({'server':'127.0.0.1','port':44332,'pin':public['pin'],'room':'default','identity':ids[i],'role':'auto','display_name':'Mesmo nome'}))
   subprocess.run([str(ROOT/'bin/PBA-Publisher.exe'),'protect',str(c)],input=tokens[i]+'\n',text=True,capture_output=True,check=True)
   ready=lab/(role+'-ready.json');launch([str(exe),'--bridge',str(c),str(port),str(ready)],role+'-bridge.log')
   for _ in range(60):
    if ready.exists():break
    time.sleep(.1)
   assert json.loads(ready.read_text())['role']==role
  sys.path.insert(0,str(ROOT/'game_patch'));import validar_campanha
  original=validar_campanha.subprocess.Popen
  def routed(cmd,*a,**kw):
   if '--coop-role=guest' in cmd:cmd=[x.replace('--coop-port=24630','--coop-port=24631') for x in cmd]
   return original(cmd,*a,**kw)
  validar_campanha.subprocess.Popen=routed
  try:result=validar_campanha.run(ROOT/'lab/runtime011b',lab/'campaign',sys.argv[2] if len(sys.argv)>2 else 'win',24630)
  finally:validar_campanha.subprocess.Popen=original
  assert result['passed'];checks['real_campaign_auto_access_relay']=True
  (ROOT/'evidence'/('simple-relay-'+result['case']+'.json')).write_text(json.dumps({'passed':True,'checks':checks,'network_scope':'loopback_not_external','campaign':result},indent=2));print(json.dumps({'passed':True,'checks':checks}))
 finally:
  for p in reversed(processes):
   if p.poll() is None:p.terminate();p.wait(timeout=10)
  for f in files:f.close()
if __name__=='__main__':main()
