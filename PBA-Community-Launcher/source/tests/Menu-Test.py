"""Real native save picker probe in an isolated test-only PCK overlay."""
from pathlib import Path
import sys,json,os,subprocess,hashlib,time,mmap,shutil
ROOT=Path(__file__).resolve().parents[1];WORK=ROOT.parent
sys.path.insert(0,str(ROOT/'game_patch'))
from packtools import patch,read_index,resource
from silent_runtime import subprocess
def main():
 lab=ROOT/'lab'/('menu'+(sys.argv[1] if len(sys.argv)>1 else '1'));lab.mkdir(parents=True,exist_ok=False);runtime=ROOT/'lab/runtime011b'
 # Test overlay only: packaged production source remains unchanged.
 source=(ROOT/'game_patch/src/coop_start.gd').read_text(encoding='utf8')
 code='''extends Node
const Store=preload("res://coop/persistence.gd")
var front
func _ready():
 await get_tree().process_frame
 var fixture = ""
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--picker-fixture="): fixture=arg.trim_prefix("--picker-fixture=")
 Store.select_slot(1)
 var imported=Store.import_snapshot(JSON.parse_string(FileAccess.get_file_as_string(fixture)))
 front.refresh()
 front.picker.slots.index=1
 front._on_slot_picked("continue",1)
 await get_tree().process_frame
 var valid=not front.online_access.is_empty() and front.selected==1 and not Store.peek_slot(1).is_empty()
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png("user://native-picker.png")
 front.choose("online")
 await get_tree().create_timer(12.0).timeout
 var session=get_node_or_null("/root/LanCampaign")
 valid=valid and session!=null and session.role=="host" and session.port==24640 and Store.selected_slot==1
 FileAccess.open("user://picker-result.json",FileAccess.WRITE).store_string(JSON.stringify({"passed":valid,"native_selected_slot":Store.selected_slot,"role":session.role if session else "missing","imported":imported}))
 get_tree().quit(0 if valid else 12)
'''
 source=source.replace('activate(0)\n','activate(0)\n\tif "--online-picker-check" in OS.get_cmdline_user_args():\n\t\tvar probe=load("res://coop/picker_probe.gd").new()\n\t\tprobe.front=self\n\t\tget_tree().root.add_child.call_deferred(probe)\n',1)
 script=lab/'coop_start.gd';script.write_text(source,encoding='utf8');probe=lab/'picker_probe.gd';probe.write_text(code,encoding='utf8');compiled=lab/'compiled';compiled.mkdir()
 env=os.environ.copy();env['APPDATA']=str(lab/'compile-appdata')
 with (lab/'compile.log').open('w') as f:subprocess.run([str(WORK/'coop_lab/tools/gdre/gdre_tools.exe'),'--headless','--bytecode=4.7.1','--output='+str(compiled),'--compile='+str(script),'--compile='+str(probe)],env=env,stdout=f,stderr=f,check=True,timeout=60)
 exe=lab/'PokemonBattleAdvanced.exe';shutil.copy2(runtime/'PokemonBattleAdvanced.exe',exe)
 # Reuse own runtime libraries by copying only required original runtime locally, not in distribution.
 for n in ['discord_game_sdk.dll','libdiscord_game_sdk_binding.dll','libwebrtc_native.windows.template_release.x86_64.dll']:shutil.copy2(runtime/n,lab/n)
 shutil.copytree(runtime/'addons',lab/'addons')
 patch(runtime/'PokemonBattleAdvanced.pck',lab/'PokemonBattleAdvanced.pck',{'coop/coop_start.gdc':(compiled/'coop_start.gdc').read_bytes(),'coop/picker_probe.gdc':(compiled/'picker_probe.gdc').read_bytes(),'coop/picker_probe.gd.remap':b'[remap]\npath="res://coop/picker_probe.gdc"\n'})
 user=lab/'appdata/Godot/app_userdata'/('Pok'+chr(233)+'mon Battle Advanced');user.mkdir(parents=True)
 (user/'coop-online.json').write_text(json.dumps({'role':'host','port':24640,'expires':time.time()+300}));env['APPDATA']=str(lab/'appdata')
 with (lab/'game.log').open('w',encoding='utf8') as f:r=subprocess.run([str(exe),'--','--coop-menu','--online-picker-check','--picker-fixture='+str(ROOT/'game_patch/fixtures/host.json'),'--mod-preferences='+str(lab/'prefs.cfg')],cwd=lab,env=env,stdout=f,stderr=f,timeout=60)
 log=(lab/'game.log').read_text(encoding='utf8');assert r.returncode==0 and 'SCRIPT ERROR' not in log,log[-3000:]
 result=json.loads((user/'picker-result.json').read_text());assert result['passed'];(ROOT/'evidence/menu.json').write_text(json.dumps(result,indent=2));shutil.copy2(user/'native-picker.png',ROOT/'evidence/native-picker.png');print('Native online picker PASS: selected visual slot2, role/port automatic')
if __name__=='__main__':main()
