"""Prepare local draft artifacts. No upload, tokens, game assets or player profiles."""
from pathlib import Path
import argparse,json,hashlib,zipfile,sys,mmap
ROOT=Path(__file__).resolve().parents[1]
WORK=ROOT.parent
def sha(p):
 with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def main():
 p=argparse.ArgumentParser();p.add_argument('--version',default='2.5.1-alpha.1');p.add_argument('--repository',default='');p.add_argument('--tag',default='mmo011-alpha1');p.add_argument('--launcher-version',default='0.1.1');a=p.parse_args()
 if a.repository:
  import re
  assert re.fullmatch(r'[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+',a.repository)
 out=ROOT/'artifacts';out.mkdir(exist_ok=True)
 patch=ROOT/'game_patch';dist=json.loads((patch/'distribuicao.json').read_text())
 # Reuse verified append-only deltas; do not rebuild or extract native assets.
 sys.path.insert(0,str(patch));from packtools import read_index,resource
 audit=[]
 with (WORK/'coop_lab/localization25_release2/PokemonBattleAdvanced.pck').open('rb') as af,(ROOT/'lab/runtime011b/PokemonBattleAdvanced.pck').open('rb') as bf,mmap.mmap(af.fileno(),0,access=mmap.ACCESS_READ) as am,mmap.mmap(bf.fileno(),0,access=mmap.ACCESS_READ) as bm:
  _,ai=read_index(am);_,bi=read_index(bm);changed=[k for k in bi if k not in ai or ai[k][1][2]!=bi[k][1][2]]
  assert set(changed)=={'coop/coop_start.gdc','coop/pt_br.json'},changed
  audit.append({'changed_since_25':changed,'combat_and_data_identical':True})
 (ROOT/'evidence/delta-audit.json').write_text(json.dumps(audit,indent=2))
 files=sorted(set(dist['files'])|{'distribuicao.json'})
 for n in dist['files']:assert sha(patch/n)==dist['files'][n],n
 target=out/'pba-mod-2.5.1.zip'
 with zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
  for n in files:z.write(patch/n,'patch/'+n)
 manifest={'schema':1,'launcher_version':a.launcher_version,'mod_version':a.version,'protocol':'pba-consolidation-2.4','min_client':'2.5.0','channel':'alpha','compatible_bases':[{'version':'0.6.2a','exe_sha256':dist['exe_sha256'],'pck_sha256':dist['original_sha256']}],'packages':[{'kind':'mod','url':('https://github.com/'+a.repository+'/releases/download/'+a.tag+'/'+target.name) if a.repository else '', 'size':target.stat().st_size,'sha256':sha(target)}],'installed_packs':{'coop':dist['coop_pack_sha256'],'translation':dist['translation_pack_sha256']},'dependencies':[],'notes':'PT-BR 2.5 sobre co-op 2.4. Alpha: relay TLS opcional, autoridade no cliente host. Preserva saves e solo. Espectador desativado; triangulacao e encerramento nativo ainda pendentes. / Optional TLS relay, client-host authority.'}
 launcher=out/('pba-launcher-'+a.launcher_version+'.zip')
 with zipfile.ZipFile(launcher,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as z:
  for name in ['PBA-Community-Launcher.exe','PBA-Relay.exe','PBA-Bootstrap.exe']:z.write(ROOT/'bin'/name,name)
  if (ROOT/'config/official.pba-access').exists():z.write(ROOT/'config/official.pba-access','official.pba-access')
 manifest['packages'].append({'kind':'launcher','url':('https://github.com/'+a.repository+'/releases/download/'+a.tag+'/'+launcher.name) if a.repository else '', 'size':launcher.stat().st_size,'sha256':sha(launcher)})
 manifest['notes']='Alpha01.1: nome/codigo, credencial persistente, host/guest automaticos, seletor nativo online, painel local e bootstrap. Gameplay2.4/PTBR2.5 preservados.'
 (out/'pba-update.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf8')
 (ROOT/'config/distribution.json').write_text(json.dumps({'repository':a.repository}),encoding='utf8')
 print(json.dumps({'package':str(target),'sha256':sha(target),'repository_configured':bool(a.repository),'delta_audit':True}))
if __name__=='__main__':main()
