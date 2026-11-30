# Framework de sistemas corporativos (Afterlife): desenho

Projeto SENSÍVEL: nada sai deste computador. Desenho de 30/11/2026, sem código. Escopo e origem
das ideias: [`ESCOPO.md`](ESCOPO.md). Integração com o cyberspace: `after_cyberspace/cyberspace/API.md`
(só leitura; o repo é da equipe).

Legenda: **[doc]** conferido na doc do OPEN//77 ou num resource do pacote em 30/11; **[a testar]**
a doc não garante; **[decidido]** o Ygor escolheu em 30/11; **[proposta]** ainda sem aprovação.

## 0. Idioma do código (regra do Ygor, 30/11/2026)

**Todo código do framework é em inglês:** nomes de resource, exports, eventos, funções, variáveis,
tabelas e colunas do banco, chaves de configuração e de permissão, campos de metadado, comentários
e logs. Documentos de desenho (como este) seguem em português.

**Vários idiomas (regra do Ygor, 30/11/2026):** texto que o jogador vê nunca vai escrito no código.
- Um arquivo por idioma em `locales/<código>.json` (`en`, `pt-BR`, `es`...), com chaves em inglês
  (`terminal.login.title`). O mesmo arquivo serve o Lua, o site e a página do terminal.
- `en` é o idioma de base e o de reserva: chave que falta num idioma cai no `en`; chave que falta no
  `en` aparece como a própria chave (e loga um aviso, para achar no teste).
- Idioma usado: escolha do jogador (salva na conta, por `titular`) > padrão do servidor
  (`config.defaultLocale`) > `en`. No site, também o idioma do navegador na primeira visita.
- **Terminal espelhado:** cada cliente desenha a própria cópia (§2), então cada espectador vê a
  interface **no idioma dele**. O espelho manda estado, nunca texto pronto.
- Datas, horas e números formatados pelo idioma (`Intl` na página).
- Configuração por corp com texto (nome, aviso de login, nomes de cargo) aceita um valor por
  idioma (`{ en = "...", ["pt-BR"] = "..." }`), com reserva no `defaultLocale`.
- **Conteúdo** que os jogadores escrevem (fichas, relatórios, chips) não é traduzido: fica como foi
  escrito.
- Adicionar um idioma = soltar um `.json` novo em `locales/`, sem mexer em código (bom para venda).
Exceção: nomes que são da equipe (`afterlife_personagens`, `ativo`, `titular`, `declaracoes`...)
aparecem só dentro da ponte `corp_framework_host_afterlife`, como estão.

## 1. Decisões do Ygor (30/11/2026)

| Tema | Escolha |
|---|---|
| Intruso (usa terminal logado sem ser da corp) | **Lê e copia.** Não altera nada. |
| Stack do backend | **Node + TypeScript + Postgres** (site e API no mesmo projeto). |
| Quem está perto do terminal | **Vê a tela do operador** (espelhada). Um operador por vez. |
| Hospedagem na v1 | **Local primeiro.** Ainda **não há VPS nem domínio** para o backend. |
| Personagem | Há **multipersonagem**; o personagem ativo vem do servidor por API (§14). |
| Cópia do intruso | Vira um **item shard** com a informação, entregue por API ao inventário do servidor (§14.3). |
| Contratar e demitir | ~~do servidor, espelhado~~ **Revisto em 30/11:** o framework tem os **próprios membros e cargos**. A conta de administrador da corp no sistema escolhe o cargo e o acesso de cada pessoa. Do servidor só vem a identidade do personagem (§16.6). |
| Facção | O **servidor seta**; o framework lê por API (§14.1). |

## 2. O que a API do OPEN//77 permite (conferido)

- **Página remota:** `WebUI.create({ entry = "https://..." })` aceita URL HTTP/HTTPS, sem permissão
  nem lista de hosts. As regras do navegador valem (CSP e `frame-ancestors` do site). **[doc]**
- **Ponte Lua ↔ página:** só a página principal, na origem do `entry`, recebe `window.Open77`
  (`on`, `emit`, `invoke`, `ready`). Um iframe externo não recebe. Lua: `page:on/send/reply`. **[doc]**
- **Tela de mundo:** `WebUI.create{ worldScreen = true }` + `Open77.screens.create/attach/setSource/interact`,
  com a permissão `world.props`. O exemplo é o `open77_tv` do pacote; a doc pede para conferir se
  `Open77.screens` existe porque clientes antigos não têm. **[doc]**
- **Cada jogador desenha a própria cópia da tela.** Para todos verem o mesmo, cada cliente cria a
  página. **[doc]** Consequência: um terminal não é um navegador compartilhado, e sim N cópias
  da mesma página, uma em cada cliente perto dele.
- **Contexto sem login persistente:** "request contexts are isolated per surface and are not
  persistent login profiles". **[doc]** Cookie de login não serve no jogo; a identidade vem do Lua.
- **Texto digitado** em WebUI: "Stable 147 or later". **[doc]**
- **HTTP de saída:** `Open77.http.request`, permissão `http.request`, `http.allowedHosts` no
  `server.jsonc` (com `*`, loopback e rede privada só se listados explicitamente). **[doc]**
