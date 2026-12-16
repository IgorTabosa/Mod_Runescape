#!/usr/bin/env bash
# Instala Wine (pacotes do Ubuntu) e o UE4SS oficial (GitHub UE4SS-RE/RE-UE4SS) no build Windows do servidor.
# Rodar como root. Trilha B: servidor Windows sob Wine dentro do Linux.
set -euo pipefail
BASE=${RSDW_BASE:-/srv/rsdw}
WIN="$BASE/windows"
UE4SS_VERSAO=${UE4SS_VERSAO:-v4.0.0}
UE4SS_ZIP="UE4SS_${UE4SS_VERSAO}.zip"

export DEBIAN_FRONTEND=noninteractive
dpkg --add-architecture i386
for t in 1 2 3; do apt-get update -q && break || sleep 30; done
apt-get install -y -q --no-install-recommends wine wine64 libwine wine32:i386 unzip xvfb xauth winbind
wine --version

id rsdw >/dev/null 2>&1 || useradd --system --create-home --shell /usr/sbin/nologin rsdw

# UE4SS vai em Binaries/Win64, ao lado do executável Shipping.
BIN="$WIN/RSDragonwilds/Binaries/Win64"
DL="$BASE/downloads/ue4ss-$UE4SS_VERSAO"
mkdir -p "$DL"
if [ ! -f "$DL/$UE4SS_ZIP" ]; then
  curl -fL -o "$DL/$UE4SS_ZIP" "https://github.com/UE4SS-RE/RE-UE4SS/releases/download/$UE4SS_VERSAO/$UE4SS_ZIP"
fi
unzip -o -q "$DL/$UE4SS_ZIP" -d "$BIN"
ls "$BIN"
chown -R rsdw:rsdw "$WIN"
echo "UE4SS $UE4SS_VERSAO instalado em $BIN"
