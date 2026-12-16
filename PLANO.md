# PLANO DE IMPLEMENTAÇÃO — Mods RuneScape: Dragonwilds

> **Leia este arquivo antes de qualquer trabalho novo.** Atualize o status (e a seção "Registro") sempre que uma tarefa terminar.
> Legenda: ✅ feito · 🔄 em andamento · ⏳ pendente · ⛔ bloqueado · ❌ inviável

## Regras do projeto (não negociáveis)
1. Mods **só no servidor** (server-side). Xbox Series S e PS5 não rodam mods de cliente.
2. **Produto final = servidor Linux do host** (Mac mini M4, container Docker amd64 no OrbStack sob Rosetta, imagem `ghcr.io/runescape/rsdw-dedicated`, ver `especificacao.md`). O Linux no WSL2 deste PC Windows 10 é **só bancada de teste**: nada pode depender de algo que exista só aqui.
3. Nunca quebrar o jogo nem o save: **backup do mundo antes de todo teste**; cada mod liga/desliga por config.
4. Só fontes legítimas: servidor dedicado oficial (Steam app **4019830**, login anônimo) e a cópia do jogo comprada. **Nada de build "da comunidade" pirata/crackeada.**
5. Respeitar as regras da Jagex: nada que mexa em conta, anticheat, microtransações ou servidores oficiais. Tudo roda só no servidor privado do grupo.
6. Fácil de instalar em outra máquina: scripts + README + config de exemplo.
7. **Configuração pelo grupo do Telegram** (decisão do Igor, 16/12): comandos simples para o grupo e opções avançadas fáceis para o host. Aproveitar o bot de Telegram que o host já roda (Python 3.9, só biblioteca padrão).

## Estrutura de pastas
| Pasta | Conteúdo |
|---|---|
| `linux/` | Scripts e notas da instância Linux local (WSL2 + Ubuntu) |
| `server/` | Servidor dedicado de teste (instalação via SteamCMD, configs, compose) |
| `jogo/` | Notas sobre o cliente (o cliente é o do console/Steam do Igor; nada é instalado aqui sem fonte legítima) |
| `mods/` | Código-fonte dos mods (UE4SS Lua) e configs |
| `pesquisa/` | `PESQUISA.md` da thread de pesquisa |
| `backups/` | Backups de mundo feitos antes de testes |
| `scripts/` | Utilitários (backup, instalar mod, empacotar) |

