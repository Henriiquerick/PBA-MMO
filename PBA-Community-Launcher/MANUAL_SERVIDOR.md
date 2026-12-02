# Servidor Alpha01.1

Use o painel descrito em COMECE_AQUI.md. Ele administra **localmente** o mesmo relay TLS; não abre API administrativa na internet e não simula combates. O host ainda executa IA/dano/recompensas. Saves continuam nos clientes.

## Código e credenciais

- Código compartilhado de seis dígitos: válido por24h para autorizar novos dispositivos, com salt e PBKDF2-100000 no servidor. O texto é guardado somente como DPAPI para o operador poder vê-lo no painel.
- Cada autorização emite segredo individual aleatório256bits; no servidor fica hash, no cliente DPAPI do usuário Windows. Nome de apresentação não é prova de identidade.
- Até cinco códigos incorretos por IP e30 no total em cinco minutos. Limite/contagem é em memória; reinício administrativo reinicia a janela. Certificado/limites TLS continuam ativos.
- **Gerar código** troca o código para novas autorizações e para o servidor antes da alteração. **Revogar acessos** invalida as credenciais emitidas; os jogadores precisarão autorizar novamente. Inicie o servidor após mudar a configuração.
- Uma sala automática, dois lugares. Reconexão do mesmo dispositivo reserva o papel por30s. Sala cheia é informada claramente. Não há grupos dinâmicos.
- Se o host cair, o guest também encerra o transporte e o jogo usa a recuperação existente. Não há promoção do guest nem migração de autoridade. Reabram a sessão, confirmando o save.

O operador pode configurar `code_required=false` **somente** com `bind=127.0.0.1`, para laboratório. O processo recusa iniciar esse modo em bind público. Não há botão que desproteja o acesso externo.

## Confiança TLS

O painel instala certificado no armazenamento CurrentUser e o preserva enquanto válido. Não gere certificado novo por início. Arquivo `.pba-access` exportado contém endereço/porta/fingerprint e prazo, sem código/credencial privada. Servidor personalizado requer importação explícita de arquivo recebido de operador confiável; o cliente nunca captura e aceita automaticamente um certificado de IP desconhecido.

Para distribuição oficial sem confirmação técnica por jogador, o mantenedor assina o arquivo exportado usando a chave publicadora existente e o inclui com `Preparar-Release.bat -AcessoOficial caminho`. A chave privada publicadora não deve ir para o notebook nem para o GitHub. Certificado privado TLS também nunca acompanha uma distribuição.

## Rede externa

Reserve o IP local do notebook no DHCP. Encaminhe **TCP44330** no roteador ao notebook. Crie regra do Firewall do Windows limitada ao EXE/porta no perfil apropriado, após revisar seu caminho. O programa não faz essas alterações automaticamente.

```powershell
New-NetFirewallRule -DisplayName 'PBA Relay Alpha TCP' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 44330 -Program 'C:\PBA-Server\PBA-Relay.exe'
```

Não encaminhe UDP24620: ele é a ponte local dos clientes. LAN direta continua usando ENet/UDP e é um caminho separado.

Se o WAN do roteador estiver em10/8,172.16/12,192.168/16 ou100.64–100.127, ou diferir do IP público externo, pode haver NAT adicional/CGNAT. Confirme com o provedor. Alternativas: IPv4 público do provedor ou hospedagem Windows publicamente acessível. Podem ter custo, nenhum serviço foi contratado. DNS dinâmico acompanha IP público variável, mas não resolve CGNAT. Não use DMZ nem desative proteções.

O diagnóstico local apenas comprova o processo local. Teste um cliente em rede externa, sem Radmin/Hamachi, pelo endereço público. Confirme estado, autorização, dois saves, batalha, retorno, queda e reconexão. Testes desta sprint usaram loopback; não comprovam acesso pela internet.

## Operação e recuperação

Instalação, código e certificado ficam no usuário Windows operador. Configuração/suspensão ao fechar tampa e energia devem ser ajustadas conscientemente no Windows; não foram alteradas pelo programa. Mantenha ventilação e alimentação adequadas. Inicialização automática via Agendador é opcional e deve usar o mesmo usuário do certificado.

O painel inicia o relay diretamente, sem PowerShell persistente ou renderização. Os BATs antigos continuam disponíveis como alternativa. O PID é conferido antes de encerrar. A presença vem de um arquivo local, sem interface administrativa remota. Logs ficam em `logs`, sem códigos ou tokens; o estado local de presença fica em `admin-status.json`.

Para atualizar, pare, preserve suas configurações e o certificado Windows, copie apenas binários/scripts próprios da nova versão e inicie. Para reverter, volte à pasta anterior. Nunca redistribua pasta já configurada: ela contém hashes e credenciais protegidas do operador.

Não há persistência central de saves nem backup de campanha do servidor. Guarde suas configurações privadamente. Em outro usuário/computador, gere certificado novo e reprovisione o acesso. TLS/TCP pode aumentar jitter em redes com perda; testes de carga, DDoS e notebook físico ainda pendentes.