- **HTTP de entrada:** `Open77.http.listen` / `SetHttpHandler`, permissão `http.serve`,
  `httpHandlers.listenUrl` (só http, loopback por padrão, sem autenticação; rotas `/<resource>/<prefixo>`).
  Está no `server.schema.json` do pacote; a página da doc com a assinatura não foi lida. **[doc parcial]**
- **Banco no servidor do jogo:** SQL bridge com `database.access`, uma conexão para o servidor
  todo, sem isolamento por resource. **[doc]** Não usamos: o banco é do backend.

## 3. Arquitetura

```
 Navegador (fora do jogo) ──HTTPS──┐
                                   ▼
 Cliente do jogo                Backend Node/TS ── Postgres
  WebUI worldScreen ──HTTPS/WS──►  (site + API + WS)
     │ window.Open77                ▲
     ▼                              │ HTTP com chave do servidor
  Lua cliente ── net ──► Lua servidor (resource corp_framework)
                                    │ exports
                                    ▼
                               cyberspace
```

- **Um site só.** O mesmo front serve o navegador e o jogo. No jogo ele abre em modo terminal
  (`/terminal/<terminalId>`), que pede identidade ao Lua em vez de login.
- **Resource `corp_framework`** (nome provisório), separado do `cyberspace`. Faz: terminais no
  mundo (prop + tela), emissão de tickets de login, ações "só no jogo", ponte com o cyberspace.
- **Backend fala com o jogo por saída do servidor do jogo**, não o contrário: o Lua servidor faz
  long-poll ao backend para receber comandos (mesmo padrão do `axon_gateway` do Aurum). Assim
  não expomos o `http.serve` nem abrimos porta no servidor do jogo. `http.serve` fica de reserva.
- **A chave do servidor** (segredo entre Lua servidor e backend) fica só no servidor do jogo
  (convar ou arquivo fora do resource), nunca no cliente nem na página.

## 4. Núcleo x configuração por corp x módulos próprios

| Camada | O que tem | Quem mexe |
|---|---|---|
| **Núcleo** | corporações, membros, patentes, permissões, contas e vínculo Discord, terminais, sessões e operador, auditoria, fichas, casos e relatórios, diretivas, intrusão, compartilhamento entre corps | código do framework; igual para todas |
| **Configuração por corp** | nome, tema (cores, logo, fonte), aviso de login, patentes e o que cada uma pode, módulos ligados, campos extras de ficha, terminais e onde ficam | dado no banco, editado pelo painel do diretor da corp ou pela staff |
| **Módulo próprio** | telas, tabelas e permissões de uma corp só. NetWatch: feed de alertas do cyberspace, Blackwall | código num pacote de módulo, carregado se ligado na config |

Regras para manter o núcleo limpo:
- Módulo declara: id (`netwatch.alerts`), permissões que cria, rotas da API, telas do front,
  tabelas (prefixo `mod_<id>_`) e, se precisar, o que ouve do jogo. O núcleo não importa módulo.
- Uma corp nova sem código próprio tem que funcionar só com configuração. É assim que a 2ª
  corp valida o framework.
- Mais de uma corp pode ligar o mesmo módulo (ex.: o feed de alertas também para Arasaka, com
  filtro `ownerCorp`).

## 5. Modelo de dados (Postgres)

Toda tabela de dado de corp leva `corp_id`, e toda consulta passa por ele. Proposta: ligar
**Row Level Security** do Postgres por `corp_id` além do filtro no código, porque vazar dado de
uma corp para outra é o pior erro possível aqui. **[proposta]**

| Tabela | Campos principais |
|---|---|
| `corporations` | `id` (`netwatch`), `label`, `faction_id` (id do cyberspace), `active` |
| `corp_config` | `corp_id`, `theme` jsonb, `login_notice`, `modules` text[], `record_fields` jsonb, `grade_map` jsonb (grau do servidor → patente) |
| `ranks` | `id`, `corp_id`, `label`, `level` (ordem), `permissions` text[] |
| `members` | **espelho** do servidor (§14): `corp_id`, `character_id`, `grade`, `rank_id` (via `grade_map`), `callsign`, `synced_at`. Não é editado pelo framework |
| `characters` | **espelho**: `id` (do servidor), `license`, `name`, `synced_at` |
| `web_accounts` | `id`, `discord_id`, `character_id` |
| `link_codes` | código curto de uso único que o jogador gera no jogo e digita no site (TTL 10 min) |
| `terminals` | `id`, `corp_id`, `label`, `position`, `yaw`, `bucket`, `model`, `active` |
| `terminal_sessions` | `id`, `terminal_id`, `owner_member_id`, `opened_at`, `last_activity`, `locked`, `closed_at`, `closed_reason` |
| `terminal_operator` | `terminal_id`, `license`, `character_id`, `since` (um por terminal) |
| `records` (fichas) | `id`, `corp_id`, `subject_name`, `subject_character_id?`, `fields` jsonb, `classification`, `created_by` |
| `cases` / `case_reports` | caso com status e responsáveis; relatórios com autor, texto e anexos de ficha |
| `directives` | `id`, `corp_id`, `title`, `body`, `min_rank_level`, `published_at`, `expires_at` |
| `audit_log` | `corp_id`, `terminal_id?`, `session_id?`, `as_member_id` (conta usada), `real_character_id` (quem estava no teclado), `action`, `target`, `at`, `ic_visible` |
| `intrusions` | `session_id`, `real_character_id`, `started_at`, `ended_at`, `items_copied` |
| `copies` | `id`, `character_id` (quem copiou), `source_corp_id`, `kind`, `snapshot` jsonb, `at`; vira item shard (§14.3) |
| `copy_opens` | `copy_id`, `character_id` (quem abriu o shard), `at` |
| `shares` | compartilhamento explícito: `from_corp`, `to_corp`, `kind`, `target_id`, `expires_at` |
| `mod_netwatch_alerts` | espelho do alerta do cyberspace: `alert_id`, `jurisdiction`, `owner_corp`, `area`, `node_id`, `status`, `at` (sem `anchor` exato) |

