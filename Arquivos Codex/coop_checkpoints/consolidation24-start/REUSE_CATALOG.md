# Catálogo de reutilização

Compatibilidade atual: PBA Windows 0.6.2a, Godot 4.7.1. Referências nativas devem ser verificadas novamente para outra versão.

| Recurso | Caminho / símbolos | Reutilização e limites |
|---|---|---|
| Empacotamento | `coop_consolidation/packtools.py`: `read_index`, `resource`, `patch` | PCK append-only em arquivo novo; valida MD5 e cabeçalho. Não altera origem. |
| Compilação | `recompilar.py` | Bytecode 4.7.1, saída única, rejeita erros antes de atualizar payload. GDRE não vai no ZIP. |
| Salvamento nativo | `src/save_game.gd`: `peek_slot`, `set_slot`, `snapshot`, `write` | Três slots, nomes/tempo/local; manter sem persistência LAN no solo. |
| Persistência LAN | `src/persistence.gd`: `open_profile`, `save_current`, `decode` | Checksum, backup, IDs de jogador/Pokémon, checkpoint seguro. Nunca aceitar save remoto. |
| Campanha LAN | `src/campaign.gd`: `_host_encounter`, `_begin_encounter`, `_finish_local` | ENet direto, simulação host e resultados individuais. Adaptador da Consolidação 2 preservado; 2.1 não amplia campanha. |
| Trocas | `src/coop_trade.gd` | Sessão/UI/aplicação nativas, confirmação dupla e journal; regressão 2.1 em `logs/trade9/result.json`. |
| Localização | `src/pt_br.gd`, `src/pt_br.json` | Catálogo exato com fallback; manter nomes de golpes e identificadores em inglês. Ampliar sem modificar dados lógicos. |
| Mapa/observação | `src/community.gd` e `town_map_panel.gd` | F7 mapa nativo em consulta; F8 observador sem lógica de combate. |
| Especiais | `src/specials.gd` | Seis encontros fixos, duas capturas independentes com quota; captura confirmada na vitória. |
| Testes reais | `validar_*.py`, `fixtures/`, `logs/` | Duas instâncias ENet com APPDATA separados. Master Balls e manipulações de cenário só em autotestes explícitos. |
| Seletor nativo | `src/front_end.gd`, `SaveSlotsMenu`, `PkWindow`, `TitleScreen` | Escolher/importar três perfis antes de conectar; retorno sem relançar. |
| Adaptador de conteúdo | `src/content.gd`, `content_rules.json`, `trainer_index.json` | Definições/requisitos nativos; 325 elegíveis. Cadeias/after_event/Rival separados. |
| Mundo visível | `src/wild_world.gd`, hooks `spawn_zone.gd`/`battle.gd` | Catálogo por região, atributos/consumo próprios; world_state.json por slot, checksum/backup, reserva antes do combate. |
| Idioma e descrições | `src/pt_br.gd`, `locale_extra.json`, `atualizar_localizacao.py` | Opções nativas, preferência por instalação, fallback English; protege golpes. |
| Distribuição atual | `build_candidate.py`, `preparar_distribuicao.py`, `Instalar.ps1` | Dois deltas sobre PCK original, inversão do experimento legado, migração três slots/recibos, solo original sem LAN. |
| Inicialização 2.1 | `coop_consolidation21/src/coop_start.gd` | SaveSlotsMenu/PkMenuList/PkWindow reutilizados; formulários separados, Enter e botões de mouse, uma lista ativa. Sem caminhos técnicos permanentes. |
| Migração/importação 2.1 | `Instalar.ps1`, `Store.import_snapshot`, `campaign._boot` | Origem explícita/recusa vazia; cópia atômica para slot vazio; nenhum fallback solo em produção. Perfil ilegível se distingue de vazio. |
| Interfaces modais 2.1 | `campaign.modal_active`, `pause_menu.gd` | Cooperativo no menu nativo; consulta painéis reais além de Game.is_busy; HUD/atalhos respeitam o estado modal. |
| Arenas individuais 2.1 | `battle.start_battle` | Usar o planejador nativo, incluindo water preferences/height; remover somente preflight extra do mod. Recibos WildWorld preservados. |
| Diagnóstico de áudio | `audio_probe.gd`, `Jogar.ps1 -DiagnosticoAudio` | Gerenciador/assets nativos; APPDATA diagnóstico separado sem saves; sinal digital não equivale a teste auditivo humano. |

Os caminhos `src/`, `logs/` e ferramentas atuais desta tabela referem-se a `coop_consolidation21/`. Os diretórios anteriores permanecem como checkpoints.

Erros conhecidos: GDRE pode retornar código zero após erro de sintaxe; conferir log/arquivo novo. PowerShell 5.1 exige UTF-8 BOM nos PS1; não usar variáveis automáticas `$input`, `$profile`, `$HOME`. Convite confiável pode chegar antes da presença; aguardar disponibilidade sem adquirir lock prematuro. Ao atualizar código, manter ZIP e instalação anteriores intactos.

## Consolidação 2.2 — reutilização e limites

