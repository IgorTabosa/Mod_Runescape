#!/usr/bin/env bash
# Inicia o servidor de teste (build Linux) como usuário sem privilégios "rsdw".
# Config local (fora do git): /srv/rsdw/local.env com OWNER_ID=..., SERVER_NAME=..., WORLD_NAME=..., WORLD_PASSWORD=...
# Uso (como root): bash server/iniciar-linux.sh   |  parar: pkill -u rsdw -f RSDragonwildsServer
set -euo pipefail
BASE=${RSDW_BASE:-/srv/rsdw}
SRV="$BASE/linux"
. "$BASE/local.env"
: "${OWNER_ID:?defina OWNER_ID em $BASE/local.env}"
SERVER_NAME=${SERVER_NAME:-"Teste Mods"}
WORLD_NAME=${WORLD_NAME:-"MundoTeste"}

id rsdw >/dev/null 2>&1 || useradd --system --create-home --shell /usr/sbin/nologin rsdw

# O build Linux lê Saved/Config/LinuxServer/ (confirmado no log em 16/12/2026; não é .../Linux/).
# No primeiro início o servidor cria o arquivo (com ServerGuid); aqui só trocamos os nossos valores.
CFG_DIR="$SRV/RSDragonwilds/Saved/Config/LinuxServer"
INI="$CFG_DIR/DedicatedServer.ini"
mkdir -p "$CFG_DIR"
[ -f "$INI" ] || printf '[/Script/Dominion.DedicatedServerSettings]\n' > "$INI"
definir() { # chave valor
  if grep -q "^$1=" "$INI"; then
    sed -i "s|^$1=.*|$1=$2|" "$INI"
  else
    sed -i "/^\[\/Script\/Dominion.DedicatedServerSettings\]/a $1=$2" "$INI"
  fi
}
definir OwnerId "$OWNER_ID"
definir ServerName "$SERVER_NAME"
definir DefaultWorldName "$WORLD_NAME"
definir WorldPassword "${WORLD_PASSWORD:-}"

# Backup do mundo antes de cada início (regra do projeto).
SAVES="$SRV/RSDragonwilds/Saved/SaveGames"
if [ -d "$SAVES" ]; then
  mkdir -p "$BASE/backups"
  tar -czf "$BASE/backups/saves-$(date +%Y%m%d-%H%M%S).tgz" -C "$SRV/RSDragonwilds/Saved" SaveGames
  ls -1t "$BASE/backups"/saves-*.tgz | tail -n +21 | xargs -r rm --
fi

chown -R rsdw:rsdw "$SRV"
cd "$SRV"
exec runuser -u rsdw -- ./RSDragonwildsServer.sh -log "$@"