## 6. Patentes e permissões

- Permissão é texto com prefixo: `core.records.read`, `core.records.write`, `core.cases.close`,
  `core.directives.publish`, `core.members.manage`, `netwatch.alerts.read`, `netwatch.blackwall.view`.
- Patente tem `level` e uma lista de permissões. Algumas ações também exigem `level` mínimo
  (ex.: ficha classificada só a partir do nível N).
- Contratar, promover e demitir **não** são ações do framework: são do resource do servidor (§14.2).
  A patente chega pelo `grade` e o `grade_map`.
- Ações marcadas **críticas** (apagar ficha, fechar caso, publicar diretiva, encerrar sessão remota)
  exigem que **quem está no teclado seja o dono da conta**: `real_character_id == owner`. Um
  colega da corp no terminal de outro não faz ação crítica com a conta alheia.
- **Papel derivado "intruso"**: quem opera um terminal com sessão de uma corp à qual não pertence.
  Permissões efetivas = as `*.read` da conta logada **mais** `core.copy`. Nada de escrita. **[decidido]**
  A cópia sai como item shard (§14.3).
- **Staff**: papel fora das corps, só no site, com auditoria própria. Vê o `real_character_id`
  dos logs.

## 7. Sessão de terminal, operador e espelho

Estados de um terminal: `livre` → `sessão aberta` (alguém logou) → `bloqueado` → `sessão fechada`.

- **Sessão pertence ao terminal**, não ao navegador (o contexto da página não persiste). Fica no
  backend. Fecha por: logout, inatividade (`config`, ex. 10 min), encerramento remoto pelo dono
  ou superior (pelo site), restart do servidor de jogo, terminal removido.
- **Bloquear** (o dono sai sem deslogar, mas tranca): pede de novo a identidade do dono para
  abrir; intruso vê só a tela de bloqueio.
- **Operador**: um por vez, como o `open77_vantaos`. Quem chega no terminal e aperta para usar
  pede o "lease" ao servidor do jogo; o Lua servidor confere distância e se o lugar está livre,
  e avisa o backend. O lease cai ao sair do `interact`, ao se afastar ou ao desconectar.
- **Espelho** [decidido]: todo cliente perto do terminal cria a página do terminal como
  espectador. A interface é **dirigida por estado**: o backend guarda o estado de navegação da
  sessão (tela atual, item aberto, rolagem, campo em edição) e manda por WebSocket a todos os
  conectados ao terminal. O operador manda ações; o espectador só recebe. Não há streaming de
  imagem. Texto digitado aparece para os espectadores ao enviar ou com atraso curto (para não
  mandar cada tecla).
- **Fps baixo** nas páginas de terminal (10 a 15) e criar a página só a menos de ~15 m: cada
  cliente renderiza a sua cópia. **[a testar]** custo com 3+ terminais perto.

## 8. Autenticação

**No jogo (ticket de uso único):**
1. A página do terminal carrega e chama `Open77.invoke("auth:ticket")`.
2. O Lua cliente pede ao Lua servidor (`net`). O servidor pega o `license` pelo `source` (o
   cliente nunca diz quem é), confere distância ao terminal e chama o backend com a chave do
   servidor: `POST /game/tickets { license, terminalId, role: operator|viewer }`.
3. O backend responde um ticket aleatório, válido 30 s, uso único, preso a `license + terminalId + role`.
4. O ticket volta à página, que troca por um token de sessão de página (só em memória, curta
   duração) em `POST /terminal/<id>/join`.
5. Logar a **conta** no terminal = o operador é dono de um `member` daquela corp. Com ticket de
   espectador não se faz ação nenhuma.

**Fora do jogo (Discord + código):** login no site por OAuth do Discord; o vínculo com o
personagem é feito com um `link_code` gerado no jogo (comando ou terminal) e digitado no site.

**Por que o ticket passa pelo servidor do jogo:** a página remota é código do site, que qualquer
um abre no navegador. Sem o servidor do jogo confirmar `license` e posição, alguém fingiria estar
no terminal.

## 9. Canal "só no jogo"

Ação marcada `inGameOnly` (ex.: abrir a fechadura do prédio, emitir alerta interno, puxar dado do
cyberspace, copiar para o intruso) só existe no caminho:

`página → Open77.emit → Lua cliente → Lua servidor (confere source, distância, lease) → backend com chave do servidor`.

