# Servidor com mods em Docker (para o host)

Imagem `amd64` com Wine 9 + UE4SS v4.0.0 (oficial) + o mod `DragonwildsQoL`. Roda o **build Windows**
do servidor oficial (Steam app 4019830) sob Wine. No Mac M4 (OrbStack) roda via Rosetta, como o servidor atual.

## Instalar
```bash
git clone https://github.com/IgorTabosa/Mod_Runescape.git
cd Mod_Runescape/server/docker
cp .env.exemplo .env      # preencha OWNER_ID
docker compose up -d --build
docker compose logs -f
```

- `./data/server` — arquivos do servidor (build **Windows**). Com `DOWNLOAD=steamcmd` o container baixa/atualiza sozinho.
  Se a SteamCMD travar no Mac, use `DOWNLOAD=none` e baixe com o DepotDownloader (app 4019830, depot Windows) para essa pasta.
- `./data/config/config.json` — configuração do mod (o bot do Telegram edita). Vale em até 10 s, sem reiniciar.
- `./data/config/estado.txt` — o que está ligado de fato no servidor.
- `./data/backups` — backup do mundo a cada início (últimos 30).

## Levar o mundo atual
Pare o servidor atual e copie `RSDragonwilds/Saved/SaveGames` para `./data/server/RSDragonwilds/Saved/SaveGames`.
**Faça backup antes.** O servidor Windows e o Linux usam o mesmo formato de save, mas confira o mundo abrindo uma cópia primeiro.

## Emergência
`MODS=0` no `.env` e `docker compose up -d`: o servidor sobe sem UE4SS (vanilla), com o mesmo mundo.

## Testado
- 16/12/2026, PC Windows 10 + WSL2 (x86_64): sobe, carrega UE4SS e o mod, lê a config do volume.
- **Falta testar no Mac M4 (Rosetta).**
