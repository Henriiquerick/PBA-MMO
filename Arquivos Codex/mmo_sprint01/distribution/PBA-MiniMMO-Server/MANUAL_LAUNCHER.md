# PBA Community Launcher — Alpha 01

Mod não oficial para PBA0.6.2a, créditos ao The Daigan. Interface própria, sem sprites/músicas do jogo. A campanha continua para dois jogadores; esta entrega não é um MMO autoritativo.

## Começar

1. Extraia **todo** PBA-Community-Launcher.zip em uma pasta sua. Não mova somente o EXE.
2. Abra `PBA-Community-Launcher.exe`. Windows10/11 com .NET Framework4.8; nenhum Python, Git, Godot ou SDK é necessário. Executáveis ainda não têm assinatura Authenticode; não desative proteções do Windows.
3. Em **Jogo original0.6.2a**, selecione a exportação original que contém EXE, PCK e três DLLs. O launcher valida hashes e recusa versão incompatível. Ele nunca baixa o jogo. Se não tiver essa build, consulte [o canal oficial](https://thedaigan.itch.io/pba); uma versão mais recente do jogo não é automaticamente compatível.
4. Para continuar seu co-op, informe explicitamente **Migrar perfis de**: pasta da instalação anterior que contém `userdata`. Cada amigo escolhe os próprios saves. Se deixar vazio na primeira instalação, nenhum perfil anterior será importado; o menu permite criar/importar o seu.
5. Clique **Instalar / atualizar mod** ou **Somente tradução**. O pacote local assinado acompanha o launcher. Depois use **Jogar sozinho** ou **Co-op LAN**. Solo e tradução usam o salvamento/ONLINE nativos; LAN reutiliza o seletor de perfis do jogo.

Para instalação já existente, você também pode selecionar **Instalação ativa** sem migrar nada. Nenhum perfil é escolhido pela maior revisão. Não use uma pasta modificada como original.

As instalações gerenciadas ficam em `%LOCALAPPDATA%\PBACommunityLauncher\versions`. Configuração, cache e ponteiro ativo ficam na pasta superior. Perfis co-op ficam em `userdata` de cada instalação, não no servidor. Solo segue no APPDATA nativo do jogo.

## Idioma, versões e atualização

Selecione `pt_BR` ou `en` e **Salvar configurações**. Reabra o launcher para trocar seus rótulos; o jogo aplica a preferência ao abrir. Nomes dos golpes/espécies continuam em inglês. Tradução é progressiva.

O campo GitHub aceita somente `proprietário/repositório` real. Nenhum remoto estava configurado neste workspace; o campo vem vazio. Assim, o pacote local funciona, mas a consulta pública depende do mantenedor configurar/publicar releases assinadas. Não invente um endereço. Consulte GUIA_PUBLICACAO.md.

Com repositório público configurado, a consulta acontece ao abrir e pelo botão **Verificar atualizações**. `alpha` inclui pre-releases; `stable` exclui pre-releases e exige manifesto stable. Versões usam SemVer, com comparação numérica. A busca limita-se às últimas200 releases; mantenha versões atuais nesse intervalo. Falha de rede/API não remove a instalação ou o cache. Não há tokens GitHub no cliente. Repositório privado precisa de distribuição autenticada própria; não inserir PAT no launcher.

Downloads têm progresso, cancelamento e nova tentativa; pacotes completos válidos ficam no cache pelo SHA256. A nova tentativa de download parcial recomeça do início. A instalação inicia após validar assinatura/bytes e não é cancelada no meio: aguarde o estado seguro. `Cancelar download` não mata o instalador.

Atualizações criam diretório novo, verificam o PCK final e trocam atomicamente `active.json`. O perfil da versão co-op ativa é copiado pelo instalador existente. A instalação anterior permanece intacta. Se uma etapa falhar ou for interrompida antes da ativação, o ponteiro anterior continua ativo. Diretórios de staging/falhas ficam para diagnóstico, sem limpeza automática de saves.

**Reparar** gera outra instalação a partir do original e pacote assinado, preservando a anterior. **Versão anterior** alterna o ponteiro para a instalação anterior validada. Não funde progresso novo com antigo: os perfis das duas pastas são preservados; confirme qual contém seu progresso antes de voltar a jogar. Não apague versões manualmente sem guardar seus perfis.

## Online sem VPN

O operador precisa primeiro instalar o pacote de servidor e lhe entregar, por canal privado:

- DNS/IP público e porta **TCP TLS** do relay;
- fingerprintSHA256 do certificado do servidor, confirmado com o operador;
- ID e chave de convite **individuais**, sala e papel `host` ou `guest`.

Em **Servidor online**, preencha esses campos, perfil local e slot1–3. Clique **Salvar configurações**: a chave fica cifrada por DPAPI do seu usuário Windows, nunca em argumento do processo. Não copie `settings.json` para outro PC; insira o convite naquele usuário. O fingerprint é público; a chave do convite é secreta.

**Estado do servidor** consulta TLS com pinning e retorna protocolo/mínimo cliente. **Jogar online** abre uma ponte UDP local→TLS, autentica o convite e chama `Jogar.ps1` existente em host/guest. Cada pessoa usa um PC; a configuração gráfica padrão usa UDP local24620. Essa porta não precisa ser exposta à internet. Ambos precisam ter save apto e um Pokémon; a campanha mantém suas próprias verificações.

Um host e um guest compartilham a sala. O host deve manter o jogo aberto: ele continua calculando IA, dano, XP e resultado. O servidor é **relay**, não simula batalha nem armazena saves. Todo tráfego externo desta ponte é TLS/TCP. A fila TCP pode elevar latência em redes com perda; o teste externo e a comparação com LAN continuam pendentes. Para LAN direta, use o botão alternativo e o IP local do anfitrião.

## Limites desta alpha

Autoatualização do **launcher** ainda não implementada; mod é atualizável sem trocar o launcher. As pendências2.4 de triangulação/encerramento nativo continuam abertas; espectador segue desativado. Não foram homologados Windows10 físico, controle físico, servidor oficial ou duas redes externas nesta sprint. Consulte RELATORIO_MMO01.md.
