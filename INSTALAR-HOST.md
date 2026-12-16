# Guia de instalação para o host (Mac mini M4 + OrbStack)

Este guia instala o servidor de RuneScape: Dragonwilds **com mods** ao lado do servidor que você já tem.
Ele foi escrito para uma pessoa ou para o Claude Code seguir passo a passo.

> **Se você é o Claude Code instalando isto:** siga as etapas na ordem. Não apague nada do servidor
> atual. Pare em cada "✋ Confira" e mostre o resultado ao host antes de seguir. Nunca suba a pasta
> `data/` nem o arquivo `.env` para o git.

## O que muda e o que não muda

- Os jogadores (Xbox e PS5) **não instalam nada**. Os mods rodam só no servidor.
- O servidor com mods usa o **build Windows** do servidor oficial (Steam, app 4019830) rodando sob Wine,
  dentro de um container `amd64`. O OrbStack roda esse container via Rosetta, como já faz com o servidor atual.
- O carregador de mods é o UE4SS v4.0.0, baixado do GitHub oficial (UE4SS-RE/RE-UE4SS).
- O mundo é o mesmo arquivo `.sav`. Já testamos o `MundoDeAmigos.sav` no servidor Windows e ele abriu normalmente.
- Tudo se configura pelo arquivo `data/config/config.json`, ou pelos comandos `/mod` no Telegram (etapa 7).
- **Volta atrás em 1 minuto:** pare o container novo e suba o antigo (etapa 8).

## O que já foi testado

| Parte | Situação |
|---|---|
| Servidor Windows + UE4SS sob Wine, em Docker | ✅ Testado num PC x86 (Linux) |
| Mundo do host abrindo nesse servidor | ✅ Testado |
| Dia e noite com durações separadas | ✅ Testado no servidor |
| Frequência de chuva e raios | ✅ Testado no servidor |
| Estações puxando ingredientes dos baús | ✅ Testado com o mundo do host |
| Produto pronto indo para o baú, combustível, portas automáticas, construir mais alto | ⏳ Só dá para testar com alguém conectado |
| Rodar no Mac M4 (Rosetta) | ⏳ **É o que este teste vai mostrar** |

Todos os módulos vêm **desligados**. Você liga um de cada vez.

---

## 1. Pré-requisitos

- OrbStack instalado e rodando (você já tem).
- `git` (`xcode-select --install` se não tiver).
- Uns 15 GB livres em disco.
- O OrbStack precisa usar Rosetta para imagens `amd64`. Em OrbStack → Settings → System, a opção
  "Use Rosetta to run Intel code" deve estar ligada. Geralmente já vem ligada.

## 2. Baixar o projeto

```bash
cd ~
git clone https://github.com/IgorTabosa/Mod_Runescape.git rsdw-mods
cd ~/rsdw-mods/server/docker
cp .env.exemplo .env
```

## 3. Preencher o `.env`

Abra `~/rsdw-mods/server/docker/.env` e preencha:

```
OWNER_ID=<o mesmo OwnerId do DedicatedServer.ini do servidor atual>
SERVER_NAME=Dragonwilds com mods (teste)
WORLD_NAME=MundoDeAmigos
WORLD_PASSWORD=<a mesma senha do mundo atual>
DOWNLOAD=none
MODS=1
```

- `OWNER_ID` e a senha estão no `DedicatedServer.ini` do servidor atual
  (`.../Saved/Config/LinuxServer/DedicatedServer.ini`).
- `DOWNLOAD=none` porque a SteamCMD costuma travar sob Rosetta. O download é feito na etapa 4, com o DepotDownloader que você já usa.

## 4. Baixar o servidor (build Windows)

Com o DepotDownloader, baixe a versão **Windows** do mesmo app para a pasta `data/server`:

```bash
cd ~/rsdw-mods/server/docker
mkdir -p data/server
DepotDownloader -app 4019830 -os windows -dir data/server
```

(Use o caminho do DepotDownloader que você já tem. É o mesmo download anônimo do servidor oficial.)

✋ **Confira:** este arquivo precisa existir:
`data/server/RSDragonwilds/Binaries/Win64/RSDragonwildsServer-Win64-Shipping.exe`

## 5. Copiar o mundo (cópia, não mover)

1. Pare o servidor atual pelo bot ou pelo `docker compose` dele, para o save ficar consistente.
2. Faça um backup do save atual, do jeito de sempre.
3. Copie o save para o servidor novo:

```bash
mkdir -p ~/rsdw-mods/server/docker/data/server/RSDragonwilds/Saved/SaveGames
cp <pasta do servidor atual>/RSDragonwilds/Saved/SaveGames/MundoDeAmigos.sav \
   ~/rsdw-mods/server/docker/data/server/RSDragonwilds/Saved/SaveGames/
```

