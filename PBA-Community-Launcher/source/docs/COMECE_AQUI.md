# PBA Community Alpha01.1

## Jogador

1. Extraia todo **PBA-Community-Launcher-01.1.zip** e abra `PBA-Community-Launcher.exe`.
2. Se já usava Alpha01, as configurações do mesmo usuário Windows são reaproveitadas. Não copie configurações cifradas de outro PC.
3. No primeiro uso, escolha seu jogo **original0.6.2a**, obtido no [canal oficial](https://thedaigan.itch.io/pba). A instalação será feita em outra pasta, com backup. O jogo base não acompanha o mod.
4. Servidor personalizado: receba o arquivo `.pba-access` diretamente do administrador, importe em **Configurações avançadas → Importar acesso confiável** e confirme a origem. Não importe arquivo de desconhecido. O arquivo configura certificado/porta internamente; não é necessário copiar fingerprint. Se o mantenedor incluir acesso oficial assinado no pacote, essa etapa é automática.
5. Informe nome, servidor e código de seis dígitos. Clique **Jogar online**. A credencial individual é cifrada pelo Windows e reutilizada nas próximas conexões; não digite código novamente, exceto após revogação.
6. Na tela **do jogo**, escolha visualmente seu save e **Jogar online**. Não há campo numérico de slot no launcher. Um Pokémon apto continua sendo necessário. Para continuar o progresso antigo, escolha a instalação anterior em Configurações avançadas/importação ou importe seu save solo pelo menu nativo; nunca escolha o save do amigo.

**Jogar sozinho** mantém saves/ONLINE nativos. **Co-op LAN** mantém o modo anterior. **Somente tradução**, idioma, reparo e versão anterior ficam nas configurações avançadas. O programa usa .NET Framework4.8 do Windows10/11; jogadores não precisam de Python, Git ou Godot.

Depois da primeira configuração, basta clicar Jogar online e confirmar o save na tela nativa. O primeiro jogador recebe host; o segundo, guest. Não é um mundo global/MMO autoritativo.

## Operador do notebook

1. Extraia **PBA-MiniMMO-Server-01.1.zip**. Se já havia servidor01, copie apenas seus arquivos de configuração próprios para a pasta nova ou preserve a antiga como backup. O certificado existente precisa estar no armazenamento do mesmo usuário Windows; não é transportado dentro do ZIP.
2. Abra `PBA-Server-Admin.exe` e clique **Instalar/configurar**. Certificado válido é preservado.
3. Informe o endereço público/DNS, clique **Gerar código**, **Iniciar** e **Exportar acesso**. Entregue o arquivo aos jogadores por canal confiável e o código separadamente. Não entregue `server.json` ou sua pasta inteira.
4. O painel mostra os jogadores conectados e permite parar/reiniciar, revogar acessos e abrir logs/configuração. Operação cotidiana não exige console.

Porta externa padrão **TCP44330**. O painel não configura firewall/roteador. IP26.x/Radmin ou192.168.x não se torna público por estar no campo Servidor. Consulte MANUAL_SERVIDOR.md para CGNAT e teste externo.

## Atualizações

Repositório oficial já preenchido: **Henriiquerick/pokemon-PBA-Coop**. O launcher consulta pre-releases alpha ao abrir, verifica assinatura/hash e instala versões novas preservando saves. Não escolhe versão pelo nome do ZIP ou tag.

A release `release-pt-br-1.0` atual contém somente o ZIP antigo, sem manifesto/assinatura de atualização. Até o mantenedor publicar os quatro assets de GUIA_PUBLICACAO.md, a consulta mostrará **release incompleta**. O bundle local assinado continua instalável; as validações não foram desativadas.

O bootstrap atualiza o launcher depois de fechá-lo, com backup, saúde e rollback. Quem ainda usa o antigo launcher0.1.0 precisa instalar esta nova distribuição uma vez; aquela versão não tinha autoatualização própria. As próximas versões podem chegar pelo mecanismo novo.

Se a atualização for interrompida, reabra o launcher: a recuperação roda fora da pasta do executável e restaura a versão anterior. Um pacote que falhou não é repetido automaticamente em cada abertura; use Verificar atualização para autorizar uma nova tentativa.

Alpha experimental: fluxo novo precisa de homologação em dois PCs/redes externas. Não desative antivírus, firewall ou validação TLS.
