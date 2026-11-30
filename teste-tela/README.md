# teste-tela (DESENHO.md §13)

Prova: pagina web remota (`http://127.0.0.1:5199`, aberta pelo proprio cliente do jogo do Ygor) numa tela de mundo, com ponte Lua e digitacao.

## Arquivos
- `corp_screen_test/open77.lua` manifesto (permissoes `world.props`, `camera.script`, `network.events`, as do open77_tv).
- `corp_screen_test/client/main.lua` monitor a frente do jogador, `screens.create/attach`, `WebUI.create{worldScreen}` com a URL, ponte (`ping` -> `pong`, invoke `whoami`), tecla K, logs `[corp_screen_test]`.
  URL: constante `TEST_URL`, sobrescrita pelo convar `corp_screen_test_url`. Modelo: TV 16:9 por padrao; convar `corp_screen_test_model=monitor` usa monitor (4:3, nao testado).
- `corp_screen_test/server/main.lua` comando `/screentest [fps]` (padrao 15, 5 a 60).
- `web/terminal.html` pagina unica sem dependencias: status da ponte, campo + Enviar, ultimo pong, contador, relogio, hora de carga, botao whoami.
- `serve.ps1` servidor estatico em 127.0.0.1:5199 (python se existir, senao HttpListener).

## Rodar
1. `powershell -File serve.ps1` (deixar aberto).
2. Conferir no navegador: `http://127.0.0.1:5199/terminal.html` (mostra "no bridge (regular browser)"; relogio deve andar).
3. No jogo: `/screentest` ou `/screentest 30`; K entra na tela (cursor), K ou Escape sai.
4. Ler o log do cliente por `[corp_screen_test]`.

Subir o resource no servidor de testes (VPS) e acao externa: so quando o Ygor pedir.

## Criterios (DESENHO §13)
| # | Criterio | sim/nao | linha de log |
|---|---|---|---|
| 1 | Pagina remota aparece na tela do monitor | sim (30/11) | `ready received from page (bridge ok)`; GPU `ring 1 accepted` |
| 2 | `Open77.ready()` + `invoke` respondem (pagina recebe `window.Open77`) | sim | `invoke whoami count=1` |
| 3 | `interact` da cursor; clique funciona | sim (por `/screenuse`) | `interact ok`. K recusado: `permission_denied:input.actions` (corrigido no manifesto) |
| 4 | Campo de texto recebe digitacao (Stable 147+) | sim | `ping #1 text="asdadasdasdasda"` |
| 5 | Queda do servidor HTTP: (a) com a pagina ja aberta, parar o `serve.ps1`: o relogio segue? (b) `/screentest` com ele parado: o que a tela mostra? (c) religar e `/screentest`: volta? | | |
| 6 | 2o cliente: cada um ve a propria copia | | |
| 7 | Custo: fps do jogo com a tela a 10, 15, 30 fps | | |

Achados de 30/11/2026:
- Servidor local desligado = **tela preta**, sem aviso na tela. O log do jogo
  (`red4ext/logs/open77-*.log`) mostra `Open77 WebUI surface failed: ERR_CONNECTION_REFUSED`. Para o
  framework: o terminal precisa de uma tela de "fora do ar" própria (página local de reserva), porque
  a falha da URL remota não aparece para o jogador.
- Ao criar a tela, o log de custo marcou `worst-tick server/corp_screen_test=290578` (~290 ms num
  quadro). Observar no critério 7 se repete a cada `/screentest`.

Notas: `invoke` tem exemplo no `open77_admin` (handler `(payload, requestId)` + `page:reply`). Evento `ready` da pagina e nome nosso (nao do sistema).
