"""Explicit allowlist packaging. Never traverses laboratory, saves or credentials."""
from pathlib import Path
import json,hashlib,shutil,zipfile
ROOT=Path(__file__).resolve().parents[1]
def sha(p):
 with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def main():
 out=ROOT/'distribution';out.mkdir(exist_ok=True)
 client=out/'PBA-Community-Launcher';server=out/'PBA-MiniMMO-Server'
 for d in [client,server]:d.mkdir(exist_ok=True)
 for n in ['PBA-Community-Launcher.exe','PBA-Relay.exe','PBA-Bootstrap.exe']:shutil.copy2(ROOT/'bin'/n,client/n)
 shutil.copy2(ROOT/'bin/PBA-Relay.exe',server/'PBA-Relay.exe')
 shutil.copy2(ROOT/'bin/PBA-Server-Admin.exe',server/'PBA-Server-Admin.exe')
 if (ROOT/'config/official.pba-access').exists():shutil.copy2(ROOT/'config/official.pba-access',client/'official.pba-access')
 shutil.copy2(ROOT/'config/distribution.json',client/'distribution.json')
 bundle=client/'bundle';bundle.mkdir(exist_ok=True)
 manifest=json.loads((ROOT/'artifacts/pba-update.json').read_text(encoding='utf8'));p=manifest['packages'][0]
 shutil.copy2(ROOT/'artifacts/pba-mod-2.5.1.zip',bundle/(p['sha256']+'.zip'))
 for n in ['pba-update.json','pba-update.sig']:shutil.copy2(ROOT/'artifacts'/n,bundle/n)
 scripts=['Instalar-Servidor','Iniciar-Servidor','Parar-Servidor','Diagnosticar-Rede']
 for name in scripts:
  shutil.copy2(ROOT/'scripts'/(name+'.ps1'),server/(name+'.ps1'))
  (server/(name+'.bat')).write_bytes(('@echo off\r\ncd /d "%~dp0"\r\npowershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0'+name+'.ps1" %*\r\npause\r\n').encode('ascii'))
 for d in [client,server]:
  source=d/'source';source.mkdir(exist_ok=True)
  shutil.copy2(ROOT/'Preparar-Release.bat',source/'Preparar-Release.bat')
  shutil.copy2(ROOT/'.gitignore',source/'.gitignore')
  for folder in ['src','tests','scripts','workflow','docs','evidence','config']:
   for f in (ROOT/folder).glob('*'):
    if f.is_file() and f.name not in ['native-picker.png','core-old.json']:
     to=source/folder/f.name;to.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(f,to)
  for f in (ROOT/'docs').glob('*.md'):shutil.copy2(f,d/f.name)
  forbidden=['profile.json','save.json','world_state.json','server.json','settings.json','signing.dpapi','server-process.json','admin-settings.json','admin-status.json','server-public.json']
  files=sorted(f for f in d.rglob('*') if f.is_file() and f.name!='CONTENTS.sha256.json')
  assert all(f.name not in forbidden and f.suffix.lower() not in ['.dll','.pck','.pfx','.p12','.pem','.key','.dpapi','.log'] for f in files)
  assert all(not any(s in f.parts for s in ['lab','logs','userdata','shader_cache']) for f in files)
  for f in files:
   if f.suffix.lower() in ['.json','.xml','.cs','.md','.ps1','.py','.yml']:
    import re
    txt=f.read_text(encoding='utf-8-sig');assert not re.search(r'<D>[A-Za-z0-9+/=]{20,}</D>|BEGIN (?:RSA )?PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}',txt),f
  hashes={f.relative_to(d).as_posix():sha(f) for f in files}
  (d/'CONTENTS.sha256.json').write_text(json.dumps(hashes,indent=2))
  target=ROOT.parent/(d.name+'-01.1.zip')
  with zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
   for f in sorted(d.rglob('*')):
    if f.is_file():z.write(f,d.name+'/'+f.relative_to(d).as_posix())
  with zipfile.ZipFile(target) as z:
   assert z.testzip() is None
   for name,digest in hashes.items():assert hashlib.sha256(z.read(d.name+'/'+name)).hexdigest()==digest,name
  target.with_suffix('.zip.sha256.txt').write_text(sha(target)+'  '+target.name+'\n')
  print(json.dumps({'archive':str(target),'bytes':target.stat().st_size,'sha256':sha(target)}))
if __name__=='__main__':main()
