from pathlib import Path
import json,hashlib,zipfile,sys,os
ROOT=Path(__file__).resolve().parent.parent
sys.path.insert(0,str(ROOT/'coop_consolidation22'))
from silent_runtime import subprocess
out=ROOT/'Save-Teste-MtMoon-Secundario'
target=ROOT/'coop_consolidation22/logs/package22/installed/userdata/secundario_qa/Godot/app_userdata'/('Pok'+chr(233)+'mon Battle Advanced')/'coop_s3/slot_2/profile.json'
before=target.read_bytes()
result=subprocess.run(['powershell.exe','-NoProfile','-ExecutionPolicy','Bypass','-File',str(out/'IMPORTAR-SAVE.ps1'),'-Destino',str(ROOT/'coop_consolidation22/logs/package22/installed'),'-Perfil','secundario_qa','-Slot','2'],capture_output=True,timeout=30)
assert result.returncode!=0 and target.read_bytes()==before
assert before==(out/'profile.json').read_bytes()
report=json.loads((out/'VERIFICACAO.json').read_text())
report.update({'powershell_import_tested':True,'occupied_slot_refused':True,'gameplay_on_secondary_pending':True})
(out/'VERIFICACAO.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf8')
archive=ROOT/'Save-Teste-MtMoon-Secundario.zip'
with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED) as z:
    for p in sorted(out.iterdir()):
        assert p.is_file() and p.suffix.lower() not in ['.exe','.dll','.pck']
        z.write(p,'Save-Teste-MtMoon-Secundario/'+p.name)
with zipfile.ZipFile(archive) as z:assert z.testzip() is None
print(json.dumps({'zip':str(archive),'bytes':archive.stat().st_size,'sha256':hashlib.sha256(archive.read_bytes()).hexdigest(),'checks':report},ensure_ascii=False))
state=ROOT/'PROJECT_STATE.md'
state.write_text(state.read_text(encoding='utf8')+'\n\n## Save pessoal derivado para secundário — 2026-11-28\nPedido explícito do usuário: cópia exata da posição/progresso MtMoon rev756/eeaee27d, inicial Ivysaur20 convertido a Charmeleon20, dinheiro999999 e reforços Pikachu15/Wartortle25/Graveler35/Alakazam45, NidoranM14 mantido; quatro antigos da equipe movidos ao PC (8 guardados). Original SHA/conteúdo conferidos inalterados. Pokémon/treinador/perfil da cópia com IDs novos para uso simultâneo. Não é fixture de regressão nem parte do ZIP público do mod. Factory Mon nativa gerou/recalculou e curou a equipe em processo Dummy/headless, saída0; nenhum carregamento de campanha pessoal para teste. Coordenadas/restante do progresso preservados em precisão JSON original. Artefato Save-Teste-MtMoon-Secundario.zip com JSON nativo, perfil co-op e IMPORTAR-SAVE.bat/ps1 (slots2/3 vazios); importação PS verificada em destino de laboratório, recusa de sobrescrita verificada. Backup privado da origem e geração em coop_lab/save_secondary_creation. --main-pack é bloqueado neste EXE; a geração utilizou cópia separada do PCK e bootstrap modificado conhecido, sem alterar instalações existentes. Homologação no secundário pendente.\n',encoding='utf8')
