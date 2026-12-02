# Co-op LAN v7: primeiro teste no ginásio de Brock

Esta versão acrescenta uma luta em dupla contra Brock na campanha real. Use a **mesma v7 nos dois PCs**. O teste começa diretamente dentro do ginásio de Pewter, em perfis de save isolados. A Route 2 e a arena de diagnóstico continuam disponíveis. A batalha de Brock é repetível e ainda não concede insígnia, experiência, dinheiro ou progresso.

## Instalação em cada PC

Extraia `PBA-Coop-Duplas-V7-patch.zip` dentro da pasta **original** do jogo 0.6.2a. Essa pasta deve conter `PokemonBattleAdvanced.exe` e `PokemonBattleAdvanced.mod.pck` (ou o PCK original). Ela também pode ser indicada com `--origem`. No PowerShell, a partir dessa pasta:

```powershell
python .\campaign_patch\instalar_campanha.py
```

O instalador verifica o EXE, o PCK e o payload e cria `PBA-Coop-Duplas-V7` em uma pasta nova. Ele recusa instalação por cima da v7 e não modifica o PCK original nem os saves pessoais. Se o Python não estiver no PATH, experimente `py -3` no lugar de `python`.

## Iniciar a luta de Brock

Em **cada PC**, abra PowerShell dentro da nova pasta `PBA-Coop-Duplas-V7`. Inicie o anfitrião primeiro:

```powershell
python .\iniciar_campanha.py host --inicio brock
```

No PC convidado, use o IPv4 do **anfitrião no Radmin VPN**:

```powershell
python .\iniciar_campanha.py guest 26.123.45.67 --inicio brock
```

Substitua `26.123.45.67` pelo IP correto. A porta é **UDP 24620**; se mudar, acrescente `--porta 24621` nos dois comandos e permita essa porta no Firewall do Windows. Espere o texto `LAN conectada` nos dois jogos. Os dois aparecem dentro do ginásio; **o anfitrião conversa com Brock** para iniciar a batalha. Brock tem sua equipe original Geodude, Vulpix e Onix, mais Sandshrew como quarto Pokémon apenas nesta sessão LAN. Dois oponentes ficam ativos e são substituídos conforme caem. Cada jogador controla seu próprio Pokémon. Ao terminar, ambos retornam ao ginásio e podem conversar com Brock novamente.

Os novos perfis de teste começam com Squirtle nível 30 para o anfitrião e Bulbasaur nível 30 para o convidado. Se quiser testar um save pessoal, passe `--save "C:\caminho\save.json"` **em cada PC**; o programa importa uma cópia, e o primeiro Pokémon apto desse time entra na luta. Um time real pode estar abaixo do nível de Brock. Os saves originais nunca são substituídos.

## Conferir os controles e a Route 2

Movimente os dois Pokémon, ataque com cada um, confira o HP igual nos dois PCs e espere todos os quatro adversários participarem. Teste também com um gamepad conectado no PC convidado: analógico ou direcional move o Pokémon dele; A/B/X/Y seguem os comandos originais mostrados pelo jogo. O controle do convidado não deve mover o Pokémon do anfitrião. `F8` interrompe a sessão de teste. Os logs ficam em `logs\host.log` e `logs\guest.log`.

Para repetir a Route 2, omita `--inicio brock` nos dois comandos; Ryan e Drew permanecem. Para a arena de rede anterior, use `--arena` nos dois comandos. Para jogar sozinho na instalação separada:

```powershell
python .\iniciar_campanha.py solo
```

## Reverter

Feche o jogo e, dentro de `PBA-Coop-Duplas-V7`, execute:

```powershell
python .\restaurar.py
```

Isso troca apenas o PCK da pasta v7 pelo backup validado `PokemonBattleAdvanced.before-coop.pck`. A instalação original e a v6 continuam disponíveis. Para reinstalar a v7, use o instalador com `--destino` apontando para **uma pasta nova**.