O backend recusa ações `inGameOnly` que chegam por token do site, mesmo de conta válida. No site
elas aparecem desligadas com o aviso "disponível só no terminal". Na volta (backend pede algo ao
jogo, ex.: diretiva urgente para tocar alarme), o comando vai pelo long-poll do Lua servidor.

## 10. Integração com o cyberspace

Tudo por `Open77.exports.call` do lado do servidor; nada muda no `cyberspace`. **[doc: API.md]**

| Necessidade | Como |
|---|---|
| Feed de alertas da NetWatch | `RegisterAlertAdapter("corpAlerts")`. O export recebe `dispatched/cleared/expired`, **devolve `false`** (não assume a entrega: o cyberspace continua avisando os jogadores) e manda o registro ao backend num `CreateThread` (o export não pode esperar). Sem o `anchor`. Ao subir, sincroniza com `GetActiveAlerts()`. |
| Facção | **O servidor seta** (decidido). O framework não registra resolver nem chama `SetPlayerFaction`: só lê, pelo adapter `faction` (§14.1) ou, sem ele, por `GetPlayerFaction`. |
| Lista de facções | `GetFactions()` ao subir, para validar `corporations.faction_id`. |
| Nodo invadível ligado a uma corp | `RegisterInfrastructureNode({ ownerCorp = "netwatch", ... })`, depois de cada restart do cyberspace. Fica para depois da v1. |

Pontos de atenção do API.md: o cyberspace não confere quem chama; registrar adapter fora do
escopo do arquivo (`CreateThread`); só um adapter por tipo (`owner` se já houver outro). Se a
equipe já registrar resolver ou adapter de alerta em outro resource, combinar com o outro dev.

## 11. Riscos

| Risco | Efeito | Medida |
|---|---|---|
| OPEN//77 em Alpha muda WebUI/screens | terminal para de abrir | conferir `Open77.screens` existe; tela de "terminal indisponível"; teste rápido após cada build |
| Build da VPS sem `Open77.screens` ou sem texto (Stable 147) | não dá para digitar no jogo | conferir build da VPS antes do teste |
| Custo de render: cada cliente desenha cada terminal perto | queda de fps | fps baixo, criar só perto, destruir ao afastar |
| Vazamento entre corps | pior falha de RP e de confiança | `corp_id` em tudo + RLS + teste automático por corp |
| Ticket ou chave do servidor vazando | alguém se passa por jogador | ticket 30 s de uso único; chave só no servidor; HTTPS |
| Site com XSS (fichas são texto livre) | roubo do token no navegador | escapar tudo, CSP forte, sem HTML em campo livre |
| Backend fora do ar | terminal no jogo sem dados | tela de manutenção; jogo segue sem o framework |
| Exports do cyberspace sem controle de quem chama | outro resource mexe nos alertas | fora do nosso alcance; anotar para a equipe |
| Adapter/resolver já registrado por outro resource | registro falha com `owner` | conferir com a equipe antes |
| Aval da equipe (VPS, domínio, resource novo no servidor) | v1 trava | pedir aval com o teste da tela funcionando |

## 12. Recorte da v1

Só a NetWatch, já separada em núcleo + config + módulo:
- Contrato de integração (§14) + `corp_framework_devhost` com dados fixos.
- Login: ticket (jogo). Discord + vínculo por código (site) funciona só no PC enquanto não houver
  VPS e domínio (o OAuth do Discord aceita redirect para `http://localhost`); acesso real "por
  fora" fica para quando houver hospedagem.
- Shard da cópia, com o inventário fake do devhost.
- Patentes e permissões, incluindo intruso só leitura + cópia.
- Fichas, casos com relatório, diretivas.
- Feed de alertas (módulo `netwatch.alerts`).
- 1 ou 2 terminais no mundo com espelho para quem está perto.
- Auditoria com `ic_visible` e visão da staff.

Fora da v1: Blackwall, nodos invadíveis, compartilhamento entre corps, editor de tema no painel,
2ª corp (vem logo depois, para validar).

## 13. Primeiro teste (antes de qualquer backend)

Objetivo: provar o que a doc não mostra junto, **URL remota numa tela de mundo, com ponte Lua e
digitação**.

Montagem:
- Página de teste servida no PC do Ygor (`http://localhost:<porta>`, Vite ou servidor estático).
  Como quem abre a URL é o cliente do jogo, `localhost` funciona para o próprio Ygor sem VPS nem
  domínio. **[decidido: local primeiro]**
- Resource mínimo `corp_screen_test`: copia o padrão do `open77_tv` (prop de monitor + `screens.create`
  + `attach` + `WebUI.create{ entry = "http://localhost:<porta>/terminal", worldScreen = true }` +
  tecla para `interact`). Página com um campo de texto, um botão e um contador vindo do Lua.

Onde rodar: no servidor de testes da Afterlife (VPS), porque o `C:\open77` é só do Aurum. Subir
um resource lá é ação externa: **só com o pedido do Ygor**.

Critérios (cada um anotado com sim/não e o log):
1. A página remota aparece na tela do monitor.
2. `Open77.ready()` + `invoke` respondem pela ponte (página remota recebe `window.Open77`).
3. `interact` dá cursor; clique funciona.
4. Campo de texto recebe digitação (confirma Stable 147+ na build da VPS).
5. Página volta sozinha depois de o servidor HTTP local cair e voltar (comportamento de erro).
6. Com um 2º cliente (se houver), cada um vê a própria cópia (confirma a premissa do espelho).
7. Custo: fps do jogo com a tela a 10, 15 e 30 fps.

