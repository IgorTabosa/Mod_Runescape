#!/usr/bin/env bash
# Compila o proxy version.dll (mingw-w64) e instala no build Windows do servidor. Rodar como root.
set -euo pipefail
cd "$(dirname "$0")"
command -v x86_64-w64-mingw32-gcc >/dev/null || { export DEBIAN_FRONTEND=noninteractive; apt-get install -y -q gcc-mingw-w64-x86-64; }
x86_64-w64-mingw32-gcc -shared -O2 -o /tmp/version.dll version_proxy.c version.def -s
B=${RSDW_BASE:-/srv/rsdw}/windows/RSDragonwilds/Binaries/Win64
cp /tmp/version.dll "$B/version.dll"
chown rsdw:rsdw "$B/version.dll"
x86_64-w64-mingw32-objdump -p "$B/version.dll" | grep -A20 'Ordinal/Name' | head -20
