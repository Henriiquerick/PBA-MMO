# Sprint MMO01.1 — correções e validação

29/11/2026, alpha de revisão. Conexão inicial da01 foi homologada pelo usuário; não foi tratada como homologação das mudanças01.1.

## Correções entregues

- Interface principal com nome, servidor, código, estado, versões e três modos. Portas, certificados, IDs, sala, papel e slot numérico foram retirados da operação comum. Configurações antigas do mesmo usuário Windows preservadas.
- Código6dígitos, PBKDF2/salt,24h para novas autorizações e limitação de tentativas. Credencial individual256bits/DPAPI e hash no operador. Nomes iguais não compartilham identidade.
- Papéis automáticos, sala única, reserva30s para reconexão e erro sala cheia. Queda do host encerra o guest; nenhuma migração de autoridade.
- Seleção visual nativa de saves no jogo para online, com o mesmo guard de Pokémon apto/importação explícita. Marcador local temporário contém apenas papel/porta/prazo, nunca credencial.
- Painel gráfico local com certificado preservado, código, presença, iniciar/parar/reiniciar, acesso confiável, diagnóstico e logs. Corrigido bloqueio do Iniciar quando PowerShell era chamado com pipes: painel inicia o mesmo relay diretamente, sem PowerShell persistente. Corrigida leitura da lista de presença/normalização de caminhos Windows.
- GitHub oficial preenchido: Henriiquerick/pokemon-PBA-Coop. Diagnóstico real da release antiga, erros claros, alpha com pre-releases e atualização automática quando houver assets assinados compatíveis.
- Preparar-Release.bat centraliza build, deltas existentes, manifesto, hashes, assinatura, changelog e validação. Nenhuma publicação automática.
- Bootstrap próprio para substituir o launcher fechado, verificar assinatura/hash/versão do EXE, guardar backup, conferir saúde e restaurar em caso de falha. Configurações/saves não são arquivos substituíveis do pacote.

## GitHub real: causa confirmada

API pública consultada e asset baixado/conferido: release-pt-br-1.0 é pre-release pública, com um ZIP8871802bytes de SHA5c94086d... — o mesmo PT-BR2.5 renomeado. Faltam pba-update.json e pba-update.sig como assets; o launcher01 ainda tinha repository/URL vazios. Updater real consultou o repositório e recusou corretamente esse material incompleto. Evidências github-diagnosis.json e github-check.json. Nenhuma validação foi removida.

A próxima release planejada mmo011-alpha1 tem quatro assets locais assinados prontos para revisão. Não criamos/editamos/publicamos release; upload/publicação exige aprovação. Portanto o **download público da nova versão ainda depende dessa etapa manual**. Guia traz os nomes exatos.

## Testes

| Teste | Resultado/alcance |
|---|---|
| Updater core |23 casos PASS: assinatura/versão/canais, cache, cancelamento/retry, corrupção/incompleto, limiteAPI, HTTPS→HTTP recusado, ZipSlip/Windows paths, sem jogo/incompatível e DPAPI. HTTP injetado para casos adversos. |
| Acesso/bootstrap |21 casos PASS: credenciais distintas, nome não autentica, hash no servidor, revogação, expiração, rate limit, modo sem código externo recusado, DPAPI, endereço copiado com porta e selfupdate/falha/rollback/configurações/assinatura inválida. |
| Relay automático | Vitória e drop_guest reais PASS: duas autorizações, papéis automáticos, código incorreto/sala cheia, reconexão mesmo papel, persistência após reinício sem código, host perdido fecha guest e combate real com dano/HP/retorno. Loopback, não internet externa. |
| Menu nativo | PASS renderizado: fixture importada no slot visual2, selecionada na tela nativa, botão online abre Campaign com papel/porta do relay. Sem selecionar save pessoal. Primeiro harness perdeu a coroutine junto com a tela e expirou; corrigido com probe independente do root. Captura final inspecionada. |
| Painel | Botões WinForms reais PASS: configurar sem regenerar certificado, gerar código protegido, iniciar/reiniciar/parar e mostrar dois jogadores autenticados. Ensaios anteriores revelaram bloqueio do processo auxiliar e leitura da presença; corrigidos e retestados. |
| Mod2.5.0→2.5.1 | Duas versões realmente diferentes, assinadas com a chave existente, instalador real, perfis byte a byte idênticos, rollback PASS. Distribuição local; não é release GitHub nova publicada. |
| Launcher0.1.1→0.1.2 | Handoff de processos real PASS com pacote local assinado, executável anterior fechado, novo processo/saúde e configurações idênticas. Também passou recuperação por nova abertura após interrupção em awaiting_health, restaurando os bytes da0.1.1 por helper externo. Corrigida a passagem de caminhos Windows terminados em barra, que unia argumentos do helper. O0.1.2 foi somente candidato de teste; distribuição final é0.1.1. |
| Escopo do jogo | Só coop/coop_start.gdc e coop/pt_br.json diferem do PTBR2.5. Combate, dados, transporte Godot e tradução exclusiva mantidos; protocolo continua2.4. PCK de tradução ee342b43... reaproveitado intacto. |

Jogos executados com áudio Dummy e APPDATA/fixtures isolados. Nenhum save pessoal usado. Certificado e DPAPI dos testes exigiram o usuário Windows por limitação do perfil isolado. Não alteramos firewall/roteador/energia. Navegador via computer-use indisponível; consulta pública foi feita pela API, sem credenciais GitHub.

## Pendências de homologação

Publicar os quatro assets após aprovação e testar o update via GitHub; novo fluxo em dois PCs/redes externas sem VPN; importação do acesso personalizado pelo usuário; operação no notebook e Windows10 físico; controle físico. TLS/pinning continuam obrigatórios, e não foi feita auditoria formal de segurança/carga/DDoS.

Servidor oficial/endereço residencial não foi fixado no código. Provisionamento oficial assinado é suportado; para servidor personalizado, arquivo de operador confiável exige confirmação explícita. Nunca aceitamos automaticamente certificado de IP desconhecido.

Não há mundo global, banco central, migração de autoridade, novas regras de combate ou expansão da tradução. Pendências2.4 (triangulação sem causa reproduzida, encerramento nativo e espectador desativado) continuam abertas. Dois ZIPs da01 e versões anteriores preservados.
