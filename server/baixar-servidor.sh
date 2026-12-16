#!/usr/bin/env bash
# Baixa o servidor dedicado OFICIAL de RuneScape: Dragonwilds (Steam app 4019830, login anônimo)
# usando a SteamCMD oficial da Valve. Rodar como root no Ubuntu (WSL2 ou Linux nativo).
#   bash server/baixar-servidor.sh            -> builds Linux e Windows
#   bash server/baixar-servidor.sh linux      -> só Linux
# Destino: /srv/rsdw/{steamcmd,linux,windows} (dentro do disco Linux, não no git).
set -euo pipefail
BASE=${RSDW_BASE:-/srv/rsdw}
APP=4019830
ALVOS=${1:-"linux windows"}

export DEBIAN_FRONTEND=noninteractive
dpkg --add-architecture i386
for t in 1 2 3; do apt-get update -q && break || { echo "apt-get update falhou (espelho sincronizando?), tentando de novo..."; sleep 30; }; done
apt-get install -y -q lib32gcc-s1 curl ca-certificates

mkdir -p "$BASE/steamcmd"
if [ ! -x "$BASE/steamcmd/steamcmd.sh" ]; then
  curl -fsSL https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz | tar -xz -C "$BASE/steamcmd"
fi

for alvo in $ALVOS; do
  mkdir -p "$BASE/$alvo"
  "$BASE/steamcmd/steamcmd.sh" +@sSteamCmdForcePlatformType "$alvo" \
    +force_install_dir "$BASE/$alvo" +login anonymous +app_update $APP validate +quit
done
du -sh "$BASE"/* 2>/dev/null
