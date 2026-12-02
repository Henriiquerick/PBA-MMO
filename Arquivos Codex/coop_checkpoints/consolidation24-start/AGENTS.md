# AGENTS.md — PBA Mod

## Objetivo
Expandir o Pokémon Battle Advanced com COOP
e localização PT-BR independentes.

## Contexto inicial
- Consultar PROJECT_STATE.md.
- Consultar REUSE_CATALOG.md conforme a tarefa.
- Retomar o último checkpoint.

## Desenvolvimento
- Reutilizar antes de criar.
- Estender antes de reescrever.
- Parametrizar antes de duplicar.
- Preservar funcionalidades aprovadas.
- Evitar abstrações desnecessárias.

## Restrições
- Não comprometer saves existentes.
- Preservar o single-player original.
- Manter tradução independente do COOP.
- Não aplicar patches em versões desconhecidas.
- Não redistribuir recursos do jogo original.

## Validação
- Executar testes direcionados.
- Validar regressões.
- Não inventar evidências.
- Toda execução do jogo pelo agente, inclusive renderizada e diagnósticos de áudio, deve usar áudio silencioso e isolado: preferir `--audio-driver Dummy`. Centralizar no harness; nunca persistir mute nas configurações pessoais nem distribuir o jogo permanentemente mudo.

## Continuidade
- Atualizar PROJECT_STATE.md.
- Registrar componentes no REUSE_CATALOG.md.
- Manter documentação concisa.

## Caminhos e execução
- Base: Windows 0.6.2a, EXE Godot 4.7.1. Não migrar para 0.7.2 sem autorização.
- Alpha e Consolidação 2 preservadas. Trabalho atual: `coop_consolidation22/`.
- Compilar com `recompilar.py --gdre coop_lab/tools/gdre/gdre_tools.exe` (bytecode 4.7.1); conferir erros e arquivos novos, pois o compilador pode retornar zero mesmo com falha.
- Reutilizar `packtools.py`, instaladores e validadores; gerar PCK novo, nunca alterar entradas.
- Solo/tradução: nenhum LanCampaign/CoopPersistence; saves e ONLINE nativos. Co-op: slots próprios, locks e checkpoints.
- Rejeitar hashes desconhecidos; instalador reversível e em pasta nova. Nenhum save pessoal em testes ou no ZIP.
- Não distribuir EXE, PCK completo, DLLs ou ferramentas de extração. Atualizar estado após cada unidade e separar evidência local de homologação em dois PCs.
- Migração de perfis deve ter origem explícita, preservar identidade e recusar destinos existentes. Nunca usar save solo/campaign_input como fallback silencioso para um perfil co-op ausente. Não escolher entre identidades ambíguas apenas pela maior revisão.
- Testes usam fixtures isoladas; perfis pessoais recuperados servem apenas para cópia/verificação, nunca como fixtures. Distinguir resultado funcional de encerramento limpo do processo.

## Consolida??o 2.3 ativa
Pedido fa7dd1ec; trabalho coop_consolidation23. Preservar 2.2 e perfis pessoais. Escopo visual/gin?sio/limites/montarias/XP/logs/tradu??o/clock; n?o reinvestigar shutdown 2.2 nem Discord/triangula??o/risco branco sem evid?ncia nova. Espectador est?vel segue desativado e pendente. Todas as execu??es Dummy. Estado/evid?ncias novos em PROJECT_STATE.md.
