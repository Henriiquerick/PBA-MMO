# Pokémon Battle Advanced 0.6.2a — co-op LAN em duplas, v3

Este patch mantém a campanha real na Route 2. Cada PC controla seu personagem e seu Pokémon. Ryan, Drew, Dane e Faye entram com **dois Pokémon adversários ativos ao mesmo tempo**, usando seus times originais. O anfitrião calcula IA, colisões, golpes, dano e HP dos quatro combatentes; o convidado recebe o estado e envia apenas seus comandos. Um efeito de envio mostra o Pokémon do convidado entrando na arena.

Os saves de campanha ficam isolados: o encontro não concede experiência, dinheiro ou progresso e pode ser repetido. A arena LAN v1 continua disponível com `--arena`. A campanha solo sem configuração LAN segue a entrada original.

## Instalar em cada PC

Requer Windows, Python 3.11+ e a **exportação original 0.6.2a**, com `PokemonBattleAdvanced.exe`, PCK original ou `.mod.pck` reconhecido e as três DLLs. Extraia este ZIP na pasta original do jogo, criando `campaign_patch`. Execute no PowerShell nessa pasta:

```powershell
python .\campaign_patch\instalar_campanha.py
```

O instalador cria `PBA-Coop-Duplas` ao lado do jogo. Se a pasta já existir, use outro destino vazio; nunca instale sobre `PBA-Coop-Campaign` v2 nem sobre o jogo original:

```powershell
python .\campaign_patch\instalar_campanha.py --origem "C:\caminho\PBA original" --destino "C:\caminho\PBA-Coop-Duplas-v3"
```

O PCK de entrada é verificado por SHA-256. A instalação guarda `PokemonBattleAdvanced.before-coop.pck`, preserva a Thunder Stone em Viridian, não adiciona Haunter à floresta e mantém a evolução dele por troca. O instalador recusa PCK já modificado e não altera os saves originais. O jogo completo não acompanha este patch.

## Comandos para os dois PCs no Radmin VPN

Abra PowerShell **dentro da instalação nova** `PBA-Coop-Duplas`.

Anfitrião:

```powershell
python .\iniciar_campanha.py host
```

Convidado (troque pelo IPv4 Radmin do anfitrião):

```powershell
python .\iniciar_campanha.py guest 26.123.45.67
```

A porta padrão é UDP 24620. Se precisar de outra, passe a mesma porta nos dois comandos com `--porta 24630`. Espere a mensagem **LAN conectada** nos dois monitores. Não inicie ao mesmo tempo a arena v1 na mesma porta.

Ambos começam na Route 2. Caminhem até Youngster Ryan, ao lado do Rattata no caminho do portão da floresta. O anfitrião deve entrar na linha de visão dele ou conversar. Rattata e Pidgey surgem juntos. Os outros treinadores da Route 2 usam a mesma entrada. Após vencer, perder, abortar com **F8** ou cair a conexão, os dois voltam à rota. Aguarde cerca de cinco segundos para repetir o encontro.

Por padrão, o anfitrião recebe um Bulbasaur 12 e o convidado um Charmander 12 em estados de teste separados. Para importar **cópias** de saves pessoais, cada PC usa seu próprio arquivo:

```powershell
python .\iniciar_campanha.py host --save "C:\Testes\host.json"
python .\iniciar_campanha.py guest 26.123.45.67 --save "C:\Testes\guest.json"
```

O launcher faz backup da entrada e usa perfis separados em `userdata/host` e `userdata/guest`. O primeiro Pokémon saudável do time de cada jogador entra. O estado anterior da equipe é restaurado após a luta. Sem LAN, `python .\iniciar_campanha.py solo` abre a entrada normal do jogo em perfil isolado.

## Teclado e gamepad

O combate usa o mapeamento **original da campanha**, inclusive configurações importadas com `--bindings`. Teclado padrão: setas para movimento, Q/W/E/R para golpes, Shift para esquiva, Espaço para salto. Gamepad padrão: analógico esquerdo ou direcional para mover, A/B/X/Y para os quatro golpes e LB para esquiva. Conecte o controle **ao PC do convidado**, inicie os dois comandos acima, entre em Ryan e confirme que o Charmander dele se move e ataca sem mover o Bulbasaur do anfitrião. O jogo registra conexão do controle em `userdata/guest/.../campaign_audit.jsonl` como `gamepad_connection`; o teste automatizado usou eventos sintéticos, portanto este passo físico depende de vocês.

Para reproduzir um problema de rede na arena antiga:

```powershell
python .\iniciar_campanha.py host --arena
python .\iniciar_campanha.py guest 26.123.45.67 --arena
```

## Desfazer

Feche o jogo e execute dentro de `PBA-Coop-Duplas`:

```powershell
python .\restaurar.py
```

Isso restaura nessa pasta o PCK base conhecido com Thunder Stone a partir do backup verificado. A instalação original e os saves originais não foram substituídos. Você também pode continuar usando `PBA-Coop-Campaign` v2 em sua pasta separada.

## Alcance atual

Quando um treinador tem quantidade ímpar de Pokémon, a sessão LAN acrescenta um parceiro temático ao último: para ginásios foram definidos Sandshrew (Brock), Gloom (Erika), Magnemite (Lt. Surge), Ponyta (Blaine) e Sandslash (Giovanni). Para classes comuns há escolhas por tema; classes sem regra repetem a espécie do último Pokémon. Isso só se aplica ao encontro LAN e não reescreve `trainers.json`. **A integração acessível e validada continua restrita aos treinadores da Route 2.** Ginásios e encontros em mapas diferentes ainda exigem integração de transição de cenas e testes próprios. O protocolo v3 exige que os dois PCs instalem esta mesma versão; a v2 não se conecta à v3.