Se 1 ou 2 falharem, plano B: página empacotada no resource (`web_files`) que fala com o backend
por `fetch`/WebSocket. Muda só a entrega do front, não o desenho.

## 14. Contrato de integração com o servidor (decidido em 30/11)

O framework **não é dono** de personagem, emprego, facção nem inventário: cada servidor já tem os
seus resources para isso. O framework conversa com eles por um contrato de duas mãos, no mesmo
estilo do cyberspace (`API.md`, "Adapters"): o servidor publica exports e registra **o nome**
deles, porque o OPEN//77 não passa funções entre resources.

### 14.1 O servidor implementa (adapters, chamados pelo framework)

Registro: `Open77.exports.call("corp_framework", "RegisterHostAdapter", tipo, nomeDoExport)`,
dentro de `CreateThread`. O framework chama com `exports.call(...):await()` a partir das próprias
threads; o export do servidor pode esperar banco.

| `tipo` | Recebe | Devolve | Para quê |
|---|---|---|---|
| `character` | `pid` | `{ id, name }` do personagem **ativo**, ou `nil` | multipersonagem: tudo no framework é por personagem, não por `license` |
| `employment` | `characterId` | `{ corp, grade, gradeLabel }` ou `nil` | quem é de qual corp e em que patente |
| `roster` | `corpId` | lista `{ characterId, name, grade, gradeLabel }` | sincronizar a lista de membros ao subir e sob demanda |
| `faction` | `pid` | `factionId` ou `nil` | facção que o servidor setou (opcional: sem ele, usa `GetPlayerFaction` do cyberspace) |
| `giveShard` | `pid`, `shard` (tabela, §14.3) | `true` ou `false, motivo` | entregar a cópia do intruso como item |

Faltando um adapter obrigatório (`character`, `employment`), o framework sobe em modo
"indisponível": os terminais mostram manutenção. Os outros têm comportamento de falta definido.

### 14.2 O servidor avisa (exports do framework, chamados pelo servidor)

| Export | Quando |
|---|---|
| `CharacterLoaded(pid, characterId)` / `CharacterUnloaded(pid)` | troca de personagem; o framework fecha a sessão/lease desse jogador |
| `EmploymentChanged(characterId, corpId \| nil, grade \| nil)` | contratou, promoveu, rebaixou, demitiu. O framework só **espelha**; não contrata nem demite |
| `FactionChanged(pid, factionId \| nil)` | opcional, se o servidor quiser que a mudança apareça na hora |
| `OpenShard(pid, shardData)` | o jogador usou o item shard; o framework mostra o conteúdo (§14.3) |

Os exports do framework respondem na hora (sem `Wait`/`await`; trabalho demorado vai para
`CreateThread`), como o cyberspace exige dos dele.

### 14.3 Shard da cópia

- O intruso escolhe "copiar" no terminal (ação `inGameOnly`). O backend grava um snapshot em
  `copies` e devolve um `shard` pequeno: `{ kind = "corp_copy", copyId, corp, title,
  classification, issuedAt, sig }`. `sig` = HMAC do backend sobre os outros campos, para um item
  com metadado editado não abrir nada.
- O framework chama o adapter `giveShard(pid, shard)`; o servidor cria o item no inventário com o
  `shard` como metadado. Quem tem o item pode passá-lo, vender, perder: o RP é do item.
- Ao usar o item, o servidor chama `OpenShard(pid, shard)`; o framework confere `sig` e mostra o
  snapshot (WebUI de tela, não precisa de terminal). Quem abre o shard não ganha acesso à corp: só
  vê aquele recorte, congelado no momento da cópia.
- Dado guardado no backend, não no item: o item fica pequeno e a corp pode "rastrear" depois
  (log de quem abriu qual cópia, visível à staff). **[proposta]**
- Relação com os Data Shards do cyberspace (`GetSessionShards`): são da sessão de cyberspace e
  voláteis; não usamos. Se a equipe quiser que a cópia também possa ser feita por invasão no
  cyberspace, vira um export novo combinado com o outro dev.

### 14.4 Patente vem do servidor

`grade` do servidor é mapeado para uma patente do framework em `corp_config.grade_map`
(`{ ["3"] = "agente", ["5"] = "diretor" }`). Patentes e permissões continuam do framework; quem a
pessoa é e em que grau está vêm do servidor.

### 14.5 Para testar sem os resources da Afterlife

Um resource `corp_framework_devhost` (só no ambiente de teste) implementa todos os adapters com
dados fixos (2 personagens, NetWatch com 3 graus, um inventário fake que só loga o shard). Ele é
também o exemplo do contrato para o outro dev.

## 16. Produto vendável + encaixe na Afterlife (resposta da equipe, 30/11/2026) **[proposta]**

Fonte: resposta da equipe colada pelo Ygor em 30/11, com tudo desenhado só pela descrição (o
código dos resources deles não está nesta máquina). Ponto a confirmar = **[confirmar]**.

### 16.1 O que já existe na Afterlife

