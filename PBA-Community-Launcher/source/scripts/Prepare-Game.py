"""Reuse PTBR25 build/installer. Only coop_start presentation/entry is extended."""
from pathlib import Path
import shutil,subprocess,sys,json,argparse
ROOT=Path(__file__).resolve().parents[1];WORK=ROOT.parent
def main():
 parser=argparse.ArgumentParser();parser.add_argument('--runtime',type=Path,default=ROOT/'lab/runtime011');args=parser.parse_args();runtime=args.runtime.resolve()
 if runtime.exists():raise SystemExit('Runtime already exists; choose next candidate with --runtime.')
 source=WORK/'coop_localization25';dest=ROOT/'game_patch';dest.mkdir(exist_ok=True)
 for folder in ['src','payload','fixtures']:
  shutil.copytree(source/folder,dest/folder,dirs_exist_ok=True)
 for pattern in ['*.py','*.ps1','*.bat','*.md','LEIA-ME.txt']:
  for f in source.glob(pattern):shutil.copy2(f,dest/f.name)
 p=dest/'src/coop_start.gd';s=p.read_text(encoding='utf8');s=s.replace('var default_port = 24620','var default_port = 24620\nvar online_access: Dictionary = {}')
 s=s.replace('func _ready():','func _ready():\n\tif FileAccess.file_exists("user://coop-online.json"):\n\t\tvar access = JSON.parse_string(FileAccess.get_file_as_string("user://coop-online.json"))\n\t\tif access is Dictionary and String(access.get("role","")) in ["host","guest"] and int(access.get("port",0)) >= 1024 and int(access.get("port",0)) <= 65535 and float(access.get("expires",0)) > Time.get_unix_time_from_system(): online_access = access')
 s=s.replace('wire_mouse(picker.slots,0)','if not online_access.is_empty():\n\t\tactions.set_items([{ "id":"online", "label":"Play online" },{ "id":"offline", "label":"Continue offline" },{ "id":"import", "label":"Import single-player save" },{ "id":"new", "label":"New cooperative campaign" },{ "id":"language", "label":"Options / Language" }])\n\twire_mouse(picker.slots,0)')
 s=s.replace('match id:\n','match id:\n\t\t"online": launch(String(online_access.role),"127.0.0.1",int(online_access.port))\n')
 p.write_text(s,encoding='utf8')
 p=dest/'src/pt_br.json';catalog=json.loads(p.read_text(encoding='utf8'));catalog['Play online']='Jogar online';p.write_text(json.dumps(catalog,ensure_ascii=False,indent=2),encoding='utf8')
 # Version metadata only; standalone translation and co-op combat remain unchanged.
 p=dest/'preparar_distribuicao.py';s=p.read_text(encoding='utf8').replace("'version':'localization-2.5'","'version':'infrastructure-2.5.1'").replace("'schema':1,","'online_native_picker':True,'schema':1,");p.write_text(s,encoding='utf8')
 p=dest/'build_candidate.py';s=p.read_text(encoding='utf8').replace("'version':'localization-2.5'","'version':'infrastructure-2.5.1'");p.write_text(s,encoding='utf8')
 def run(*args):subprocess.run([sys.executable,*map(str,args)],check=True)
 run(dest/'recompilar.py','--gdre',WORK/'coop_lab/tools/gdre/gdre_tools.exe')
 translation=WORK/'coop_lab/translation25_release2'
 run(dest/'build_candidate.py','--source',WORK/'coop_lab/base22','--target',runtime)
 run(dest/'preparar_distribuicao.py','--source',WORK/'coop_lab/base22','--runtime',runtime,'--translation-runtime',translation)
 # The candidate builder intentionally produces no personal profile.
 shutil.copy2(dest/'BUILD.json',runtime/'BUILD.json')
 print('Game integration built: native coop save picker for online; translation pack reused unchanged.')
if __name__=='__main__':main()
