# Framework de sistemas corporativos (Afterlife): escopo

Projeto SENSÍVEL: nada sai deste computador. Estado em 30/11/2026: só conversa e doc lida;
nada codado nem testado.

## Ideia
Framework para cada corporação ter seu sistema, usado no jogo (computador no mundo) e por fora.
A NetWatch é a primeira.

## Decidido ou pedido pelo Ygor
- Afterlife. Acesso no jogo **e** por fora.
- Algumas funções só funcionam dentro do RP.
- Computador logado no jogo pode ser usado por qualquer pessoa, mesmo de fora da corporação.
- Querem que outras corporações tenham o mesmo nível de imersão.

- 30/11: intruso **lê e copia** (não altera); backend **Node + TS + Postgres**; quem está perto
  **vê a tela do operador**; hospedagem **local primeiro**. Desenho completo em [`DESENHO.md`](DESENHO.md).
- 30/11: há multipersonagem; contratar/demitir e facção são do resource interno do servidor, e o
  framework recebe por API; a cópia do intruso vira **item shard** via API. Sem VPS nem domínio
  ainda. Contrato em `DESENHO.md` §14.
- 30/11 (resposta da equipe): a NetWatch já existe (`afterlife_netwatch` 0.4.13, no ar desde 27/11) e
  os sites também (`afterlife_citinet`, fora de produção). Não há core único. O Ygor quer o framework
  **separado para poder vender**. Proposta: núcleo vendável + ponte por servidor, sem duplicar o que
  o servidor já tem (`DESENHO.md` §16).
- 30/11: login também fora de serviço. Membros e cargos são **do próprio sistema**: a conta de
  administrador da corp escolhe cargo e acesso de cada pessoa; do servidor só vem a identidade do
  personagem (`DESENHO.md` §16.6). Fichas e casos também ficam no sistema (o jogador copia o que houver).
- 30/11: o chip não abre fora do terminal. Quem copiou leva o chip a um terminal de outra organização
  e importa para o sistema dela; o dado só existe nos terminais dessa corp (`DESENHO.md` §16.7). O
  Ygor está vendo com a equipe se há item com metadado. **Atualização:** terá metadado; a equipe
  implementa depois no inventário. O chip leva `{ copyId, sig }` e pode ser trocado e vendido.

## Onde paramos (30/11/2026)
- Desenho em `DESENHO.md` (§0 idioma, §14 contrato, §16 encaixe Afterlife, chip §16.7/16.8).
- `teste-tela/corp_screen_test` copiado para a VPS em `/opt/open77/server/resources/standalone/`
  (build op77.248). Com o aval do Ygor, um subagente estava pondo `standalone/corp_screen_test` em
  `resources.load` (backup `server.jsonc.bak-antes-corp_screen_test`) e reiniciando o servidor.
  Confirmar no `journalctl -u open77` se subiu.
- **Parado em 30/11 (pedido do Ygor):** critérios 1 a 4 do teste passaram (ver `teste-tela/README.md`).
  Manifesto com `input.actions` já na VPS (falta `/reload corp_screen_test` para o K). Pendentes para
  depois: critérios 5 a 7 e começar o código do framework. O `corp_screen_test` segue carregado na VPS
  (`resources.load` + backup `server.jsonc.bak-antes-corp_screen_test`); tirar quando não servir mais.
- Atualização 30/11: resource ativo na VPS; página aparece e a ponte funciona (critérios 1 e 2 ok,
  `ready received from page (bridge ok)`). K não fazia nada: script com log do `RegisterKeyMapping`
  + comando `/screenuse` já enviado; falta `/reload corp_screen_test` no jogo e testar critérios 3 a 7.
  A tela preta inicial foi o servidor local desligado (`ERR_CONNECTION_REFUSED`).
- Próximo: Ygor roda `teste-tela/serve.ps1` no PC, entra no servidor de testes, `/screentest`, K, e
  preenche os 7 critérios do `teste-tela/README.md`.

## Proposto pelo Claude (ainda sem aprovação)
- Um site + backend com banco na VPS; o jogo abre o mesmo site por URL (`WebUI.create`
  com `worldScreen = true` + `Open77.screens`). Servidor Lua fala com o backend por
  `Open77.http` (`http.allowedHosts` no `server.jsonc`) e consulta de tempos em tempos.
- Login no jogo por token de uso único (`license`); por fora, Discord vinculado por código.
- Ação "só no jogo": página -> Lua cliente -> Lua servidor -> backend (chave do servidor).
- Sessão pertence ao terminal; sai por logout, bloqueio, inatividade ou encerramento remoto.
  Ações críticas exigem o próprio dono da conta. Log IC mostra terminal + conta; staff vê quem foi.
  Intruso: começar com leitura e cópia (em aberto: poder alterar).
- Framework: **núcleo** (corporações, patentes, permissões, terminais, sessões, auditoria,
  fichas/casos, relatórios, diretivas, intrusão) + **configuração por corp** (tema, aviso,
  módulos ligados, patentes) + **módulos próprios** (NetWatch: alertas, Blackwall).
  Dados isolados por corp no backend. Cruzar dados só por invasão ou compartilhamento explícito.
- v1: login/patentes, fichas, feed de alertas, casos com relatório, diretivas. Só NetWatch,
  já com a separação núcleo/corp; 2ª corp valida o framework.
- Resource separado, consumindo exports do `cyberspace` (`GetActiveAlerts`,
  `RegisterAlertAdapter`, `GetFactions`, `GetPlayerFaction`, `RegisterInfrastructureNode`;
  ver `after_cyberspace/cyberspace/API.md`). Mudança no cyberspace: combinar com o outro dev.

## A verificar
- URL remota em tela de mundo (a doc aceita URL no `entry` e mostra tela de mundo, mas não os
  dois juntos). Primeiro teste: `DESENHO.md` §13.
- HTTP de entrada existe (`http.serve`, `httpHandlers` no schema); desenho usa long-poll de saída.
- Banco: SQL bridge é do servidor todo, sem isolamento; desenho usa Postgres do backend.
- `Open77.screens` pede cliente 237+; build da VPS não conferida.
- Aval da equipe para VPS e domínio.

## Docs
open2077.net/docs: world-screens, resource-runtime, http-client, webui-input.
Referência: github.com/Open2077/open77_vantaos (terminal compartilhado, um operador por vez).
