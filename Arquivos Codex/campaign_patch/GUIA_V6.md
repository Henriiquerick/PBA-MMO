# Co-op LAN v6 — Pokémon visível, clima e piquenique

Instale nos **dois PCs** a partir da pasta do jogo original 0.6.2a:

```powershell
python .\campaign_patch\instalar_campanha.py
```

O instalador cria `PBA-Coop-Duplas-V6` em pasta separada. Dentro dela:

```powershell
# Anfitrião
python .\iniciar_campanha.py host

# Convidado: substitua pelo IPv4 Radmin do anfitrião
python .\iniciar_campanha.py guest 26.123.45.67
```

A porta padrão é UDP 24620. A v6 exige a mesma versão nos dois PCs. Ela preserva a Thunder Stone de Viridian, nenhum spawn extra de Haunter e a evolução dele por troca. O jogo original, os saves e a instalação v5 continuam intactos.

## Testar

1. Na Route 2, solte o Pokémon do anfitrião e confirme que o convidado o vê. Repita no sentido inverso. A v6 mostra um Pokémon solto por jogador, como réplica visual; interação com o Pokémon do outro ainda não foi implementada.
2. Abra um piquenique e confirme que o outro PC vê toalha e cesta. Repita no sentido inverso. O menu e a alimentação continuam locais a quem abriu.
3. Quando houver chuva no anfitrião, confirme a mesma chuva no convidado. O anfitrião define o clima da sessão e envia atualizações a cada cinco segundos.
4. Inicie uma luta com Ryan ou Drew com o Pokémon do anfitrião **já solto**. Confirme que ele aparece e obedece comandos desde o início. Teste também com o Pokémon do convidado solto.
5. Confira a movimentação do convidado após o primeiro nocaute, vitória, derrota e volta ao mapa.

Teclado original: setas e Q/W/E/R; gamepad: analógico/direcional e A/B/X/Y. `F8` cancela a luta. Saves pessoais podem ser importados como cópias por `--save "C:\Testes\save.json"` em cada PC. A sessão não grava recompensas ou progresso da batalha.

Para reverter, feche o jogo e execute dentro da instalação v6:

```powershell
python .\restaurar.py
```

Se houver outro sumiço, envie os novos `logs/host.log` e `logs/guest.log`, indicando se o Pokémon estava solto antes da luta. Ginásios, interação com o piquenique do outro e vários Pokémon soltos simultâneos permanecem fora desta versão.