| Assunto | Dono | O que dá para usar |
|---|---|---|
| Personagem | `afterlife_personagens` | `ativo(src)` → `{id, chave}`; `nome(src)`; `titular(src)` → `"chr:<id>"` (chave de inventário e orgs); `nomes({...})` em lote, até 200, inclusive offline. Os três primeiros dão `nil` fora da cidade. Eventos `:entrou (src,id,info)`, `:saiu (src,id)`, `:apagado (conta,id)` |
| Cargos e permissões | `afterlife_hierarquia` | `pode(cargoId, chave)`, evento `afterlife_hierarquia:mudou`. Não guarda membros |
| Emprego | **um resource por org** (`afterlife_netwatch`, `_policia`, `_arasaka`, `_militech`, `_maxtac`, `_nightcorp`, `_medicos`...; `_empresas`, `_gangues`) | NetWatch: `cargo(src)` → `{id,nome,nivel,divisao}` **só em serviço**; `funcionariosEmServico()`. Polícia: `patente(src)`, `carreira(titular)`. Empresas: `empresasDe`, `cargo`, `vinculo`, `temPermissao`. **Sem** lista completa de membros (só `staffOrg`, restrito ao `afterlife_admin`). **Sem** evento padrão de contratação (polícia: `afterlife_policia:patente`; NetWatch: `afterlife_netwatch:servico`) |
| NetWatch | `afterlife_netwatch` 0.4.13, em produção desde 27/11 | já ouve `cyberspace:securityAlertDispatched` e `cyberspace:ejetado` |
| Sites das corps | `afterlife_citinet` (domínio, construtor de sites no holofone, NetWatch, Data Pool) | pronto, **fora de produção**, sem prova no jogo |
| Inventário | `afterlife_inventario` | **sem metadado por item** (titular + item + quantidade, + validade). Dar/tirar: estar em `Config.escritores` e usar `declaracoes(opId, titular, linhas)` (transação de quem chama, `opId` idempotente). Uso: evento `afterlife_inventario:usado (src, titular, item)`; uso tipo `servico` no catálogo chama `comecarComItem(src, item, op)` do resource dono |
| Facção no cyberspace | ninguém | vagas de resolver e de adapter de alerta **livres**; o cyberspace está **fora de produção** (só no servidor de teste) |
| `afterlife_ncx` | virou `afterlife_bolsa` (app Bolsa) | não é core |

### 16.2 Separado, sim, mas sem duplicar

Para vender a outros servidores o framework precisa ser um resource independente. Isso não obriga
a ter dados paralelos aos da Afterlife. A forma é: **núcleo vendável + ponte por servidor**.

```
corp_framework (núcleo, vendável)      corp_framework_host_<servidor> (ponte, uma por servidor)
 terminal no mundo, sessão,    ◄─────►  traduz o contrato §14 para os resources do servidor
 intruso, espelho, acesso web            Afterlife: personagens, hierarquia, orgs, inventário
 módulos (fichas, casos, ...)            servidor sem nada: "host padrão" com membros e cargos próprios
```

- **O que é sempre do núcleo:** terminal no mundo, sessão do terminal, operador, espelho, intruso,
  acesso por fora, auditoria. Isso a Afterlife não tem (o citinet é holofone, não terminal no mundo).
- **Cada função tem uma fonte, escolhida na configuração:** `host` (a ponte entrega o dado do
  servidor) ou `framework` (o núcleo guarda). Na Afterlife: identidade, cargos, permissões e
  emprego = `host`; fichas, casos, diretivas = `framework` (Ygor, 30/11: o que já existir na
  NetWatch o próprio jogador copia para o sistema). Num servidor sem nada,
  tudo `framework` (o "host padrão" vem junto no pacote).
- **Capacidades declaradas pela ponte**, porque nem todo servidor tem tudo:
  `roster` (lista completa de membros: Afterlife **não**), `offlineEmployment` (cargo de quem não
  está no jogo: NetWatch **não**, polícia sim via `carreira`), `itemMetadata` (Afterlife **não**),
  `onDutyOnly` (o cargo só existe em serviço: NetWatch **sim**). O núcleo se adapta a cada uma.
- **Permissões:** do próprio núcleo, não da `afterlife_hierarquia`. A ponte entrega o cargo
  (`id`, `nivel`), e a configuração da corp mapeia cargo/nível → patente do framework (`grade_map`).
  Assim não dependemos de pôr chaves novas na hierarquia e o produto vendido funciona igual em
  qualquer servidor (decidido 30/11: não é preciso saber como a hierarquia recebe chaves).
- **Alertas:** ouvir o evento `cyberspace:securityAlertDispatched`, como a NetWatch já faz, e
  **não** ocupar a vaga do `RegisterAlertAdapter` (a vaga fica livre para a equipe). Feed
  desligável, porque o cyberspace ainda não está em produção.
- **citinet:** fora da v1. Mostrar sites do citinet no terminal é ideia para depois, quando o
  citinet estiver em produção.

### 16.3 Efeitos práticos na Afterlife

- **Login fora de serviço é permitido** (Ygor, 30/11). Como o `cargo(src)` da NetWatch só responde
  em serviço, o terminal e o acesso por fora dependem de um export **`cargoDe(titular)`** na NetWatch
  (como a `carreira` da polícia), que devolva o cargo com ou sem serviço e com o jogador offline.
  **Pedido obrigatório à equipe.** O último cargo visto fica só como cache, nunca como fonte.
