# Relatório Sprint MMO01 — 29/11/2026

Entrega experimental: launcher Windows próprio e relay TLS, sem assets do jogo. Reutiliza gameplay/protocolo2.4 e a tradução2.5 entregue. Base2.4 confirmada por checkpoint/hash/evidências; não homologamos pendências antigas como prontas. Os dois ZIPs anteriores continuam com hashes originais.

## Implementado

- C#/.NET Framework/WinForms, usando compilador já disponível no Windows. Não havia SDK.NET no workspace; evitamos baixar toolchain/runtime para o jogador. EXE depende do Framework4.8 do Windows, não é um single-file que inclua todo o runtime. Interface própria sem artes do PBA.
- UI separada de Updates, Installation e Relay. Solo, LAN, online, tradução, diretórios, configuração, idioma, versão/notas, links oficiais, verificação/reparo/versão anterior.
- Reutilização real de Instalar.ps1/Jogar.ps1, deltas e validação de hashes. Nenhum script de combate alterado, nenhuma migração central de saves. Instalação atômica por diretório versionado/ponteiro, journal/lock, backup original, hash final e validação de espaço livre. Destinos anteriores não são modificados.
- Manifesto schema1 assinado RSA3072-SHA256, chave pública embutida. Chave privada DPAPI fora do workspace/repositório/distribuição. Sem tokens GitHub, URL de remoto vazia até configuração real. HTTPS inclusive antes de seguir redirecionamentos, SemVer/canais, download/cache/cancelamento/retry.
- Relay próprio headless sem Godot. ENet é encapsulado em TLS/TCP via ponte UDP loopback nos clientes. Sala/convites individuais, pin de certificado, versão/protocolo, limites básicos, timeouts e logs por conexão. Autoridade continua no cliente host.
- Scripts de build/assinatura/empacotamento e workflow manual de artefatos, sem publicação, criação de remoto ou mudança de visibilidade.

## Testes executados

| Área | Evidência | Resultado e alcance |
|---|---|---|
| Core/update | core.json |23 casos: SemVer, canais release/pre-release, assinatura válida/adulterada, protocolo, cache, pacote corrompido/incompleto, cancelamento/retry, limiteAPI, HTTPS→HTTP bloqueado antes da requisição, ZipSlip/Windows paths, sem jogo/incompatível, DPAPI. HTTP injetado; não é GitHub público real. |
| Instalador integrado | installation.json | Instalação tradução e completa; duas versões simuladas com mesmo payload; hash final, falha de validação não ativa candidato; rollback; perfil antigo/novo idênticos. Executou PowerShell/instalador reais. |
| Recuperação | recovery.json | Outra repetição install2 falhou durante instalação, deixou versão anterior ativa e candidato incompleto. A causa específica não foi capturada pelo callback antigo: NÃO é PASS. Retentativa sequencial na mesma raiz passou, com migração/hash e rollback. Diagnóstico de stderr melhorado; ensaio falho preservado no laboratório. |
| Abertura solo/offline | launch.json | Jogar.ps1 real, solo nativo e co-op offline em fixtures/APPDATA isolados, Dummy e asserts de save. Não é automação de clique dos botões. |
| Relay vitória | relay.json | Dois clientes TLS autenticados; versão/convite/sala inválidos e papel duplicado recusados; frames excessivos fechados; reconexão/reinício. Batalha real com movimento/dano dos dois, HP, vitória, XP/retorno/saves; localhost apenas. |
| Relay derrota/queda | relay-lose.json / relay-drop_guest.json | Batalhas reais, derrota com recuperação e saída do convidado com controles/retorno do sobrevivente. Mesmo harness e transporte criptografado. |
| Interface | launcher.png e extração final | Renderização WinForms inspecionada; artefato extraído abre/verifica bundle assinado. Fluxos completos por mouse em dois PCs ainda pendentes. |
| Distribuição | delta-audit.json | Recursos adicionados/modificados: scripts, remapeamentos, JSON e arena autorada. Sem EXE/PCK/DLLs/imagens/músicas do jogo base nos ZIPs. Delta contém adaptações de scripts do jogo; auditoria técnica não substitui revisão de licença. |

Todos os jogos de teste silenciosos/Dummy, somente fixtures. Nenhum perfil pessoal executado/migrado por nós. Abertura de certificado e DPAPI exigiu perfil Windows real porque o perfil isolado não conseguia DPAPI; geramos certificado **exclusivo do laboratório**, sem abrir portas/firewall/roteador. Nenhum convite ou certificado privado entra nos pacotes.

Medição no primeiro ensaio com métricas (máquina de desenvolvimento): relay~33,6MiB de RAM,0,219s de CPU acumulada e~2,51MB de payload durante o ensaio. Mediana de ida/volta sintética TLS em loopback~0,132ms; não é latência da batalha pela internet, nem medição do notebook. Consulte os valores exatos no JSON. Cabeçalhos TCP/TLS não entram na contagem de payload. Não foi feito benchmark com4salas.

## Pendências e bloqueios externos

- Nenhum origin GitHub estava configurado. Consulta de API foi testada por respostas injetadas; URLs reais, autenticação/distribuição de repo privado e download de release publicada dependem de configuração. Nenhuma release foi publicada.
- Notebook/CGNAT/firewall/port forwarding e duas redes externas não disponíveis. Manual traz teste sem VPN; localhost não comprova internet. TLS/TCP pode piorar jitter sob perda, precisa homologação.
- Autoatualização do launcher/bootstrapper fica pendente conforme alternativa permitida no pedido. Atualizador do mod foi implementado; executável inicial ainda sem assinatura Authenticode.
- Não é servidor autoritativo: host precisa estar jogando e permanece confiável para simulação/recompensas. Não há economia/banco central, matchmaking ou migração de saves ao servidor.
- Nenhuma auditoria de segurança formal, teste de carga/DDoS ou garantia de compatibilidade Windows10 físico. Gamepad/servidor ONLINE original não foram retestados.
- UI usa seletor nativo para LAN. Online seleciona perfil/slot no launcher; esse fluxo e todas as novas funções precisam ser exercitados pelos dois testadores com cópias de saves antes de distribuir amplamente.
- Pendências2.4: triangulação sem reprodução atribuível, crash nativo de encerramento e espectador desativado. Não tentamos ocultá-las nesta sprint.

Manuais: MANUAL_LAUNCHER.md, MANUAL_SERVIDOR.md, GUIA_PUBLICACAO.md. Pacotes locais de revisão; não declarar stable antes da homologação.
