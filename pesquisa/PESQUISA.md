# PESQUISA — Mods server-side para RuneScape: Dragonwilds

> Thread de pesquisa (agente 1). Data: 16/12/2026. Jogo na versão 1.0.x (Unreal Engine 5.6).
> Tudo aqui tem fonte no fim. O que não consegui confirmar está marcado como **[a verificar]**.

---

## 1. Resumo em 6 pontos

1. **O servidor Linux só carrega mods `.pak`** (conteúdo cozido do Unreal em `Content/Paks/~mods`). **UE4SS (Lua/C++) não roda no servidor Linux**: ele só se prende ao executável Windows. Isso é o ponto que decide todo o projeto.
2. Por isso há **duas trilhas**:
   - **Trilha A — `.pak` de dados, nativo no Linux.** Seguro e simples, mas só muda *valores* (tabelas, curvas, constantes). Não dá para "programar" comportamento novo direito.
   - **Trilha B — UE4SS Lua no build *Windows* do servidor rodando sob Wine dentro do container Linux.** Permite lógica nova (automação de baús, portas, categorias, clima). É o que hospedagens como Shockbyte fazem ("tipo de servidor Modded" troca para a versão Windows). Precisa de teste no Mac M4 (Wine + Rosetta).
3. **Console (Xbox/PS5) entra em servidor modado**, e mods só do servidor funcionam para eles. A Jagex corrigiu no patch 1.0.0.5 um bug que corrompia o save de quem entrava de console num servidor modado: **o servidor e todos precisam estar em 1.0.0.5 ou mais novo.**
4. **Qualquer tela nova no jogo (menu de configurações do mod, interface de receitas) é impossível no console.** Substituto: arquivo de config com recarga a quente + **painel web** servido pelo próprio servidor (abre no celular).
5. **Risco de banimento é baixo** se ficarmos no que as Diretrizes de Modding da Jagex permitem: mod gratuito, servidor privado do grupo, nada que altere arquivos originais, conta, compras ou dê vantagem injusta em espaço compartilhado. O risco real é **corromper o save do mundo**, não a conta.
6. **Não existe "versão do jogo adaptada pela comunidade" legítima.** O servidor dedicado é **gratuito e oficial** (Steam app 4019830). Não precisa de cópia do jogo no PC para desenvolver mods de servidor. Builds "da comunidade" do cliente são pirataria: **não usar**.

---

## 2. Instância Linux num PC Windows 10

PC do Igor: Windows 10 Pro 19045, 16 GB, virtualização ligada (ver PLANO.md).

| Opção | Prós | Contras | Veredito |
|---|---|---|---|
| **WSL2 + Ubuntu 24.04 + Docker** | Leve, oficial da Microsoft, roda o mesmo container amd64 do host | No Windows 10 a rede do WSL2 é NAT; o modo "mirrored" só existe no Windows 11. Encaminhar UDP da rede local para dentro do WSL2 não é trivial (`netsh portproxy` só faz TCP) | **Recomendado para desenvolver** |
| **Docker Desktop (backend WSL2)** | Publica portas UDP (`-p 7777:7777/udp`) direto no Windows, o que resolve o problema de rede acima; grátis para uso pessoal | Mais pesado; instalação com admin | **Recomendado se o Xbox do Igor for testar no servidor local** |
| VM Hyper-V/VirtualBox com placa em ponte | IP próprio na rede, console acha fácil | Mais RAM e disco; mais trabalho | Plano B |
| Rodar o **servidor Windows nativo** no PC | Zero virtualização; UE4SS funciona direto; melhor para descobrir classes do jogo | Não testa o ambiente Linux do host | **Útil na fase de pesquisa de classes (Trilha B)** |

Passos (para o executor): `wsl --install -d Ubuntu-24.04` (admin + reinício), depois Docker (Engine dentro do WSL ou Docker Desktop). Regra de firewall do Windows liberando UDP 7777 e 8888 se o Xbox for conectar.

**Diferença importante:** no PC o container amd64 roda nativo; no host (Mac M4) ele roda traduzido pelo **Rosetta**. O que funcionar no PC ainda precisa ser validado no Mac, principalmente Wine (Trilha B).

---

## 3. Como obter o jogo/servidor de forma legítima