## Fatos técnicos confirmados
- Servidor dedicado: Steam app 4019830, gratuito, login anônimo, Windows e Linux ([guia oficial](https://dragonwilds.runescape.com/news/how-to-dedicated-servers)). Precisa do Owner ID para iniciar. Portas UDP 7777 (jogo) e 8888 (beacon).
- **Confirmado na pesquisa** (`pesquisa/PESQUISA.md`): o servidor **Linux só carrega mods `.pak`** (trio `.pak`+`.utoc`+`.ucas` em `Content/Paks/~mods`). **UE4SS não roda no servidor Linux**, só no build Windows. Daí duas trilhas:
  - **Trilha A** — `.pak` de dados, nativo no Linux: só muda valores (tabelas/curvas). Seguro.
  - **Trilha B** — UE4SS Lua no build **Windows** do servidor sob **Wine** no container. Necessária para lógica nova (baús, portas, categorias, clima). **Precisa ser provada no Mac M4 (Wine + Rosetta) antes de investir nos módulos.**
- Jogo 1.0.x em **Unreal Engine 5.6**. Ferramentas: FModel, retoc, UAssetGUI, UE 5.6, UE4SS, Wine, Docker, Python.
- Servidor e consoles precisam estar em **1.0.0.5+** (corrigiu corrupção de save de console em servidor modado).
- Já existe no jogo o **baú Linked** (~12 m) que alimenta bancadas de receita; o mod estende para estações de processamento.
- **[a verificar]** imagem `ghcr.io/runescape/rsdw-dedicated` como "oficial da Jagex": o guia oficial só cita Steam. Pedir origem ao host.
- **[a verificar]** sliders nativos de mundo personalizado (1.0, 40+): podem já cobrir dia/noite/estabilidade.
- Consoles não carregam mods; só lógica do servidor afeta todos. Interface nova no cliente (menus, telas de receita) **não é possível** em console.

## Fases

### Fase 0 — Planejamento ✅
- ✅ 0.1 Criar PLANO.md e pastas
- ✅ 0.2 Pesquisa concluída (`pesquisa/PESQUISA.md`) e plano ajustado (trilhas A/B, viabilidade)
- ⏳ 0.3 Conferir a lista de sliders do mundo personalizado e a origem da imagem Docker do host

### Fase 1 — Ambiente local Linux (Windows 10, este PC) 
- ✅ 1.1 Instalar Git para Windows (repositório local ligado a `origin/main`)
- ✅ 1.1b Primeiro `git push` feito (login do GitHub salvo neste PC)
- ✅ 1.2a Recursos WSL e Plataforma de Máquina Virtual ativados (OK do Igor em 16/12)
- ✅ 1.2b WSL 3.0.5 + Ubuntu 24.04.5 instalados; disco movido para `linux\instancia\ext4.vhdx` (C: tem só ~6 GB livres)
- ⏳ 1.2c Igor criar o usuário Linux (opcional; scripts rodam como root)
- ✅ 1.3 Docker Engine 29.10.2 + Compose instalados no Ubuntu (systemd ligado), `hello-world` ok
- ✅ 1.4 Documentar em `linux/README.md`

### Fase 2 — Servidor dedicado de teste
- ✅ 2.1 Servidor oficial baixado via SteamCMD (app 4019830, buildid 27267061): `/srv/rsdw/linux` e `/srv/rsdw/windows` no Ubuntu (ver `server/README.md`)
- 🔄 2.2 Servidor Linux de teste rodando (`server/iniciar-linux.sh`, usuário `rsdw`, backup antes de iniciar), sessão registrada no EOS com o Owner ID. Config fica em `Saved/Config/LinuxServer/` (não `Linux/`). Xbox achou o mundo mas não entrou → criado `linux/repasse-udp.ps1` (repasse UDP 7777/8888 Windows→WSL) + regra de firewall. Falta: encaminhamento no roteador para 192.168.1.12 e novo teste
- ✅ 2.3 Build Windows roda sob Wine 9.0 no Ubuntu (`server/iniciar-windows-wine.sh`) e carrega o mundo. UE4SS v4.0.0 carrega via proxy próprio `version.dll` (`server/proxy-version/`), porque o `dwmapi.dll` padrão não é carregado pelo servidor headless. (Falta: rodar dentro de container Docker igual ao host)
- ⏳ 2.3b Provar Trilha B no Mac M4 do host (Wine sob Rosetta) com mod mínimo só de log. Se falhar: entregar só Trilha A e oferecer servidor Windows/hospedagem
- ⏳ 2.4 Script de backup/restauração do mundo (`scripts/`)

### Fase 3 — Base do mod ("DragonwildsQoL")
- ✅ 3.1 Esqueleto UE4SS Lua em `mods/DragonwildsQoL` (config.json com recarga a quente, log, liga/desliga por módulo, falha fechada, `estado.txt`). Módulos ainda vazios até a 3.3. Parser JSON testado (`mods/testes`)
- 🔄 3.2a `mods/telegram/rsdw_mod_cmds.py`: comandos `/mod` (grupo: ligar/desligar, dia, noite; host: `set`, `padrao`), com limites de valores. Testado. Falta plugar no bot do host
- ⏳ 3.2 Configuração pelo **Telegram** (substitui o menu no jogo, impossível no console): `config.json` com recarga a quente, lido pelo mod; o bot do Telegram edita esse arquivo. Comandos básicos (ligar/desligar módulos, duração do dia/noite) para o grupo; opções avançadas restritas ao host. Sem painel web.
- 🔄 3.3 Dump feito; classes principais anotadas em `jogo/MAPA_CLASSES.md` (tempo, clima, estações, baús, portas). Falta: porta construída pelo jogador e dados de estabilidade

### Fase 4 — Módulos do mod (cada um com chave on/off)
| # | Função | Viabilidade (pesquisa) | Status |
|---|---|---|---|
| 4.1 | Duração do dia e da noite | 🟢 Feito e testado no servidor (sem pulo no relógio). Falta ver no console | ✅ servidor |
| 4.2 | Duração do amanhecer/entardecer | Descartado pelo Igor (16/12): entra na duração do dia/noite | ❌ |
| 4.3 | Frequência de chuva e raios | 🟢 Feito e testado no servidor (pesos dos perfis DWP_*; restaura ao desligar; nunca zera um perfil) | ✅ servidor |
| 4.4 | Baús ligados a estações de processamento | 🟢 Testado com o mundo do host: puxa ingredientes da receita escolhida dos baús a até 12 m (ex.: 26 retalhos de pele do baú para o curtume). Usa MoveItem com slot de destino explícito (-1 não funciona) | ✅ servidor |
| 4.5 | Enviar produtos prontos ao armazenamento | 🟡 Código pronto; sem jogador conectado o tempo do mundo para e a estação não produz, então só dá para testar com alguém no servidor | 🔄 |
| 4.6 | Puxar ingredientes e combustível dos baús | 🟡 Ingredientes ✅ testado. Combustível: código pronto (conta só combustível válido, ignora cinza), falta testar com jogador | 🔄 |
| 4.7 | Interface de receitas/quantidades | Descartado pelo Igor (16/12) | ❌ |
| 4.8 | Portas automáticas por proximidade (só jogadores) | 🟡 Código pronto (`modulos/portas.lua`: UHingeComponent.Server_TryToggling, só DominionPlayerCharacter com PlayerController, fecha só o que abriu); falta testar com portas | 🔄 |
| 4.9 | Construção em qualquer ângulo/posição | Descartado pelo Igor (16/12): risco ao save | ❌ |
| 4.10 | Tags de categoria nos baús | Descartado pelo Igor (16/12) | ❌ |
| 4.11 | Limite de estabilidade de construção | 🟡 Código pronto e ligando no servidor (DT_StabilityProfile: VerticalLoss/HorizontalLoss ÷ multiplicador, 19 perfis). Desligar só vale no reinício (peças podem cair). Falta: testar construindo e ver se a prévia do console aceita | 🔄 |
| 4.12 | Menu de configurações | 🟢 via Telegram + config.json (3.2) | ⏳ |

### Fase 5 — Testes e segurança
- ⏳ 5.1 Testar cada módulo com backup antes; testar desligar o mod e o mundo continuar abrindo
- ⏳ 5.2 Testar com o jogo atualizado (mod deve falhar "fechado": desliga sozinho se não achar a classe)

### Fase 6 — Entrega
- 🔄 6.1 Pacote Docker pronto (`server/docker`: Dockerfile, compose, .env.exemplo, README); testado no PC (x86). Falta: testar no Mac M4 e integrar o bot do Telegram do host
- ⏳ 6.2 Avaliar outras plataformas (Windows nativo, hospedagens tipo Shockbyte/Bisect que já oferecem UE4SS)
- ⏳ 6.3 Commit no GitHub `IgorTabosa/Mod_Runescape`

## Registro
- 2026-12-16: Plano criado. PC: Windows 10 Pro 19045, 16 GB RAM, virtualização ligada no firmware, WSL não instalado, Git não instalado, 91 GB livres no D:.
- 2026-12-16: Pesquisa concluída (`pesquisa/PESQUISA.md`): Linux só `.pak`; UE4SS só no build Windows (Wine); console OK em servidor modado desde 1.0.0.5; construção livre não recomendada; UI nova inviável no console → painel web.
- 2026-12-16: WSL e VirtualMachinePlatform ativados via DISM; aguardando reinício. Push ao GitHub funcionando.
- 2026-12-16: Decisões do Igor: descartados construção livre (4.9), tags de baú (4.10) e interface de receitas (4.7). Configuração via Telegram. Windows 10 é só bancada; alvo final é o Linux do Mac mini.
- 2026-12-16: Ubuntu 24.04 no WSL2 (disco em linux\instancia) e Docker instalados e testados.
- 2026-12-16: SteamCMD + servidor oficial (Linux e Windows) baixados. Esqueleto do mod e comandos /mod do Telegram criados e testados. Aguardando Owner ID do Igor.
- 2026-12-16: Servidor Linux de teste subiu com o Owner ID; join code gerado. Caminho real do ini: Saved/Config/LinuxServer/.
- 2026-12-16: Xbox não conecta ao servidor de teste: nenhum pacote chega ao PC. Indício de CGNAT do provedor (salto 100.66.16.1). Igor vai checar o IP WAN do roteador; alternativa: testar com console no servidor do host no fim.
- 2026-12-16: UE4SS funcionando no servidor Windows sob Wine (proxy version.dll). Dump de classes feito e mapa em jogo/MAPA_CLASSES.md. Dia/noite: AInGameTimeActor.RealTimeMinutesPerInGameDay; clima: pesos em UWeatherSystemSetupDataAsset.
- 2026-12-16: Módulo tempo pronto e testado no servidor: dia e noite com durações separadas, sem pulo no relógio (ajusta StoredTime ao trocar RealTimeMinutesPerInGameDay). Amanhecer/entardecer descartado pelo Igor.
- 2026-12-16: Módulo clima pronto e testado: multiplica pesos de chuva (Rain_Light/Heavy/Storm) e raios (Rain_LightningStorm) nos UDynamicWeatherProfile; desligar restaura. Estações/portas/estabilidade precisam de um mundo com construções para testar (mundo de teste está vazio).
- 2026-12-16: Módulo estacoes escrito (não testado: mundo vazio). Todo acesso a objetos do jogo passou para ExecuteInGameThread. Pedido ao Igor: cópia do mundo do host para testar estações/portas/estabilidade.
- 2026-12-16: Imagem Docker do servidor com mods funcionando no PC (precisa de -nosound e placa de som nula /etc/asound.conf dentro do container).
- 2026-12-16: Módulos portas e estabilidade escritos; os 5 módulos ligam juntos no servidor de teste. main.lua agora espera até 5 min o mundo carregar antes de dar erro de classe. Docker: container precisa de `-nosound` e de /etc/asound.conf nulo (senão o áudio do Wine derruba o servidor). PRÓXIMO: testar estações/portas/estabilidade com a cópia do mundo do host; testar a imagem no Mac M4; plugar /mod no bot do host.
- 2026-12-16: Cópia do mundo do host (MundoDeAmigos) testada no servidor de teste: 47 estações, 59 baús (BP_BaseBuilding_Crate_C / Chest_Small_C), 68 portas (BP_T1_Door_C com HingeComponent). Estações puxam ingredientes ✅. Com 0 jogadores o relógio do mundo fica parado, então produção, portas e construção só podem ser testadas com alguém conectado. Estações só agem com receita escolhida (CurrentRecipe). Original do mundo em /srv/rsdw/backups/mundo-host e backups/mundo-host (fora do git). Nota UE4SS: vários ExecuteWithDelay no mesmo mod deram "Ref was not function"; use um LoopAsync com agenda.
