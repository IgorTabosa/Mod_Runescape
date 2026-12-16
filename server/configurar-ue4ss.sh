#!/usr/bin/env bash
# Ajusta o UE4SS para servidor (sem console/cheats) e instala nossos mods. Rodar como root.
# Uso: configurar-ue4ss.sh [--dev]   (--dev também instala o RSDWDump, só para mapear o jogo)
set -euo pipefail
BASE=${RSDW_BASE:-/srv/rsdw}
REPO=$(cd "$(dirname "$0")/.." && pwd)
U="$BASE/windows/RSDragonwilds/Binaries/Win64/ue4ss"
S="$U/UE4SS-settings.ini"
sed -i -E 's/^(MajorVersion) =.*/\1 = 5/; s/^(MinorVersion) =.*/\1 = 6/; s/^(ConsoleEnabled|GuiConsoleEnabled|GuiConsoleVisible) =.*/\1 = 0/' "$S"
M="$U/Mods/mods.txt"
for mod in CheatManagerEnablerMod ConsoleCommandsMod ConsoleEnablerMod SplitScreenMod LineTraceMod Keybinds; do
  sed -i -E "s/^$mod : .*/$mod : 0/" "$M"
done
liga() { grep -q "^$1 :" "$M" && sed -i -E "s/^$1 : .*/$1 : 1/" "$M" || sed -i "1i $1 : 1" "$M"; }
desliga() { sed -i -E "s/^$1 : .*/$1 : 0/" "$M" 2>/dev/null || true; }
rm -rf "$U/Mods/DragonwildsQoL"
cp -r "$REPO/mods/DragonwildsQoL" "$U/Mods/"
liga DragonwildsQoL
if [ "${1:-}" = "--dev" ]; then
  rm -rf "$U/Mods/RSDWDump"; cp -r "$REPO/mods/RSDWDump" "$U/Mods/"; liga RSDWDump
else
  rm -rf "$U/Mods/RSDWDump"; desliga RSDWDump
fi
find "$U/Mods" -name '*.lua' -exec sed -i 's/\r$//' {} +
chown -R rsdw:rsdw "$BASE/windows"
cat "$M"