- **Servidor dedicado:** produto gratuito "RuneScape: Dragonwilds – Dedicated Servers", **Steam app 4019830**, Windows e Linux 64-bit. Baixa com SteamCMD (`+login anonymous +app_update 4019830 validate`) ou DepotDownloader (o host já usa DepotDownloader porque a SteamCMD trava no Mac). Para a Trilha B baixa-se o depot **Windows** com `+@sSteamCmdForcePlatformType windows`.
- **Cliente:** não é necessário no PC. Igor joga no Xbox. Para mapear classes e assets basta o próprio build do servidor (ele tem os `.pak`/`.utoc` do jogo, sem parte visual). Se um dia quiserem cliente de PC, só a cópia comprada na Steam.
- **"Versão adaptada pela comunidade":** o que existe de legítimo na comunidade são **imagens Docker** que empacotam o servidor oficial (ex.: `indifferentbroccoli/runescape-dragonwilds-server-docker`, que também baixa com DepotDownloader). Isso é ok. Builds do *jogo* distribuídas por terceiros são pirataria e quebram os Termos da Jagex: **descartado**.
- **[a verificar]** A especificação do host diz que a imagem `ghcr.io/runescape/rsdw-dedicated:2.0.1` é "oficial da Jagex". O guia oficial da Jagex só cita Steam/SteamCMD e não menciona Docker; não achei essa imagem em buscas públicas. Pedir ao host o link de origem (Dockerfile) antes de basear o mod nela.

---

## 4. Limites que não geram banimento

Fonte principal: **RuneScape: Dragonwilds Community Modding Guidelines** (legal.jagex.com).

**Permitido / incentivado:** QoL, expandir sistemas, conteúdo novo que não sobrescreve o original, correções, assets próprios, documentação clara.

**Proibido:**
- Mod pago, doação, anúncio.
- Mods que corrompem saves, derrubam servidores, quebram personagens ou atrapalham o multiplayer.
- **Trapaça em multiplayer/espaço compartilhado** (single-player pode).
- **Sobrescrever ou apagar arquivos originais do jogo** (por isso mods vão em `~mods`/pasta do UE4SS, nunca editando os `.pak` originais).
- Reaproveitar código/asset de outros sem permissão, "modpacks".
- Contornar compra de conteúdo pago; alegar endosso da Jagex.

**Anti-cheat:** não há anti-cheat documentado para o Dragonwilds nas fontes; as diretrizes não falam de punição automática. A Jagex anunciou que servidores **"Vanilla" serão "fully secure" e marcados na lista**, e servidores moddáveis continuam permitidos. Hospedagens comentam "Secure Servers" para 2027 sem detalhes **[a verificar quando sair]**.

**Console/crossplay:** mods não tocam o console; o console só conversa com o servidor. A conta Xbox/PSN não roda nada modificado. O ponto sensível foi o bug de save já corrigido em 1.0.0.5.

**Regras práticas para o nosso mod:**
1. Só no servidor privado do grupo, com senha.
2. Nada de mexer em conta, loja, conquistas ou serviços da Jagex/EOS.
3. Tudo como QoL configurável que o grupo combinou (não é "vantagem injusta" num mundo onde todos concordam).
4. Nunca editar arquivos originais; nada de DLL no cliente.
5. Gratuito, código próprio, README dizendo o que muda.

---

## 5. Arquivos e pastas relevantes (servidor)

| Caminho (relativo à pasta do servidor) | Para quê | Mexer? |
|---|---|---|
| `RSDragonwilds/Saved/Config/LinuxServer/DedicatedServer.ini` (corrigido no teste) (Windows: `.../WindowsServer/`) | Config, seção `[/Script/Dominion.DedicatedServerSettings]`: `OwnerId`, `ServerName`, `DefaultWorldName`, `AdminPassword`, `WorldPassword`, `ServerGuid` (não editar), `PlatformPolicy=Crossplay` (1.0) | Sim (só valores) |
| `RSDragonwilds/Saved/SaveGames/` | Mundo e personagens | **Só backup.** Nunca escrever dados do mod aqui |
| `RSDragonwilds/Saved/Logs/RSDragonwilds.log` | Log (útil para ver mods carregando) | Ler |
| `RSDragonwilds/Content/Paks/*.pak/.utoc/.ucas` | Conteúdo original | **Nunca alterar** |
| `RSDragonwilds/Content/Paks/~mods/` | Mods `.pak` (Trilha A). Precisa do trio `.pak` + `.utoc` + `.ucas`; `.pak` sozinho não monta no Linux | Sim |
| `RSDragonwilds/Content/Paks/LogicMods/` | Mods Blueprint carregados pelo BPModLoader do UE4SS | Trilha B |
| `RSDragonwilds/Binaries/Win64/` (`ue4ss/`, `dwmapi.dll`) | UE4SS no build Windows | Trilha B |

