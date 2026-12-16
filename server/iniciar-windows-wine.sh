#!/usr/bin/env bash
# Inicia o build WINDOWS do servidor sob Wine (Trilha B, com UE4SS). Rodar como root.
# Usa o mesmo /srv/rsdw/local.env do iniciar-linux.sh. Não rode os dois ao mesmo tempo (mesmas portas).
set -euo pipefail
BASE=${RSDW_BASE:-/srv/rsdw}
SRV="$BASE/windows"
. "$BASE/local.env"
: "${OWNER_ID:?defina OWNER_ID em $BASE/local.env}"
SERVER_NAME=${SERVER_NAME:-"Teste Mods"}
WORLD_NAME=${WORLD_NAME:-"MundoTeste"}

CFG_DIR="$SRV/RSDragonwilds/Saved/Config/WindowsServer"
INI="$CFG_DIR/DedicatedServer.ini"
mkdir -p "$CFG_DIR"
[ -f "$INI" ] || printf '[/Script/Dominion.DedicatedServerSettings]\r\n' > "$INI"
definir() {
  if grep -q "^$1=" "$INI"; then sed -i "s|^$1=.*|$1=$2\r|" "$INI"
  else sed -i "/^\[\/Script\/Dominion.DedicatedServerSettings\]/a $1=$2\r" "$INI"; fi
}
definir OwnerId "$OWNER_ID"
definir ServerName "$SERVER_NAME (UE4SS)"
definir DefaultWorldName "$WORLD_NAME"
definir WorldPassword "${WORLD_PASSWORD:-}"

SAVES="$SRV/RSDragonwilds/Saved/SaveGames"
if [ -d "$SAVES" ]; then
  mkdir -p "$BASE/backups"
  tar -czf "$BASE/backups/win-saves-$(date +%Y%m%d-%H%M%S).tgz" -C "$SRV/RSDragonwilds/Saved" SaveGames
  ls -1t "$BASE/backups"/win-saves-*.tgz | tail -n +21 | xargs -r rm --
fi

chown -R rsdw:rsdw "$SRV"
export WINEPREFIX=/home/rsdw/.wine WINEDEBUG=-all WINEARCH=win64
# version=n,b: usa nosso proxy version.dll (carrega o UE4SS); o servidor headless não carrega dwmapi.
export WINEDLLOVERRIDES="version=n,b;dwmapi=b"
cd "$SRV/RSDragonwilds/Binaries/Win64"
exec runuser -u rsdw -w WINEPREFIX,WINEDEBUG,WINEARCH,WINEDLLOVERRIDES -- \
  xvfb-run -a wine RSDragonwildsServer-Win64-Shipping.exe RSDragonwilds -log -nosound "$@"