Opcional, para manter o mesmo código de entrada: copie também o `DedicatedServer.ini` atual para
`data/server/RSDragonwilds/Saved/Config/WindowsServer/DedicatedServer.ini`. O container só troca
OwnerId, ServerName, DefaultWorldName e WorldPassword, e mantém o resto, incluindo o ServerGuid.
**Para o primeiro teste, é melhor NÃO copiar.** Assim ele aparece como um servidor separado.

## 6. Subir o servidor com mods

O servidor atual precisa estar **parado**, porque os dois usam as portas UDP 7777 e 8888.

```bash
cd ~/rsdw-mods/server/docker
docker compose up -d --build
docker compose logs -f
```

A primeira vez demora: monta a imagem (cerca de 2,5 GB) e o Wine se prepara.

✋ **Confira nos logs:**
- `[rsdw] instalando UE4SS e DragonwildsQoL...`
- `[rsdw] iniciando servidor (mods=1)...`
- Depois de 1 a 3 minutos, linhas do jogo carregando o mapa e criando a sessão.

O arquivo `data/config/estado.txt` mostra os módulos (todos `desligado` no começo).

Se o container cair logo no começo, rode `docker compose logs | tail -80` e mande o resultado para o Igor.
Para voltar, siga a etapa 8.

✋ **Confira no jogo:** entre pelo Xbox ou PS5, procure o servidor "Dragonwilds com mods (teste)" e veja se o mundo é o de vocês.

## 7. Ligar os mods

### Pelo arquivo
Edite `~/rsdw-mods/server/docker/data/config/config.json` e mude `"ativo": false` para `true` no módulo
desejado. Vale em até 10 segundos, sem reiniciar.

| Módulo | O que faz | Opções principais |
|---|---|---|
| `tempo` | Duração do dia e da noite | `dia_minutos` (padrão 17.5), `noite_minutos` (6.5) |
| `clima` | Mais ou menos chuva e raios | `chuva_multiplicador`, `raios_multiplicador` (0 = nunca, 1 = normal, 2 = dobro) |
| `estacoes` | Baús a até 12 m abastecem as estações e recebem o produto | `raio_metros`, `minimo_combustivel` |
| `portas` | Portas abrem para jogadores (monstros não) | `distancia_metros`, `fechar_apos_segundos` |
| `estabilidade` | Constrói mais alto/longe | `multiplicador_limite` (1 a 5) |

⚠️ **Estabilidade:** se desligar depois de construir além do limite normal, as peças que passaram do limite
podem cair no próximo reinício. Faça backup antes de desligar.

### Pelo Telegram (recomendado)
O arquivo `mods/telegram/rsdw_mod_cmds.py` é só Python 3.9 com a biblioteca padrão. Para plugar no bot atual:

1. Copie `~/rsdw-mods/mods/telegram/rsdw_mod_cmds.py` para a pasta do bot.
2. No ambiente do bot, defina `RSDW_MOD_DIR=$HOME/rsdw-mods/server/docker/data/config`.
3. No tratamento de mensagens do bot, acrescente:

```python
import rsdw_mod_cmds

# dentro da função que trata cada mensagem de texto:
if texto.startswith("/mod"):
    resposta = rsdw_mod_cmds.tratar_comando(texto, eh_host=(id_de_quem_mandou == ID_DO_HOST))
    responder(resposta)
```

Comandos para o grupo:

- `/mod` mostra o estado.
- `/mod ligar tempo` e `/mod desligar clima` ligam e desligam módulos.
- `/mod dia 30` e `/mod noite 10` mudam as durações.

Comandos só do host:

- `/mod set estacoes.raio_metros 15` muda uma opção avançada.
- `/mod padrao` volta tudo ao padrão (faz uma cópia antes).

## 8. Voltar ao servidor antigo (a qualquer momento)

```bash
cd ~/rsdw-mods/server/docker
docker compose down
```

Depois suba o servidor antigo como sempre. Como o save foi **copiado**, o mundo antigo está intacto.

Também dá para manter o servidor novo **sem mods**: ponha `MODS=0` no `.env` e rode `docker compose up -d`.

## 9. Atualizações

- **Jogo atualizou:** baixe de novo com o DepotDownloader (etapa 4) e rode `docker compose up -d`.
  Se o mod não reconhecer algo da versão nova, ele desliga sozinho o módulo afetado, e o servidor segue normal.
- **Mod atualizou:** `cd ~/rsdw-mods && git pull`, depois `cd server/docker && docker compose up -d --build`.

## Backups

A cada início, o container salva uma cópia do mundo em `data/backups/` e guarda as últimas 30.
O backup automático do bot do host continua valendo se ele apontar para a pasta de saves nova.

## Segurança e regras

- Só fontes oficiais: o servidor vem da Steam, o UE4SS vem do GitHub oficial e o mod é este repositório.
- Nada roda nos consoles. Os mods mudam só valores e ações que o próprio servidor já faz.
  Não há trapaça de cliente, mudança de conta nem acesso a dados de jogadores.