- **Configurações de mundo personalizado** (1.0 tem 40+ sliders no "Advanced"): ficam dentro do save. Não dá para editar no servidor; cria-se o mundo no single-player e sobe o save, ou usa editor de save. **[a verificar: lista dos sliders]** Antes de programar qualquer coisa, conferir se duração do dia, clima ou estabilidade já são sliders nativos. Se forem, é a solução mais segura.
- Conflito entre fontes: uma diz que 1.0 removeu `AdminPassword`, outra que não. **[a verificar no .ini real do host]**

---

## 6. Tecnologias e ferramentas

| Ferramenta | Uso | Trilha |
|---|---|---|
| **FModel** | Navegar e exportar assets/DataTables dos `.pak` (precisa da versão UE 5.6 e, se houver, chave AES) | A e B |
| **retoc** | Desempacotar/empacotar IoStore (`.utoc/.ucas`) | A |
| **UAssetGUI / UAssetAPI** | Editar valores de DataTable/DataAsset sem abrir o editor | A |
| **Unreal Engine 5.6** (Epic Launcher) | Cozinhar assets/Blueprints novos (o kit "RSDW Custom Builds" usa UE 5.6 + retoc + Python) | A e B |
| **UE4SS** (versão para RSDragonwilds no Nexus) | Lua 5.4, hooks em funções, Live View, dump de objetos/classes, BPModLoader | B |
| **Wine 9/10 (wow64) + container Debian amd64** | Rodar `RSDragonwildsServer.exe` Windows no Linux | B |
| Docker / OrbStack | Empacotar e instalar fácil em qualquer máquina | A e B |
| Python 3 | Gerador de config → `.pak` (Trilha A), painel web (Trilha B pode usar Lua + arquivo JSON) | A e B |
| SML (KeinZantezuken) | Alternativa ao UE4SS para BP mods no cliente; **[a verificar]** se funciona em servidor | — |

**Painel web (substitui o menu no jogo):** o mod lê/escreve `config.json` numa pasta própria; um pequeno servidor HTTP (no mesmo container, porta TCP local + Tailscale do host) mostra liga/desliga por módulo, sliders de tempo e a lista de receitas/estoque. Só o dono acessa (senha).

---

## 7. Viabilidade de cada função pedida

Legenda: 🟢 viável · 🟡 viável com ressalvas · 🔴 inviável no console

