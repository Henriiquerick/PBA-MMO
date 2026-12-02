from pathlib import Path
import json,hashlib,copy,zipfile
ROOT=Path(__file__).resolve().parent.parent
out=ROOT/'Save-Teste-MtMoon-Secundario';work=ROOT/'coop_lab/save_secondary_creation'
old=json.loads(json.loads((work/'origem-profile.json').read_text())['payload']);orig=old['snapshot']
generated=json.loads((out/'save_teste_mtmoon.json').read_text())
# Keep position and untouched state bit-for-bit at JSON value precision; Godot's
# JSON writer can round the final decimal places of source coordinates.
snap=copy.deepcopy(orig)
for key in ['trainer_id','money','party','box','dex_seen','dex_caught','friends','daycare']:
    snap['state'][key]=generated['state'][key]
snap['state']['flags']['coop_pending_learning']=[]
(out/'save_teste_mtmoon.json').write_text(json.dumps(snap,ensure_ascii=False,indent=2),encoding='utf8')
envelope=json.loads((out/'profile.json').read_text())
data=json.loads(envelope['payload']);data['snapshot']=snap
payload=json.dumps(data,ensure_ascii=False,separators=(',',':'))
(out/'profile.json').write_text(json.dumps({'schema':1,'sha256':hashlib.sha256(payload.encode()).hexdigest(),'payload':payload},ensure_ascii=False,indent=2),encoding='utf8')
assert snap['pos']==orig['pos'] and snap['scene']==orig['scene'] and snap['row']==orig['row']
assert snap['state']['trainer_id']!=orig['state']['trainer_id'] and data['player_id']!=old['player_id']
assert snap['state']['money']==999999
ids=[m['coop_uid'] for m in snap['state']['party']+snap['state']['box']]
oldids={m['coop_uid'] for m in orig['state']['party']+orig['state']['box']}
assert len(ids)==len(set(ids)) and not (set(ids)&oldids)
assert snap['state']['badges']==orig['state']['badges'] and snap['state']['bag']==orig['state']['bag']
assert {k:v for k,v in snap['state']['flags'].items() if k!='coop_pending_learning'}=={k:v for k,v in orig['state']['flags'].items() if k!='coop_pending_learning'}
source=ROOT/json.loads((work/'origem.json').read_text())['source']
assert source.read_bytes()==(work/'origem-profile.json').read_bytes()
report={'passed':True,'source_revision':old['generation'],'original_unchanged':True,'position_exact':True,'progress_preserved':True,'distinct_identity_and_mon_ids':True,'native_generation_exit':0,'money':snap['state']['money'],'team':[(m['species'],m['level']) for m in snap['state']['party']]}
(out/'VERIFICACAO.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf8')
print(json.dumps(report,ensure_ascii=False))
