# server — servidor dedicado de teste

Fonte: **SteamCMD oficial da Valve**, login anônimo, app **4019830** (servidor dedicado gratuito da Jagex).

## Baixar / atualizar
```bash
wsl -d Ubuntu-24.04 -u root -- bash /mnt/d/Documentos/CODE/Mods_Dragonwild/server/baixar-servidor.sh          # Linux + Windows
wsl -d Ubuntu-24.04 -u root -- bash /mnt/d/Documentos/CODE/Mods_Dragonwild/server/baixar-servidor.sh linux    # só Linux
```

Destino (dentro do disco Linux, fora do git):
| Pasta | Conteúdo |
|---|---|
| `/srv/rsdw/steamcmd` | SteamCMD |
| `/srv/rsdw/linux` | Build Linux (`RSDragonwildsServer.sh`) — Trilha A (.pak) |
| `/srv/rsdw/windows` | Build Windows (`RSDragonwildsServer.exe`) — Trilha B (UE4SS sob Wine) |

Build baixado em 16/12/2026: buildid **27267061** (Linux 5,1 GB, Windows 4,6 GB).

## Próximo passo
Subir o servidor Linux com o Owner ID do Igor em `RSDragonwilds/Saved/Config/Linux/DedicatedServer.ini` e mundo de teste.
