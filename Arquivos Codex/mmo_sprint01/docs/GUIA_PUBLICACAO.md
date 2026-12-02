# Preparar próximas versões

Nenhum repositório remoto foi encontrado: `Github-Version/.git/config` contém apenas core e não tem origin. Não criamos repositório, release, serviço externo ou token. O ZIP é um artefato local para revisão, não uma publicação homologada.

## Contrato de release

O launcher consulta a [API oficial de Releases](https://docs.github.com/en/rest/releases/releases) sem autenticação para repositórios públicos. Configure o mesmo `owner/repository` real em `config/distribution.json` antes do empacotamento ou no campo do launcher. São necessárias três assets na mesma release:

- `pba-update.json`: bytes UTF8 exatos, schema1;
- `pba-update.sig`: assinatura RSA-SHA256 PKCS#1v1.5 em Base64 sobre os bytes exatos do JSON;
- pacote ZIP indicado no manifesto com HTTPS, tamanho e SHA256.

Alpha deve ser pre-release e conter channel alpha. Stable exige aprovação/homologação, release normal e channel stable. Não promova esta entrega automaticamente. Manifestos descrevem launcher/mod/base separadamente e trazem compatibilidade, protocolo, cliente mínimo, notas, hashes e dependências. Esta versão aceita deltas independentes com dependencies vazio; recusa dependências desconhecidas. Não pressupõe compatibilidade de nova build do jogo.

A chave pública RSA3072 está em `config/trusted-key.xml`, incorporada no EXE no build. A chave privada foi criada **fora do workspace**, em `%LOCALAPPDATA%\PBA-Publisher\signing.dpapi`, protegida por DPAPI do usuário Windows que executou a assinatura. Não está no ZIP nem no Git. Mantenha backup protegido dessa chave e do perfil/credenciais Windows; DPAPI não é portável apenas copiando o arquivo. Não gere uma chave nova por release: os launchers existentes só confiam na pública original. Rotação de confiança e autoatualização do launcher ficam para sprint posterior.

No workspace de desenvolvimento, com a base e o patch2.5 já verificados:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File mmo_sprint01/scripts/Build.ps1
python mmo_sprint01/scripts/Prepare-Release.py --repository SEU_OWNER/SEU_REPO --tag SUA_TAG --version 2.5.0-alpha.1
.\mmo_sprint01\bin\PBA-Publisher.exe sign "$env:LOCALAPPDATA\PBA-Publisher\signing.dpapi" mmo_sprint01/artifacts/pba-update.json mmo_sprint01/artifacts/pba-update.sig
.\mmo_sprint01\bin\PBA-Publisher.exe verify mmo_sprint01/config/trusted-key.xml mmo_sprint01/artifacts/pba-update.json mmo_sprint01/artifacts/pba-update.sig
python mmo_sprint01/scripts/Package.py
```

`SEU_OWNER/SEU_REPO` e `SUA_TAG` são campos que você deve substituir pelo repositório real e tag planejada; não execute literalmente. O pacote local entregue deixa URL vazia de propósito enquanto o remoto não está definido. O downloader recusa URL vazia/HTTP; para publicação, gere novamente URLs HTTPS reais e assine novamente. Não editar o manifesto após assinar.

`Prepare-Release.py` reutiliza os deltas/instalador2.5; não recria o patch nem baixa/extrai artes do jogo. Requer o workspace de manutenção (base local, coop_localization25 e builds verificadas) para auditoria. As fontes próprias do launcher/relay são compiláveis de forma independente com Build.ps1 e a chave pública; não requerem o jogo.

Para uma futura sprint, faça o novo produtor de deltas escrever o mesmo contrato de manifesto e pacote com um único `Instalar.ps1` compatível com `Origem/Destino/MigrarDe/SomenteTraducao/SemMigracao`. Atualize o gerador de release, não o launcher, se protocolo/schema continuarem compatíveis. Não altere o formato dos deltas sem necessidade.

## Automação sem publicação automática

Copie `workflow/prepare-release.yml` para `.github/workflows/prepare-release.yml` do repositório real. Workflow manual Windows compila somente EXEs próprios, hashes e pública, e guarda artefato de revisão. Não precisa de jogo/base/saves/chave privada nem permissão de escrita em contents. Não foi executado no GitHub nesta sprint: falta remoto configurado. A assinatura final e os deltas aprovados são preparados localmente; a chave DPAPI não deve virar secret de CI. Uma futura assinatura remota exigirá cofre de chaves e autorização próprios.

Faça uma release **rascunho**, anexe assets e confira o destino das URLs. Só publique após revisão e testes. Não altere a visibilidade do repositório por causa do updater. Se privado, a API sem token não permitirá distribuição; use backend autenticado ou hospede assets públicos assinados após avaliar licença. Não embarque PAT dos mantenedores no cliente.

## Conteúdo permitido e revisão

Package.py usa allowlist: binários próprios, fontes próprias, scripts, manuais, provas resumidas e pacote derivado dos deltas existentes. Recusa saves, configurações de usuário/servidor, PCK completo, DLLs do jogo, certificados privados e padrões de credenciais. Nunca copie `lab`, logs pessoais ou `userdata` para uma release.

A auditoria de deltas confere os recursos modificados em ambos os PCKs: scripts compilados, remapeamentos, JSON e a arena de teste autorada; não adiciona imagens, músicas ou bibliotecas nativas do jogo. O índice de PCK inclui nomes/referências dos recursos existentes. Deltas incluem substituições de scripts do jogo adaptados pelo mod; a checagem técnica de extensões não concede licença nem resolve por si direitos de redistribuição desses trechos. Revise as regras do projeto original antes de publicação pública. O jogo completo é sempre obtido pelo jogador no canal oficial.

O manifesto autentica as atualizações para um launcher já confiável. O próprio EXE inicial não tem assinatura Authenticode; distribua seu hash por um canal confiável. Não afirme auditoria de segurança formal com base nos testes locais.