| # | Função | Trilha | Viabilidade | Observações |
|---|---|---|---|---|
| 1 | Duração de dia e noite | B (A se a taxa estiver em tabela) | 🟢 | O relógio do mundo é do servidor e replica para os clientes. Mudar a velocidade do tempo por período |
| 2 | Duração de amanhecer/entardecer | B | 🟡 | Mesma técnica: velocidade diferente nas janelas de transição. O visual é interpolado no cliente a partir da hora replicada; testar se fica suave |
| 3 | Frequência de chuva e raios | B (A se forem pesos em tabela) | 🟡 | Depende do clima ser sorteado no servidor. Confirmar pela análise de classes |
| 4 | Baús conectados a estações | B | 🟢 | **Já existe no jogo** "baú Linked" (~12 m) para bancadas de receita. O mod estende para estações de processamento (fornalha, forno, tear, curtume, serraria etc.), movendo itens no servidor. Existe mod de cliente parecido ("Linked Storage Stations"), o nosso faria no servidor |
| 5 | Enviar produtos prontos ao baú | B | 🟢 | Servidor move a saída para o baú Linked mais próximo com espaço (e que aceite a categoria, item 10) |
| 6 | Puxar ingredientes e combustível | B | 🟢 | Servidor reabastece a entrada da estação até um mínimo configurável. Respeitar baús Private |
| 7 | Interface de receitas e quantidades | B + web | 🔴 no jogo / 🟢 no painel web | Tela nova não existe no console. Painel web mostra receitas e quanto dá para fazer com o que há nos baús |
| 8 | Portas automáticas só para jogadores | B | 🟢 | Servidor abre/fecha a porta quando um *pawn de jogador* (com PlayerController) chega a X m; ignora NPC/monstro. Estado da porta já replica |
| 9 | Construção em qualquer ângulo/posição | — | 🔴/🟡 | A **pré-visualização e o encaixe rodam no cliente**. O console continua encaixando do jeito vanilla; o servidor só pode aceitar mais coisas, não fazer o controle do console girar livre. **Risco de save:** peças em posição "ilegal" ficam gravadas; se o mod parar após uma atualização, o jogo pode recalcular estabilidade e derrubar ou rejeitar essas peças. Recomendo **não fazer**, ou só "relaxar colisão/terreno" sem gravar nada fora do formato vanilla |
| 10 | Tags de categoria nos baús | B | 🟡 | Servidor devolve ao jogador item fora da categoria. Como não há UI no console para escolher categoria, ver proposta abaixo |
| 11 | Limite de estabilidade de construção | A ou B | 🟡 | Já existe mod `.pak` "No Building Stability", então é valor de dados. Ressalva: se o cliente do console prevê estabilidade localmente, a prévia pode mostrar vermelho mesmo o servidor aceitando. Testar com Xbox. 1.0 trocou o sistema de construção, então mods antigos não servem de referência direta |
| 12 | Menu de configurações para ligar/desligar | web | 🔴 no jogo / 🟢 web | Painel web + `config.json` com recarga a quente + (opcional) comandos de chat do dono **[a verificar se há chat no console]** |

### Proposta para categorias de baú (item 10)

Recomendo **híbrido**: categoria automática tirada dos dados do próprio jogo (tipo/tag do item na DataTable de itens, extraída com FModel) + ajuste manual no painel web.

- **Como o jogador escolhe no console, sem UI:** o baú assume a categoria do **primeiro item colocado** quando está vazio (simples, funciona no Xbox), e o painel web permite trocar/limpar. Baú vazio = sem categoria.
- **Lista inicial de categorias** (a mapear para os itens reais na fase 3.3):
  1. Minérios e barras
  2. Madeira e tábuas
  3. Pedra e argila
  4. Fibras, tecidos e couro
  5. Comida crua e ingredientes
  6. Comida pronta
  7. Sementes e agricultura
  8. Ervas e poções
  9. Runas e itens de magia
  10. Armas
  11. Armaduras
  12. Ferramentas
  13. Munição (flechas, etc.)
  14. Combustível
  15. Materiais de construção
  16. Itens de missão e raros
  17. Diversos (aceita tudo)

---

## 8. Segurança do save (vale para todos os módulos)

1. Backup automático do `SaveGames` antes de iniciar o servidor com o mod e antes de cada atualização (o bot do host já faz backup a cada 30 min; manter).
2. **O mod não grava nada dentro do save.** Dados próprios (categorias de baú, preferências) ficam num JSON separado; se o mod sumir, o mundo vanilla segue igual.
3. Usar apenas ações que o jogo vanilla já faz (mover item, abrir porta, mudar hora). Nada de criar objetos que só existem com o mod.
4. **Falhar fechado:** ao iniciar, o mod confere a versão do jogo e se as classes/funções esperadas existem; se não, desliga o módulo e escreve no log.
5. Testar sempre num **mundo cópia** antes do mundo real.
6. Servidor e consoles em 1.0.0.5 ou mais novo.

---

## 9. Plataformas

| Plataforma | Trilha A (.pak) | Trilha B (UE4SS + Wine) |
|---|---|---|
| Host: Mac mini M4, OrbStack, container amd64 via Rosetta | 🟢 nativo | 🟡 Wine x86-64 sob Rosetta: funciona em geral, mas precisa teste (desempenho, instruções AVX). Projetos Docker de Palworld com Wine dizem que no Apple silicon "funciona por emulação x86", sem suporte especial |
| PC do Igor (Windows 10) | 🟢 em WSL2/Docker | 🟢 Wine no WSL2 ou servidor Windows nativo |
| Servidor Windows nativo (qualquer PC) | 🟢 | 🟢 o mais simples para UE4SS |
| Linux x86 comum (VPS, Unraid) | 🟢 | 🟢 Wine |
| Hospedagens (Shockbyte, Bisect, etc.) | 🟢 upload em `~mods` | 🟢 algumas oferecem tipo "Modded" com UE4SS |
| Clientes Xbox/PS5/Switch 2 | não instalam nada | não instalam nada |
| Cliente PC (Steam) | pode precisar do `.pak` só se o mod mudar visual | não precisa |

