# Servidor inicial — relay TLS Alpha 01

Este processo próprio não contém jogo, engine Godot nem assets. Ele reúne dois clientes por sala e retransmite datagramas ENet dentro de TLS1.2/TCP. A autoridade continua no **cliente host**. Saves, campanha, XP e trocas continuam nos clientes. Não há banco central nem servidor autoritativo de MMO.

## Instalar no notebook

Windows11/Ryzen3500U/12GB é um alvo razoável para o relay pequeno, mas o consumo medido nesta entrega é da máquina local de desenvolvimento, não desse notebook. Requer .NET Framework4.8, disponível no Windows atual; não requer ferramentas de desenvolvimento. Windows10 físico ainda não homologado.

1. Extraia todo `PBA-MiniMMO-Server.zip` numa pasta com permissão de escrita.
2. Execute `Instalar-Servidor.bat`. Cria `server.json` e `server-public.json`. A chave TLS privada não exportável permanece no armazenamento de certificados **do usuário Windows atual**. Use sempre essa conta para iniciar o servidor. Não foi criado serviço Windows.
3. Execute duas vezes `Criar-Convite.bat`: IDs diferentes, **mesma sala**, um papel host e outro guest. A chave aleatória é mostrada uma única vez; encaminhe cada convite ao respectivo jogador por canal privado. No arquivo fica somente SHA256 de um segredo aleatório de256bits. Não use senhas humanas.
4. Execute `Iniciar-Servidor.bat` e `Diagnosticar-Rede.bat`. O diagnóstico primeiro é local. O processo roda sem janela de renderização, com logs em `logs` e registro PID/data. `Parar-Servidor.bat` encerra somente o processo registrado com caminho/data correspondentes.

Exemplo em PowerShell, dentro da pasta extraída:

```powershell
.\Instalar-Servidor.bat -Nome PBA-Alpha -Porta 44330
.\Criar-Convite.bat -Id jogador1 -Sala amigos -Papel host
.\Criar-Convite.bat -Id jogador2 -Sala amigos -Papel guest
.\Iniciar-Servidor.bat
.\Diagnosticar-Rede.bat
.\Parar-Servidor.bat
```

Não rode instalação novamente sobre `server.json`: ela recusa substituir certificados/convites. Para mudar porta/limites, pare, edite e reinicie. Padrão:4salas,16conexões, uma função por sala, handshake10s, timeout60s, frames≤65507bytes, até1MiB/s e1500frames/s por cliente. Não há interface administrativa de rede. Para revogar um convite, `enabled=false` e reinicie. Revogação/novo convite carregam no reinício, que desconecta clientes.

## Tornar acessível de outra rede

O notebook precisa estar ligado e o relay precisa receber conexões de entrada. Um IP192.168.x.x/10.x.x.x do notebook não é um endereço público. Reserve o IP local no DHCP do roteador.

Para **este relay**, abra/redirecione **TCP44330**, não UDP44330. UDP24620 existe somente nos PCs clientes como ponte local. Se optar por ENet direto sem relay, esse outro caminho usa UDP e exige encaminhamento até o host; não é o modo online do launcher desta entrega.

No Firewall do Windows, crie regra de entrada limitada ao executável/porta do relay, no perfil apropriado. Exemplo administrativo, somente após revisar o caminho real:

```powershell
New-NetFirewallRule -DisplayName 'PBA Relay Alpha TCP' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 44330 -Program 'C:\PBA-Server\PBA-Relay.exe'
```

No roteador, encaminhe TCP44330 do IP público para TCP44330 do notebook. Não desative firewall, antivírus nem abra DMZ. Se houver dois roteadores, trate ambas as camadas ou peça auxílio ao responsável pela rede. O servidor não configura roteador/UPnP automaticamente.

Compare o endereço WAN exibido pelo roteador com o IP público visto externamente. WAN em100.64.0.0/10 (100.64–100.127),10/8,172.16/12 ou192.168/16, ou diferença de WAN/público, é indício de CGNAT/NAT adicional; confirme com o provedor. Uma regra local sozinha não resolve CGNAT. O relay nesta sprint usa IPv4.

Alternativas: pedir IPv4 público ao provedor ou hospedar o mesmo EXE num Windows acessível publicamente. VPS/IPv4 adicional podem ter mensalidade e custo de tráfego; solicite cotação antes de contratar. Nenhum serviço pago, conta ou túnel externo foi adotado. DNS dinâmico pode acompanhar mudanças do IPv4 público, mas não elimina CGNAT. Configure o DNS/IP no launcher, nunca fixe IP no código. Atualizar o endereço não exige recompilar.

## Homologar de verdade sem VPN

1. Desligue Radmin/Hamachi nos dois clientes. Um deve estar em outra rede, por exemplo conexão móvel; não use apenas dois computadores no mesmo Wi-Fi.
2. O operador envia `server-public.json` (endereço público preenchido, porta e fingerprint) e convites individuais por canal privado. Cada um configura seu launcher.
3. Clique **Estado do servidor** em ambos. Confirme serviço pba-relay, protocolo2.4, mínimo2.5.0. Se somente localhost funciona, revise firewall, WAN, CGNAT e roteador.
4. Host/guest abrem **Jogar online**, cada qual com seu perfil/slot apto. Andem, façam batalha dupla, testem KO/substituição, XP, retorno e troca com saves de teste.
5. Encerrem o guest e reconectem; depois parem/reiniciem o relay. Confirmem liberação de controles e perfis intactos antes de retomar. Não reiniciem durante uma troca pendente.
6. Coletem logs do jogo e métricas de sessão do relay, sem convites/settings/saves. Relatem localidade/rede, ping, perda e tempo aproximado. Não declarar internet validada com base no teste local entregue.

TLS exige fingerprint correto e certificado válido. Não há opção de ignorar a validação. O certificado criado dura um ano; a renovação exige atualizar o fingerprint dos clientes por canal confiável. Não reutilize certificado/chave do laboratório desta entrega; nenhum deles acompanha o ZIP.

## Energia, atualização e recuperação

Configure no Windows a suspensão ao usar tomada para não interromper o servidor; mantenha ventilação e tampa conforme configuração consciente do proprietário. O instalador não altera energia automaticamente. Inicialização automática opcional via Agendador de Tarefas deve usar a mesma conta do certificado; não foi configurada nesta máquina.

Para atualizar, pare o processo, preserve `server.json`, `server-public.json`, logs e certificado do usuário, troque somente binários próprios de uma distribuição verificada, então reinicie/diagnostique. Se falhar, volte ao EXE anterior. Não há migração de saves do servidor.

Não existe `Backup-Servidor.bat` de saves porque não há persistência central. Guarde cópia privada de `server.json`/configuração e seu perfil Windows. O certificado não exportável não acompanha um ZIP de backup; outro computador deverá gerar certificado novo e publicar novo fingerprint. Convites podem ser revogados/substituídos. Nunca redistribua um diretório de servidor já configurado.

Logs separados por conexão/sala registram papel, duração e bytes de payload; o log do processo registra tipos de encerramento. Não incluem tokens, Pokémon ou saves. Estão no disco do operador; controle acesso e retenção. TLS e limites básicos foram exercitados localmente; não equivalem a auditoria de segurança ou proteção contra DDoS. Host malicioso continua tendo autoridade de combate.
