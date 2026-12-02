# Co-op LAN v8: mapas separados e reunião na luta

Esta entrega testa o anfitrião **dentro do ginásio de Brock** e o convidado **na Route 2**. Ao conversar com Brock, o anfitrião chama o convidado para a arena real. Após o resultado, o convidado volta ao ponto da Route 2 onde estava. A sessão LAN permanece ativa durante a troca de cena. O progresso, as recompensas e os saves da luta continuam isolados.

## Instalar nos dois PCs

Extraia `PBA-Coop-Duplas-V8-patch.zip` na pasta **original** do jogo 0.6.2a, que contém `PokemonBattleAdvanced.exe` e `PokemonBattleAdvanced.mod.pck` ou o PCK original. No PowerShell, nessa pasta:

```powershell
python .\campaign_patch\instalar_campanha.py
```

O instalador verifica os hashes e cria `PBA-Coop-Duplas-V8` sem tocar no jogo original, na v7 ou nos saves pessoais. Ele recusa aplicação repetida. Se necessário, use `py -3` em vez de `python`.

## Iniciar o teste de mapas separados

Abra PowerShell dentro de `PBA-Coop-Duplas-V8` em cada PC. Inicie o anfitrião primeiro:

```powershell
python .\iniciar_campanha.py host --inicio split
```

No convidado, substitua o IP abaixo pelo IPv4 Radmin **do anfitrião**:

```powershell
python .\iniciar_campanha.py guest 26.123.45.67 --inicio split
```

A porta padrão é UDP 24620. Para alterá-la, acrescente `--porta NUMERO` em ambos os comandos e libere UDP no Firewall do Windows. Espere `LAN conectada` nos dois PCs. O anfitrião fala com Brock; o convidado verá o aviso de entrada, será levado ao ginásio e controlará seu próprio Pokémon. Depois da vitória ou derrota, ele deve reaparecer na Route 2, no ponto anterior, com os controles liberados. Verifique que a conexão continua ativa depois do retorno e que os dois podem caminhar em mapas diferentes. Os logs ficam em `logs\host.log` e `logs\guest.log`.

Por enquanto, o convite de batalha funciona quando o convidado está na **Route 2 ou no ginásio de Pewter**. Em outras zonas, o encontro LAN fica suspenso para evitar retorno a um mapa que ainda não foi integrado.

O perfil de teste cria Squirtle nível 30 para o anfitrião e Bulbasaur nível 30 para o convidado. Para usar cópias de saves pessoais, acrescente `--save "C:\caminho\save.json"` em cada PC; o primeiro Pokémon apto do respectivo time entra. Salves reais podem estar abaixo do nível de Brock. Nenhuma recompensa ou insígnia é gravada.

## Testes anteriores e restauração

Sem `--inicio split`, o padrão ainda começa na Route 2. `--inicio brock` começa com ambos no ginásio. A arena de diagnóstico anterior continua disponível com `--arena` em ambos os comandos. `F8` interrompe a luta de teste.

Para restaurar o PCK anterior na pasta v8, feche o jogo e execute nela:

```powershell
python .\restaurar.py
```

O PCK original e os saves pessoais permanecem intactos. As regras da Thunder Stone, de Haunter e da evolução por troca permanecem preservadas.
