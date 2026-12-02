from pathlib import Path
import sys,json,hashlib,secrets,subprocess,ssl,socket,struct,time,os
ROOT=Path(__file__).resolve().parents[1];WORK=ROOT.parent
def frame(s,b):s.sendall(struct.pack('!I',len(b))+b)
def exact(s,n):
 out=b''
 while len(out)<n:
  b=s.recv(n-len(out))
  if not b:raise EOFError()
  out+=b
 return out
def receive(s):return exact(s,struct.unpack('!I',exact(s,4))[0])
def main():
 base=ROOT/'lab'/('relay'+(sys.argv[1] if len(sys.argv)>1 else '1'));base.mkdir(parents=True,exist_ok=False)
 cfgpath=ROOT/'lab/server/server.json';cfg=json.loads(cfgpath.read_text(encoding='utf-8-sig'));public=json.loads((cfgpath.parent/'server-public.json').read_text(encoding='utf-8-sig'))
 credentials={r:secrets.token_urlsafe(32) for r in ['host','guest']}
 cfg['invites']={r:{'token_sha256':hashlib.sha256(t.encode()).hexdigest(),'room':'labroom','role':r,'enabled':True} for r,t in credentials.items()};cfg['bind']='127.0.0.1';cfgpath.write_text(json.dumps(cfg))
 exe=ROOT/'bin/PBA-Relay.exe';procs=[];files=[];checks={}
 def launch(args,name):
  f=(base/name).open('w');files.append(f);p=subprocess.Popen(args,stdout=f,stderr=f,creationflags=0x08000000);procs.append(p);return p
 def connect():
  raw=socket.create_connection(('127.0.0.1',cfg['port']),timeout=5);ctx=ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT);ctx.check_hostname=False;ctx.verify_mode=ssl.CERT_NONE;s=ctx.wrap_socket(raw,server_hostname='localhost');assert hashlib.sha256(s.getpeercert(binary_form=True)).hexdigest()==public['pin'];return s
 def hello(role,**extra):
  h={'op':'join','client':'2.5.0','protocol':'pba-consolidation-2.4','identity':role,'token':credentials[role],'room':'labroom','role':role};h.update(extra);s=connect();frame(s,json.dumps(h).encode());return s
 try:
  srv=launch([str(exe),str(cfgpath)],'server.log');time.sleep(1)
  with connect() as s:frame(s,b'{"op":"status"}');status=json.loads(receive(s));assert status['authority']=='client-host';checks['tls_status_and_pin']=True
  for change,name in [({'protocol':'wrong'},'wrong_protocol'),({'token':'wrong'},'wrong_invite'),({'room':'other'},'unauthorized_room')]:
   with hello('host',**change) as s:
    try:receive(s);raise AssertionError(name)
    except EOFError:checks[name]=True
  with hello('host') as h,hello('guest') as g:
   assert receive(h)==b'READY' and receive(g)==b'READY';frame(h,b'opaque-enet');assert receive(g)==b'opaque-enet';frame(g,b'reply');assert receive(h)==b'reply';checks['two_authenticated_clients']=True
   with hello('host') as duplicate:
    try:receive(duplicate);raise AssertionError('duplicate')
    except EOFError:checks['duplicate_role_refused']=True
   latencies=[]
   for i in range(25):
    started=time.perf_counter();frame(h,b'latency');assert receive(g)==b'latency';frame(g,b'latency');assert receive(h)==b'latency';latencies.append((time.perf_counter()-started)*1000)
  time.sleep(.3)
  with hello('host') as h:
   assert receive(h)==b'READY';h.sendall(struct.pack('!I',999999))
   try:receive(h);raise AssertionError('oversized accepted')
   except EOFError:pass
  time.sleep(.3);checks['oversized_frame_closed']=True
  with hello('host') as h:assert receive(h)==b'READY';checks['reconnection']=True
  time.sleep(.5)
  # DPAPI credentials are passed on stdin, never command line or log.
  for role,port in [('host',24630),('guest',24631)]:
   config=base/(role+'.json');config.write_text(json.dumps({'server':'127.0.0.1','port':cfg['port'],'pin':public['pin'],'room':'labroom','identity':role,'role':role}))
   subprocess.run([str(ROOT/'bin/PBA-Publisher.exe'),'protect',str(config)],input=credentials[role]+'\n',text=True,check=True,capture_output=True)
   ready=base/(role+'-ready.json');launch([str(exe),'--bridge',str(config),str(port),str(ready)],role+'-bridge.log')
   for _ in range(50):
    if ready.exists():break
    time.sleep(.1)
   assert ready.exists()
  sys.path.insert(0,str(WORK/'coop_localization25'));import validar_campanha
  original_popen=validar_campanha.subprocess.Popen
  def routed(cmd,*a,**kw):
   if any('--coop-role=guest'==x for x in cmd):cmd=[x.replace('--coop-port=24630','--coop-port=24631') for x in cmd]
   return original_popen(cmd,*a,**kw)
  validar_campanha.subprocess.Popen=routed
  case=sys.argv[2] if len(sys.argv)>2 else 'win'
  try:result=validar_campanha.run(WORK/'coop_lab/localization25_release2',base/'campaign',case,24630)
  finally:validar_campanha.subprocess.Popen=original_popen
  assert result['passed'];checks['actual_campaign_enet_over_tls']=True
  # Stop only these laboratory processes; restart uses the same certificate/config.
  measurement=subprocess.run(['powershell','-NoProfile','-Command',f'Get-Process -Id {srv.pid} | Select-Object CPU,WorkingSet64,PeakWorkingSet64 | ConvertTo-Json'],capture_output=True,text=True,check=True)
  metrics=json.loads(measurement.stdout);metrics['loopback_tls_roundtrip_ms_median']=sorted(latencies)[12];metrics['loopback_tls_roundtrip_ms_max']=max(latencies)
  for p in procs[1:]:
   if p.poll() is None:p.terminate();p.wait(timeout=10)
  srv.terminate();srv.wait(timeout=10);launch([str(exe),str(cfgpath)],'restart.log');time.sleep(.6)
  with connect() as s:frame(s,b'{"op":"status"}');assert json.loads(receive(s))['protocol']==cfg['protocol'];checks['restart']=True
  report={'passed':True,'checks':checks,'metrics':metrics,'network_scope':'localhost_only_not_internet','authority':'client-host','campaign_result':result}
  (ROOT/'evidence'/('relay-'+case+'.json')).write_text(json.dumps(report,indent=2));print(json.dumps({'passed':True,'checks':checks}))
 finally:
  for p in reversed(procs):
   if p.poll() is None:p.terminate();p.wait(timeout=10)
  for f in files:f.close()
if __name__=='__main__':main()