- Recovery: Game.whiteout / Game.state.whiteout_loss / heal_point; guard whiteout_active e can_save protegem penalidade/HP/checkpoint. Não duplicar cura nem penalidades em cada treinador.
- Arena: BattleArena.plan_trainer/_best_trainer agora aceitam search_rings opcional (padrão nativo7; coop14), FREE_BAR e testes preservados. Battle.arena_floor_near e _blocked_at reutilizam colisores, exclusões nativas de corpos/arena_clear; recusar candidato inseguro. rocket12 MtMoon encontrou8x4 score1,0. Não ampliar um retângulo autorado sem nova validação.
- CameraRig.snap_fixed + Battle._clear_arena_props/_restore_arena_props: fluxo visual do guest; congelar/restaurar spawns sem apagar IDs.
- Sinais de singletons Game/Input/Moves/multiplayer: usar métodos vinculados ao nó, não lambdas que capturam nó descartável; ações de menus diferidas. A troca para métodos não resolveu por si só o crash nativo de saída.
- FieldBadge vem de Fields.add_badge: grupo field_badge, mouse ignorado e ocultação enquanto listas/modais nativos estão ativos. Mud Sport é scripts/vfx_mud_patch.gd; raio/mecânica em Dex/BattleFields permanecem nativos.
- silent_runtime.py centraliza todos os processos do laboratório em Dummy. AudioProbe.driver confere Dummy sem exigir pico audível; launchers de jogador mantêm áudio.
- Depurador debug_crash.py anexa somente ao próprio filho sintético após campaign_ready; grava segunda chance e candidatos brutos da pilha, não backtrace simbolizado. P0 aberto: ver relatório22.

## Consolidação 2.3 — componentes em integração
- EncounterFlow: PkWindow/PkMenuList nativos para seleção temporária de slots e aviso; geração de seleção impede timeout antigo cancelar nova escolha. Somente elegibilidade temporária; nunca retirar mons de Game.party.
- GymSequence: battle_opts/pre_battle/post_battle do próprio mapa; preservar arena center/size/type_bonus/color, assim como plataformas e luzes. Cerulean usa wrapper cerulean_interiors.tscn/spawn pw_gym_in. Subcena CeruleanGym isolada não tem jogador.
- Render-ready: preparar quatro combatentes -> warm_combatants/frame_post_draw guest -> ACK -> liberação host/guest; sem cronômetro artificial de início. Registrar primeiro combatente antes de qualquer yield protege isolamento.
- Native CastScale.factor(size): co-op deixa de usar fator online PvP=1; mesma escala do combate solo, sem teto artificial de espécies grandes.
- MountRig.setup/tick: representação remota sem física e sem acompanhante duplicado; mesmos dados/escala/assento do sistema nativo.
- BattleResultsLog.show_results: apresentação dos reports já persistidos, enfileirada para após diálogos/evoluções; não concede XP.

## Consolidação2.3 — reutilização validada
- PkMenuList.set_items recalcula cores para index0; após restaurar index escolhido chamar _refresh_colors para evitar texto branco em fundo branco. Lista nativa renderizada e seleção0,2 PASS em Presentation8. Callbacks diferidos; timeout com geração por escolha.
- MountRig nativo + presença: Dictionary.merge precisa overwrite=true para substituir active=false. Registro/remoção remota e screenshot dos dois Snorlax montados inspecionados em Presentation8. Não replicar física nem duplicar acompanhante no slot montado.
- Clock.session_minutes é uma visão temporária, sem set no relógio persistido. Durante Game.cutscene o getter usa relógio pessoal, respeitando Story.grove_night/set_time(21h); spawns/period consultam Clock. Não sincronizar Game.state inteiro para corrigir relógio.
- BattleResultsLog.show_results(reports,{},0) não concede XP; somente reports após save_current true, enfileirados até acabar Game.is_busy. Painel visto em Diana6. Não reexecutar add_exp para mostrar animação.
- Coletar-Logs.ps1 lê logs/ e userdata/<perfil>/Godot/app_userdata/Pokémon Battle Advanced/{coop_logs,logs}; também audit2.3 de abertura direta. Não copiar installation.json com caminhos/migrações, saves ou journals. Run/session/version/role preservados, SHA deduplica aliases. Collector23 PASS e Launcher8 duas execuções imutáveis.
- Fontes atuais23 em coop_consolidation23; builds finais limpos e ZIP experimental, conferidos por manifest/hash. Histórico21/22 permanece. Arquivo evidence/suite23.json distingue teste lógico/renderizado de homologação2PC pendente.

Instalador23: seis etapas visíveis; validação do ZIP extraído em logs/package23b/result.json PASS0 e PCK exato. Harness300s (primeiro100s expirou, ensaio preservado). Não substituir Hash-Arquivo sem medição: verificação posterior2,354s. Artefato final SHA542f99ce18f97f841a3d71f04013a73dff5016a2b5ec599671ac19514e32d1a7; releases anteriores intactos.

## Exportação inversa co-op→solo
Coop-Para-Single/{Transferir,SaveTools,Desfazer}.ps1: envelope persistence schema1/checksum/lock; snapshot nativo extraído sem reserialização. Validação JSON existente + scanner de propriedade top-level preserva floats/IDs. Native slot mapping1=save.json/2=save1.json/3=save2.json (índices internos0/1/2). Backup+stage atômico para slot vazio, recusa pendências/.bak/.tmp/overwrite; desfazer exige hash igual e preserva a cópia. Teste nativo SaveGame.restore/save em modo solo sem LAN PASS0, APPDATA sintético. Exportador antigo exportar_save.py exige posição relativa à instalação e não seleciona os três slots; novo utilitário independente resolve distribuição Windows sem Python e sem alterar o jogo.