---

## 10. Recomendação de ordem

1. **Conferir sliders nativos do mundo personalizado** (podem resolver dia/noite/estabilidade sem mod).
2. Subir servidor oficial no PC (Linux em Docker e Windows nativo), mundo de teste.
3. Com UE4SS no servidor Windows: dump de classes e achar relógio do mundo, clima, estações, baús, portas, estabilidade.
4. Provar a Trilha B no Mac do host com um mod mínimo (só log) **antes** de investir nos módulos.
5. Se a Trilha B não rodar no Mac: entregar só o que a Trilha A permite (valores via `.pak` gerado por script a partir de `config.json`) e oferecer ao host rodar o servidor Windows num PC ou numa hospedagem.

---

## Fontes

- Diretrizes de modding da Jagex: https://legal.jagex.com/docs/policies/runescape-dragonwilds-community-modding-guidelines
- Guia oficial de servidores dedicados (app 4019830, ini, portas): https://runescapedragonwilds.help.jagex.com/hc/en-gb/articles/45365343055249-Dedicated-Servers-How-to-Guide e https://dragonwilds.runescape.com/news/how-to-dedicated-servers
- Jagex sobre servidores Vanilla "fully secure" e moddáveis: https://dragonwilds.runescape.com/news/dedicated-servers-an-update
- Patch 1.0.0.5 (save de console em servidor modado): https://patchbot.io/games/runescape-dragonwilds/articles/1536-1005-patch-notes-releasing-friday
- Mudanças da 1.0 para donos de servidor (`PlatformPolicy`): https://www.gameserverkings.com/blog/dragonwilds-1-0-what-changes-for-server-owners/
- Pak no Linux, UE4SS não carrega no servidor Linux: https://runonflux.com/games/dragonwilds/guides/install-mods , https://www.survivalservers.com/wiki/How_to_Install_Mods_on_a_RuneScape_Dragonwilds_Server , https://github.com/Shakes63/palisade/pull/128
- Hospedagem troca para build Windows para UE4SS; console usa mods de servidor: https://shockbyte.com/help/knowledgebase/articles/how-to-add-mods-to-your-runescape-dragonwilds-server
- Guia de mods em servidor (Linux, consoles, save): https://space-node.net/blog/dragonwilds-mods-server-guide-2026
- Config do servidor: https://xgamingserver.com/docs/runescape-dragonwilds/config-reference
- Mundos personalizados (save criado no single-player): https://shockbyte.com/help/knowledgebase/articles/how-to-set-up-custom-world-settings-on-your-runescape-dragonwilds-server
- Baús Linked vanilla: https://allthings.how/runescape-dragonwilds-how-linked-chests-and-crafting-stations-work/
- Mod de cliente Linked Storage Stations: https://www.curseforge.com/runescape-dragonwilds/ue4ss-mods/linked-storage-stations
- Mods populares (No Building Stability, Stack Size "works on dedicated"): https://nexusmods.com/runescapedragonwilds/mods/top
- SML / UE 5.6: https://nexusmods.com/runescapedragonwilds/mods/6
- Kit de modder (UE 5.6, retoc, Python): https://www.nexusmods.com/runescapedragonwilds/mods/436
- Imagem Docker da comunidade: https://github.com/indifferentbroccoli/runescape-dragonwilds-server-docker
- UE4SS em servidor Windows sob Wine (Palworld, Apple silicon via emulação): https://github.com/ripps818/docker-palworld-dedicated-server-wine e https://gamever.io/knowledge-base/manual-ue4ss-mods-on-a-palworld-server-the-isserver-rule-that-decides-what-runs
- IoStore/retoc: https://github.com/Dmgvol/UE_Modding/blob/main/BasicModding/IoStorePacking.md
- Docker Desktop + WSL2: https://docs.docker.com/desktop/features/wsl/
- Crossplay em servidor dedicado: https://xgamingserver.com/docs/runescape-dragonwilds/crossplay-setup
