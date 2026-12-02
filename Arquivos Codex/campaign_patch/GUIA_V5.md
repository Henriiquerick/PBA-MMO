# Pokémon Battle Advanced LAN v5 — sincronização após nocaute

Instale esta versão **nos dois PCs**. Ela conserva a arena ampliada e a introdução do convidado da v4, e corrige a parada dos snapshots após o primeiro inimigo cair e o encerramento quando os dois jogadores perdem.

Extraia o ZIP na pasta **original** do jogo 0.6.2a, criando `campaign_patch`, e execute nela:

```powershell
python .\campaign_patch\instalar_campanha.py
```

Será criada `PBA-Coop-Duplas-V5` ao lado da v4. O instalador verifica EXE/PCK originais, preserva Thunder Stone, as regras de Haunter e os saves. Não use a pasta v4 como origem.

Dentro da nova pasta, no anfitrião:

```powershell
python .\iniciar_campanha.py host
```

No convidado, use o IPv4 Radmin do anfitrião:

```powershell
python .\iniciar_campanha.py guest 26.123.45.67
```

Ambos começam na Route 2. Iniciem a luta com Ryan ou Drew e observem se o Pokémon do convidado continua se movendo **na própria tela** depois do primeiro nocaute. Testem também uma derrota dos dois jogadores: a luta deve acabar e liberar o mapa. Porta padrão UDP 24620; `--porta 24630` muda a porta em ambos. `F8` aborta, `F10` fecha. `--arena` conserva o teste de rede v1. Saves pessoais de teste podem ser copiados separadamente com `--save "C:\Testes\save.json"` em cada comando.

Para reverter, feche o jogo e execute dentro de `PBA-Coop-Duplas-V5`:

```powershell
python .\restaurar.py
```

Se surgir outro bloqueio, envie os novos `logs/host.log` e `logs/guest.log` e informe o treinador e a ordem dos nocautes. A v5 não se conecta à v4.
