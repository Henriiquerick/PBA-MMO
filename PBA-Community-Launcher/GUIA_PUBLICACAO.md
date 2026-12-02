# Publicar uma atualização que o launcher reconhece

Repositório confirmado pelo usuário/API: [Henriiquerick/pokemon-PBA-Coop](https://github.com/Henriiquerick/pokemon-PBA-Coop).

## Por que a versão publicada não atualizou

A [release-pt-br-1.0](https://github.com/Henriiquerick/pokemon-PBA-Coop/releases/tag/release-pt-br-1.0) é pública, não é draft e está marcada como pre-release. Em29/11/2026(local), continha um único asset, `PBA-Mod-PTBR-patch-v1.0.zip`,8871802bytes. SHA256:

`5c94086d816e6a0377653f458211ca30bade82922f3693dd975afd2f6c1779b4`

É exatamente o patch PT-BR2.5 anteriormente entregue, renomeado. Não havia `pba-update.json` nem `pba-update.sig` como assets. O pacote também não contém esse contrato assinado de atualização. Além disso, a distribuição01 tinha repository e URL do pacote vazios. Portanto o updater não tinha configuração/origem/assinatura/versão de manifesto para aceitar uma atualização. A marcação pre-release não é a causa: o canal alpha usa listagem de releases e já inclui pre-releases. A tag não determina a versão do mod.

Agora o launcher vem com o repositório correto e mensagens de release incompleta. Não removemos verificações nem aceitamos o ZIP antigo como atualização sem assinatura. A consulta real ao seu GitHub foi executada; uma atualização pública completa depende de publicar os assets abaixo após aprovação.

## Um comando administrativo

No workspace de manutenção Windows, execute:

```powershell
.\mmo_sprint011\Preparar-Release.bat
```

O script reutiliza build, deltas e instalador; gera pacote/manifesto/hashes/assinatura/changelog e valida a distribuição. O padrão é tag planejada `mmo011-alpha1`, mod `2.5.1-alpha.1` e launcher `0.1.1`. Não publica nada. Requer ferramentas de manutenção (Python e as fontes/base verificadas), que os jogadores não precisam instalar.

Chave privada existente: `%LOCALAPPDATA%\PBA-Publisher\signing.dpapi`, no mesmo usuário Windows que criou a assinatura. Não gerar outra chave por release. Somente `config/trusted-key.xml` é público/incorporado ao EXE. Não envie privada, tokens ou credenciais ao GitHub. Workflow prepara binários para revisão; assinatura DPAPI continua local.

Opcional, para incluir o servidor oficial automaticamente:

```powershell
.\mmo_sprint011\Preparar-Release.bat -AcessoOficial 'C:\Acessos\servidor.pba-access'
```

O arquivo vem da exportação pública do painel. Revise endereço/porta antes de assinar. Não use arquivo de servidor desconhecido, nem incorpore IP de teste/Radmin como servidor público.

## Arquivos que precisam ser enviados

Crie primeiro um **rascunho** de release com a tag exata **mmo011-alpha1**. Após revisar e aprovar, publique como **pre-release**. Envie estes quatro arquivos **individualmente**, mantendo os nomes:

1. `mmo_sprint011/artifacts/pba-update.json`
2. `mmo_sprint011/artifacts/pba-update.sig`
3. `mmo_sprint011/artifacts/pba-mod-2.5.1.zip`
4. `mmo_sprint011/artifacts/pba-launcher-0.1.1.zip`

O manifesto aponta para HTTPS desse repositório/tag/nomes. Não altere JSON, nomes ou tag depois de assinar. Para mudar qualquer um, execute o script novamente com os parâmetros corretos. Não envie apenas um ZIP contendo esses quatro arquivos: a API precisa vê-los como assets separados.

Para novos jogadores, anexe também `PBA-Community-Launcher-01.1.zip`; para operadores, `PBA-MiniMMO-Server-01.1.zip`. Esses ZIPs completos não substituem os quatro assets do contrato. Copie o CHANGELOG como notas.

Não promovemos esta alpha a stable. Publicação exige aprovação do mantenedor; nenhuma release foi criada/editada/publicada pelo agente.

## Validar após publicar

Abra o launcher com canal alpha. A versão nova deve aparecer e ser baixada/assinada/instalada automaticamente se já houver base compatível e instalação gerenciada. Confirme o save visualmente, salve, reabra e teste o amigo. O código de versão vem do manifesto, não da tag/ZIP. A atualização do launcher usa pacote próprio e bootstrap após encerrar o processo; preserve `launcher-backup` até homologar.

Foram testadas localmente duas versões de mod realmente diferentes e assinadas (2.5.0→2.5.1), além do handoff real0.1.1→0.1.2 do launcher com configurações preservadas. Isso não é prova de download da nova release ainda não publicada. A etapa pública final é manual e depende da aprovação/upload acima.

## Desenvolvimento e limites

`Build.ps1 -Version X.Y.Z` compila os binários próprios. `Preparar-Release.ps1 -VersaoLauncher X.Y.Z -VersaoMod ... -Tag ...` usa esses valores. Mod e launcher têm versões separadas; jogo base continua0.6.2a, protocolo2.4, servidor0.1.1. ZIPs de update do launcher contêm somente binários próprios, sem configurações/saves. Mudança de engine/base exige compatibilidade explícita, não um aumento de versão.

Coloque `workflow/prepare-release.yml` em `.github/workflows` do repositório real para build manual e artefato de revisão. Não recebe privada, não publica nem modifica visibilidade. Não foi executado no GitHub nesta sprint.

Empacotamento usa allowlist e recusa PCK/EXE/DLL do jogo, saves, configurações pessoais e padrões de chaves/tokens. Os deltas herdados incluem adaptações de scripts do jogo; checagem técnica não concede licença. Revise regras do projeto antes de distribuição pública. O jogo original é sempre obtido separadamente do The Daigan.
