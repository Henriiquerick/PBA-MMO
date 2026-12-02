# Co-op LAN v9: saves pessoais e encontros selvagens individuais

A v9 abre uma **cópia do save de cada PC** na posição salva. A conexão só inicia se esse save tiver ao menos um Pokémon apto. Encontros selvagens comuns são batalhas solo no próprio PC; o parceiro permanece no mapa. Treinadores LAN da Route 2 e do ginásio de Pewter continuam em dupla. Saves e recompensas seguem isolados nesta etapa: alterações feitas durante a sessão não são gravadas no save pessoal.

## Instalar nos dois PCs

Extraia `PBA-Coop-Duplas-V9-patch.zip` na pasta **original** do Pokémon Battle Advanced 0.6.2a, com `PokemonBattleAdvanced.exe` e o PCK original/modificado anterior com Thunder Stone. No PowerShell, nessa pasta:

```powershell
python .\campaign_patch\instalar_campanha.py
```

O instalador verifica a build e cria `PBA-Coop-Duplas-V9` separadamente. Recusa instalar duas vezes no mesmo destino. A v8, o PCK original e os saves pessoais não são substituídos.

## Abrir com o próprio save

Em **cada PC**, abra PowerShell dentro da nova pasta `PBA-Coop-Duplas-V9`. O programa procura automaticamente o `save.json` pessoal padrão do Windows, copia-o para um perfil isolado e abre o personagem no local salvo. Inicie o anfitrião primeiro:

```powershell
python .\iniciar_campanha.py host
```

No convidado, substitua o IP abaixo pelo IPv4 Radmin do anfitrião:

```powershell
python .\iniciar_campanha.py guest 26.123.45.67
```

A porta padrão é UDP 24620; `--porta 24621` deve ser usado nos dois comandos se for alterada. Se o save estiver em outro slot ou caminho, especifique-o em **cada PC**, por exemplo `--save "C:\Meus Saves\save2.json"`. O programa copia esse arquivo, guarda backup da cópia importada e não grava no original. Se aparecer a mensagem de falta de Pokémon apto, cure ou obtenha um Pokémon no jogo solo antes de iniciar o co-op.

## O que testar

1. Confirme que cada jogador aparece na posição do seu save, com o seu próprio time, e que a conexão continua ao atravessar as portas da Viridian Forest e chegar a Pewter.
2. Entre na grama com apenas um jogador. A luta selvagem deve ser 1 contra 1, sem puxar o parceiro. Termine a luta e confirme que a conexão e os controles continuam ativos nos dois PCs. Repita no sentido inverso.
3. Na Route 2 ou no ginásio de Pewter, inicie uma luta de treinador pelo anfitrião. Confirme que ambos entram, atacam e retornam aos seus locais. O convite LAN de treinador ainda está limitado a essas duas zonas; outros treinadores continuam suspensos nesta versão.
4. Se o jogo fechar, envie `logs\host.log` e `logs\guest.log` da pasta v9. O rodapé `[launcher] exit_code=...` registra se o processo terminou normalmente ou falhou. Informe também o local do mapa e a última ação. Erros de cache de shader ou da extensão Discord, por si sós, não identificam a causa do fechamento visto no teste anterior.

Para repetir o teste antigo sem usar a localização do save, `--inicio route2`, `--inicio brock` e `--inicio split` continuam disponíveis, mas **a v9 ainda exige um save pessoal** nesses comandos. A arena de diagnóstico anterior continua com `--arena`. O gamepad usa os mapeamentos originais; teste em cada PC.

## Reverter

Feche o jogo e execute dentro de `PBA-Coop-Duplas-V9`:

```powershell
python .\restaurar.py
```

Isso restaura apenas o PCK da pasta v9 a partir do backup verificado. A Thunder Stone em Viridian, a ausência de spawn extra de Haunter e a evolução de Haunter por troca permanecem preservadas.
