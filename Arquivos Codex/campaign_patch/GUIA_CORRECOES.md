# Co-op LAN em duplas — correção v4

Esta versão corrige a arena da campanha: mínimo de 12 × 10 unidades, dois inimigos limitados à mesma área que os jogadores. O convidado recebe o aviso do treinador e as barras de introdução enquanto a batalha é preparada. Os logs de posição e HP agora são amostrados para reduzir escrita durante o jogo. A arena de teste v1 continua disponível.

## Instalação nos dois PCs

Extraia `PBA-Coop-Duplas-Fix-patch-v4.zip` **na pasta do jogo original 0.6.2a**, criando `campaign_patch`. Execute no PowerShell:

```powershell
python .\campaign_patch\instalar_campanha.py
```

O instalador cria uma **nova** pasta `PBA-Coop-Duplas-Fix`; não instale sobre a v3. Ele aceita apenas o EXE/PCK original conhecido, verifica os hashes, mantém a Thunder Stone no Mart de Viridian, Haunter sem spawn extra e evolução de Haunter por troca. Os saves originais e as instalações anteriores permanecem intactos. Ambos os PCs precisam da v4 porque o protocolo de rede mudou.

Na nova pasta, anfitrião:

```powershell
python .\iniciar_campanha.py host
```

Convidado (use o IPv4 Radmin do anfitrião):

```powershell
python .\iniciar_campanha.py guest 26.123.45.67
```

A porta padrão é UDP 24620. Para mudar, passe `--porta 24630` nos dois comandos. Espere `LAN conectada`, caminhem juntos até Ryan ou Drew na Route 2 e deixem o anfitrião iniciar o encontro. O convidado deve ver o aviso de desafio, as barras de entrada e, depois, os dois adversários ativos. Testem mover e atacar com o Pokémon do convidado **antes e depois** de derrubar o primeiro inimigo. Confirmem que o inimigo restante não sai da área marcada.

Teclado original da campanha: setas para mover, Q/W/E/R para golpes; gamepad: analógico/direcional e A/B/X/Y. `F8` cancela a luta; `F10` fecha a sessão. Para importar cópias de saves separados, cada PC usa `--save "C:\Testes\seu_save.json"` em seu próprio comando. A luta continua sem gravar progresso ou recompensas.

Para reproduzir apenas a rede na arena antiga, use `--arena` em ambos os comandos. Se houver travamento, envie `logs/host.log`, `logs/guest.log` da nova instalação, informando qual treinador e a ordem dos nocautes. O arquivo `campaign_audit.jsonl` de cada perfil contém as transições de luta e amostras de HP.

## Reverter

Feche o jogo e execute dentro de `PBA-Coop-Duplas-Fix`:

```powershell
python .\restaurar.py
```

Isso restaura o PCK anterior verificado dessa instalação. A v3 continua na pasta própria, caso queira comparar. Os ginásios ainda não foram integrados à sessão LAN.