- **Sem lista de membros:** a tela "membros da corp" mostra quem está em serviço agora e quem já
  logou alguma vez, sem garantir a lista completa.
- **Escrever no inventário:** o resource da ponte precisa entrar em `Config.escritores` do
  `afterlife_inventario` (pedido à equipe).

### 16.4 Chip de dados (o melhor caminho para inventário sem metadado)

Contrato genérico com dois níveis, pela capacidade `itemMetadata`:
- **Com metadado** (outros servidores): o item leva `{copyId, sig}` e o conteúdo segue o item para
  qualquer mão (§14.3).
- **Sem metadado** (Afterlife): item comum `chip de dados`; o conteúdo fica no banco do framework
  ligado ao **titular que tem o chip**:
  - copiar: o framework grava a cópia em nome do titular e dá 1 `chip de dados` pelo
    `declaracoes` (mesmo `opId`: item e dado entram juntos ou nenhum).
  - usar (`comecarComItem`): mostra as cópias guardadas daquele titular.
  - **passar o chip com o dado:** ação do próprio framework ("entregar chip a alguém perto").
    Numa operação só: tira 1 chip de A, dá 1 chip a B e passa a cópia de A para B. Assim item e
    conteúdo andam juntos.
  - chip passado por fora do framework (troca direta no inventário, chão, loja): o dado não vai.
    Quem recebe vê "chip ilegível", e o dono original continua com a cópia (o RP vira "chip
    criptografado ao portador original").
  - sobra de cópia sem chip (A perdeu o chip): ao usar, só aparecem tantas cópias quantos chips o
    titular tem; o resto fica "sem mídia" até ele ganhar outro chip.

### 16.5 Venda e autoria

- O núcleo e o "host padrão" são do Ygor. A ponte da Afterlife (`corp_framework_host_afterlife`)
  usa nomes e regras da equipe: fica com a Afterlife, fora do pacote vendido.
- O OPEN//77 tem `resourceEscrow` (scripts de **servidor** cifrados e presos a licença). Cliente e
  página web vão sempre em claro.
- Vender algo feito junto com a Afterlife é acordo do Ygor com a equipe, não decisão técnica.

### 16.7 Chip: o dado só se lê num terminal (decidido pelo Ygor, 30/11) — substitui §14.3 e §16.4

**Atualização (30/11): na Afterlife o chip terá metadado.** A equipe vai implementar metadado por
item no `afterlife_inventario` depois; até lá, o teste usa o inventário fake do
`corp_framework_devhost` (§14.5) com metadado. A coluna "sem metadado" abaixo fica só como
alternativa para outros servidores que não tenham (capacidade `itemMetadata = false`).

Os dois casos seguem **o mesmo fluxo**; só muda quem pode carregar o chip.

1. **Copiar** (intruso, no terminal de uma corp): o framework grava a cópia (`copies`) e dá um item
   `chip de dados` (um por cópia). Item e cópia entram na mesma operação.
2. **O chip não abre em lugar nenhum.** Usar o item pelo inventário não mostra nada. Não há
   `OpenShard`, nem uso tipo `servico`, nem WebUI fora do terminal.
3. **Importar:** quem tem o chip vai a um terminal **de outra organização** do framework, logado na
   conta dela (precisa ser membro com permissão `core.records.import`), e escolhe "importar
   chip". A cópia vira um registro **daquela corp** (`records`, com `origin = { corp, copiedAt,
   copyId }`), e o chip é consumido **[proposta: consumir]**.
4. Daí em diante o dado só existe **nos terminais e no site daquela corp**, com as permissões dela.

| | Com metadado no item | Sem metadado (inventário de hoje) |
|---|---|---|
| O item leva | `{ copyId, sig }` | nada; o item é comum |
| Quem pode importar | quem tiver o chip | só o titular que copiou (a cópia fica ligada a ele) |
| Vender ou passar o chip | troca normal de item | o copiador vai junto ao terminal da corp compradora e importa lá (ou é membro dela) |
| Chip trocado por fora | funciona | chega "ilegível" |

- Staff vê no log de quem saiu cada registro importado (`origin`) e quem o trouxe.
- Pedido à equipe: só incluir a ponte em `Config.escritores` (dar e consumir o chip). O uso tipo
  `servico` no catálogo não é mais necessário.

### 16.8 Conteúdo no metadado do chip (decidido pelo Ygor, 30/11) — substitui o `{ copyId, sig }` do §16.7

O conteúdo copiado mora **no metadado do item**, não no banco do framework, para que **outros
resources** possam ler o chip (mercado negro, polícia como prova, cyberspace como Data Shard).
O fluxo de importação no terminal (§16.7, passos 3 e 4) continua igual.

**Formato público e versionado** (parte do contrato vendável; identificadores em inglês, §0):

```lua
{
  kind = "corp_copy", v = 1,
  origin = { corp = "netwatch", terminal = "nw_hq_01", copiedAt = 1764500000 }, -- unix s
  title = "...", classification = "restricted",
  fields = { { label = "...", value = "..." }, ... },
  sig = "<hex>"  -- HMAC-SHA256 do framework sobre os campos acima, serializados em ordem fixa
}
```

- **Capacidade do chip:** o conteúdo tem teto (proposta 4 KB, a confirmar com o limite do
  inventário). Quem copia escolhe os campos que cabem. Tipos de chip com mais capacidade viram
  mecânica de RP (configurável: `chipTypes = { data_chip = 4096, ... }`).
- **Assinatura:** o jogador não edita metadado, mas outro resource com escrita no inventário poderia
  forjar um chip "da NetWatch". A `sig` prova que veio de um terminal real. Só o framework tem o
  segredo; os outros conferem pelo export **`VerifyChip(meta)`** → `true` ou `false, reason`.
- **No banco do framework fica só o registro**, nunca o conteúdo: `copy_log` (`copy_id`,
  `copier_titular`, `source_corp`, `terminal`, `at`, `size`), para a staff rastrear vazamentos.
- **Consequências aceitas:** depois que o chip sai, a corp de origem não consegue apagá-lo; e
  qualquer resource que conheça o formato pode mostrar o conteúdo (fora do nosso controle).
- Servidor sem metadado (`itemMetadata = false`): volta ao modo do §16.7 (conteúdo no banco, preso
  ao copiador).

### 16.6 Membros e cargos próprios (decidido pelo Ygor, 30/11) — substitui §14.4 e parte de §16.2/16.3

- O framework guarda quem é de cada corp e com que cargo (`members` deixa de ser espelho:
  `corp_id`, `titular`, `rank_id`, `callsign`, `added_by`, `added_at`, `removed_at`).
- **Administrador da corp** (permissão `core.members.manage`, ex.: diretor): adiciona e remove
  pessoas, escolhe cargo e acesso. Pode fazer pelo terminal ou pelo site. Ação crítica: exige o
  dono da conta no teclado (§6).
- **Primeiro administrador** de cada corp: criado pela staff do servidor (comando de console ou
  painel staff no site), já que não há ninguém na corp antes dele.
- Adicionar alguém: pelo nome do personagem (busca por `nomes` do `afterlife_personagens`) ou
  escolhendo quem está perto do terminal. A chave guardada é o `titular` (`chr:<id>`).
- **Do servidor só vem a identidade:** `ativo`/`titular`/`nome` do `afterlife_personagens` e os
  eventos `:entrou`/`:saiu`/`:apagado` (personagem apagado → membro removido em todas as corps).
- **Não é mais preciso:** `cargoDe(titular)` na NetWatch, adapters `employment` e `roster`, evento
  de contratação, `grade_map`. Login fora de serviço funciona sem depender da NetWatch.
- **Risco aceito:** quem for demitido no `afterlife_netwatch` continua no sistema até o
  administrador remover. É gestão de RP da corp. A ponte pode, no futuro, oferecer o cargo do
  servidor só como sugestão ao administrador.
- Bom para a venda: o núcleo depende do servidor só para "quem é este jogador" e, opcionalmente,
  para itens.

## 15. Perguntas ainda em aberto

Respondidas em 30/11: multipersonagem, cópia, contratação, facção (ver §1 e §14).

1. **Um backend para vários servidores?** "Cada servidor" tem o seu resource do framework. Se o
   mesmo backend atender mais de um servidor de jogo, todo dado ganha `server_id` (mais um nível
   de isolamento acima de `corp_id`) e cada servidor tem a própria chave. Se for um backend por
   servidor, nada muda.
2. ~~Resources internos da Afterlife~~: respondido pela equipe em 30/11 (§16). **Pedidos à equipe
   que bloqueiam:** a ponte em `Config.escritores` do `afterlife_inventario` (dar e consumir o
   chip de dados, §16.7) e o **metadado por item**, que a equipe vai implementar (30/11). Combinar
   com eles o formato: export para dar item com tabela, como ler o metadado ao consumir, e o limite
   de tamanho (o chip leva só `{ copyId, sig }`, poucos bytes). O `cargoDe(titular)` deixou de ser
   necessário (§16.6). Não precisa mais saber: o que a NetWatch guarda, chaves da hierarquia,
   como o citinet desenha.
   **Nós** escrevemos os adapters do §14.1 (decidido em 30/11), num resource fino por servidor
   (`corp_framework_host_afterlife`), para o núcleo não conhecer nomes da Afterlife.
   Busca no cache do cliente (30/11): `%LOCALAPPDATA%\Open77\modstore\blobs` guarda só scripts de
   cliente do OPEN//77 (`open77_*`) e os pacotes de assets da Afterlife. O
   `transfer-history.json` (08/11) lista 11 pacotes de assets: `afterlife_bolsa`, `_computador`,
   `_scanner`, `_invasao`, `_veiculos`, `_voo_tanque`, `_barcos_iate`, `_propulsor`,
   `_drift_handling`, `_minimapa_combate`, `_chefe_barra`; `afterlife_ncx` aparece dentro de blobs.
   O Lua de cliente das resources da Afterlife **não** fica em disco, e o de servidor nunca chega ao
   cliente. Caminhos que restam: a lista de resources e exports do servidor de testes (VPS, só
   com pedido do Ygor) ou a equipe passar os nomes dos exports.
3. **Hospedagem:** VPS e domínio para o backend, quando houver (hoje não há).
