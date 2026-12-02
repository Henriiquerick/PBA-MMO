from pathlib import Path
import sys,json,hashlib,os,msvcrt,uuid,shutil
ROOT=Path(__file__).resolve().parent.parent
sys.path.insert(0,str(ROOT/'coop_consolidation22'))
from silent_runtime import subprocess
from packtools import patch
out=ROOT/'Save-Teste-MtMoon-Secundario';out.mkdir(exist_ok=True)
work=out/'criacao';work.mkdir(exist_ok=True)
base=ROOT/'PBA-Mod-Consolidacao21-Recuperado/userdata/coop'
lock=(base/'profile.lock').open('r+b');lock.seek(0)
try:
    msvcrt.locking(lock.fileno(),msvcrt.LK_NBLCK,1)
    src=next(base.glob('Godot/app_userdata/*/coop_s3/profile.json'))
    raw=src.read_bytes();doc=json.loads(raw)
    assert hashlib.sha256(doc['payload'].encode()).hexdigest()==doc['sha256']
    data=json.loads(doc['payload'])
    assert data['player_id']=='eeaee27dd99d03d24d3ba177533d05de' and data['snapshot']['location']=='Mt Moon'
    assert not (src.parent/'trade_pending.json').exists(),'Pending trade: finish before creating copy'
    (work/'origem-profile.json').write_bytes(raw)
    (work/'entrada.json').write_text(json.dumps(data['snapshot'],ensure_ascii=False),encoding='utf8')
    (work/'origem.json').write_text(json.dumps({'source':str(src.relative_to(ROOT)),'sha256':hashlib.sha256(raw).hexdigest(),'revision':data['generation'],'pos':data['snapshot']['pos']},indent=2))
finally:lock.close()
env=os.environ.copy();env['APPDATA']=str(work/'appdata')
with (work/'compile.log').open('w',encoding='utf8') as f:
    result=subprocess.run([str(ROOT/'coop_lab/tools/gdre/gdre_tools.exe'),'--headless','--bytecode=4.7.1','--output='+str(work),'--compile='+str(ROOT/'coop_lab/create_secondary_save.gd')],env=env,stdout=f,stderr=f,timeout=60)
assert result.returncode==0 and (work/'create_secondary_save.gdc').is_file()
assert not (out/'save_teste_mtmoon.json').exists()
patch(ROOT/'coop_lab/consolidation22_candidate14/PokemonBattleAdvanced.pck',work/'PokemonBattleAdvanced.pck',{'scripts/front/front_end.gdc':(work/'create_secondary_save.gdc').read_bytes()})
for name in ['PokemonBattleAdvanced.exe','discord_game_sdk.dll','libdiscord_game_sdk_binding.dll','libwebrtc_native.windows.template_release.x86_64.dll']:
    shutil.copy2(ROOT/'coop_lab/consolidation22_candidate14'/name,work/name)
with (work/'generation.log').open('w',encoding='utf8') as f:
    result=subprocess.run([str(work/'PokemonBattleAdvanced.exe'),'--headless','--','--input='+str(work/'entrada.json'),'--output='+str(out/'save_teste_mtmoon.json')],cwd=work,env=env,stdout=f,stderr=f,timeout=60)
assert result.returncode==0,(result.returncode,(work/'generation.log').read_text(encoding='utf8')[-3000:])
assert src.read_bytes()==raw,'Original changed during generation'
print('Native generation passed; original unchanged; revision',data['generation'])
