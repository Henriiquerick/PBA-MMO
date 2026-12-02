"""Actual closed-parent bootstrap handoff 0.1.1 -> 0.1.2, isolated app/settings."""
from pathlib import Path
import sys,json,subprocess,shutil,zipfile,hashlib,base64,os,time
ROOT=Path(__file__).resolve().parents[1]
def run(*args,**kwargs):return subprocess.run(list(map(str,args)),check=True,creationflags=0x08000000,**kwargs)
def main():
 lab=ROOT/'lab'/('self-process'+(sys.argv[1] if len(sys.argv)>1 else '1'));lab.mkdir(parents=True,exist_ok=False);app=lab/'app';app.mkdir();data=lab/'data';data.mkdir()
 settings={'display_name':'Smoke','identity':'0123456789abcdef0123456789abcdef','repository':'','secret':'fixture-only-not-a-real-credential','server':''};(data/'settings.json').write_text(json.dumps(settings));before=hashlib.sha256((data/'settings.json').read_bytes()).hexdigest()
 for name in ['PBA-Community-Launcher.exe','PBA-Relay.exe','PBA-Bootstrap.exe']:shutil.copy2(ROOT/'bin'/name,app/name)
 (app/'distribution.json').write_text('{"repository":""}')
 old=subprocess.Popen([str(app/'PBA-Community-Launcher.exe'),'--data',str(data),'--render',str(lab/'before.png')]);assert old.wait(timeout=20)==0;oldpid=old.pid
 try:
  run('powershell','-NoProfile','-ExecutionPolicy','Bypass','-File',ROOT/'scripts/Build.ps1','-Version','0.1.2')
  package=lab/'candidate.zip'
  with zipfile.ZipFile(package,'w',zipfile.ZIP_DEFLATED) as z:
   for name in ['PBA-Community-Launcher.exe','PBA-Relay.exe','PBA-Bootstrap.exe']:z.write(ROOT/'bin'/name,name)
  manifest={'schema':1,'launcher_version':'0.1.2','mod_version':'2.5.1-alpha.1','min_client':'2.5.0','protocol':'pba-consolidation-2.4','channel':'alpha','dependencies':[],'compatible_bases':[],'installed_packs':{},'packages':[{'kind':'launcher','url':'','size':package.stat().st_size,'sha256':hashlib.sha256(package.read_bytes()).hexdigest()}]}
  mf=lab/'manifest.json';mf.write_text(json.dumps(manifest));sig=lab/'manifest.sig'
  run(ROOT/'bin/PBA-Publisher.exe','sign',Path(os.environ['LOCALAPPDATA'])/'PBA-Publisher/signing.dpapi',mf,sig)
  binary=lab/'signature.bin';binary.write_bytes(base64.b64decode(sig.read_text()))
 finally:run('powershell','-NoProfile','-ExecutionPolicy','Bypass','-File',ROOT/'scripts/Build.ps1','-Version','0.1.1')
 # Helper runs outside the installation; never overwrite a running launcher.
 helper=lab/'PBA-Bootstrap.exe';shutil.copy2(ROOT/'bin/PBA-Bootstrap.exe',helper)
 p=subprocess.Popen([str(helper),'--apply',str(mf),str(binary),str(package),str(app),str(oldpid),str(data)],creationflags=0x08000000);assert p.wait(timeout=30)==0
 health=list(data.glob('launcher-health-*.json'));assert health and json.loads(health[0].read_text())['version']=='0.1.2'
 assert hashlib.sha256((data/'settings.json').read_bytes()).hexdigest()==before
 # Close only the new GUI launched from this exact laboratory path.
 command="Get-Process -Name PBA-Community-Launcher -ErrorAction SilentlyContinue | Where-Object {$_.Path -eq '"+str(app/'PBA-Community-Launcher.exe').replace("'","''")+"'} | ForEach-Object { [void]$_.CloseMainWindow() }"
 run('powershell','-NoProfile','-Command',command)
 time.sleep(.5)
 journal=app/'launcher-update.json';state=json.loads(journal.read_text());state['phase']='awaiting_health';journal.write_text(json.dumps(state))
 restarted=subprocess.Popen([str(app/'PBA-Community-Launcher.exe'),'--data',str(data)]);assert restarted.wait(timeout=20)==0
 for _ in range(100):
  if json.loads(journal.read_text())['phase']=='rolled_back':break
  time.sleep(.1)
 assert json.loads(journal.read_text())['phase']=='rolled_back'
 assert hashlib.sha256((app/'PBA-Community-Launcher.exe').read_bytes()).hexdigest()==next(entry['old_hash'] for entry in state['files'] if entry['name']=='PBA-Community-Launcher.exe')
 assert hashlib.sha256((data/'settings.json').read_bytes()).hexdigest()==before
 time.sleep(.5);run('powershell','-NoProfile','-Command',command)
 (ROOT/'evidence/self-process.json').write_text(json.dumps({'passed':True,'actual_process_handoff':True,'from_launcher':'0.1.1','to_launcher':'0.1.2','health_handshake':True,'startup_interruption_recovery':True,'working_version_restored':True,'settings_byte_identical':True,'signed_local_package':True,'public_github_update':False},indent=2));print('Self-process handoff PASS: 0.1.1 -> 0.1.2, settings preserved')
if __name__=='__main__':main()
