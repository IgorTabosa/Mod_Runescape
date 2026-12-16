#!/usr/bin/env bash
# Entrada do container: (1) baixa/atualiza o servidor se pedido, (2) instala UE4SS + mod,
# (3) escreve o DedicatedServer.ini, (4) faz backup do mundo, (5) inicia sob Wine.
#
# Variáveis:
#   OWNER_ID (obrigatória)  SERVER_NAME  WORLD_NAME  WORLD_PASSWORD
#   DOWNLOAD=steamcmd|none  (none = arquivos já estão em /data/server, ex.: baixados com DepotDownloader)
#   MODS=1|0                (0 = servidor vanilla, sem UE4SS, para comparar/emergência)
# Pastas:
#   /data/server   build WINDOWS do servidor (app 4019830)
#   /data/config   config.json do mod (o bot do Telegram edita este arquivo)
#   /data/backups  backups automáticos do mundo
set -euo pipefail
: "${OWNER_ID:?Defina OWNER_ID (seu Player ID, no fim do menu Configurações do jogo)}"
SERVER_NAME=${SERVER_NAME:-"Dragonwilds"}
WORLD_NAME=${WORLD_NAME:-"Mundo"}
DOWNLOAD=${DOWNLOAD:-steamcmd}
MODS=${MODS:-1}
SRV=/data/server
BIN="$SRV/RSDragonwilds/Binaries/Win64"
mkdir -p "$SRV" /data/config /data/backups
chown rsdw:rsdw /data /data/server /data/config /data/backups

if [ "$DOWNLOAD" = "steamcmd" ]; then
  echo "[rsdw] baixando/atualizando servidor (Steam app 4019830, build Windows)..."
  runuser -u rsdw -- /opt/steamcmd/steamcmd.sh +@sSteamCmdForcePlatformType windows \
    +force_install_dir "$SRV" +login anonymous +app_update 4019830 validate +quit
fi
[ -f "$BIN/RSDragonwildsServer-Win64-Shipping.exe" ] || { echo "[rsdw] servidor não encontrado em $SRV"; exit 1; }

U="$BIN/ue4ss"
if [ "$MODS" = "1" ]; then
  echo "[rsdw] instalando UE4SS e DragonwildsQoL..."
  mkdir -p "$U"
  cp -rn /opt/ue4ss/ue4ss/. "$U/"   # não sobrescreve ajustes locais do UE4SS
  cp /opt/ue4ss/ue4ss/UE4SS.dll "$U/UE4SS.dll"
  cp /opt/proxy/version.dll "$BIN/version.dll"
  S="$U/UE4SS-settings.ini"
  sed -i -E 's/^(MajorVersion) =.*/\1 = 5/; s/^(MinorVersion) =.*/\1 = 6/; s/^(ConsoleEnabled|GuiConsoleEnabled|GuiConsoleVisible) =.*/\1 = 0/' "$S"
  M="$U/Mods/mods.txt"
  for mod in CheatManagerEnablerMod ConsoleCommandsMod ConsoleEnablerMod SplitScreenMod LineTraceMod Keybinds RSDWDump; do
    sed -i -E "s/^$mod : .*/$mod : 0/" "$M"
  done
  rm -rf "$U/Mods/RSDWDump" "$U/Mods/DragonwildsQoL"
  cp -r /opt/mods/DragonwildsQoL "$U/Mods/"
  grep -q '^DragonwildsQoL :' "$M" || sed -i '1i DragonwildsQoL : 1' "$M"
  # Config fica fora da pasta do jogo, num volume, para o bot editar.
  cp /opt/mods/DragonwildsQoL/config.default.json /data/config/config.default.json  # usado pelo /mod padrao
  [ -f /data/config/config.json ] || cp /opt/mods/DragonwildsQoL/config.default.json /data/config/config.json
  chmod 644 /data/config/*.json
  ln -sf /data/config/config.json "$U/Mods/DragonwildsQoL/config.json"
  touch /data/config/estado.txt
  ln -sf /data/config/estado.txt "$U/Mods/DragonwildsQoL/estado.txt"
else
  echo "[rsdw] MODS=0: iniciando sem UE4SS"
  rm -f "$BIN/version.dll"
fi

INI_DIR="$SRV/RSDragonwilds/Saved/Config/WindowsServer"
INI="$INI_DIR/DedicatedServer.ini"
mkdir -p "$INI_DIR"
[ -f "$INI" ] || printf '[/Script/Dominion.DedicatedServerSettings]\r\n' > "$INI"
definir() {
  if grep -q "^$1=" "$INI"; then sed -i "s|^$1=.*|$1=$2\r|" "$INI"
  else sed -i "/^\[\/Script\/Dominion.DedicatedServerSettings\]/a $1=$2\r" "$INI"; fi
}
definir OwnerId "$OWNER_ID"
definir ServerName "$SERVER_NAME"
definir DefaultWorldName "$WORLD_NAME"
definir WorldPassword "${WORLD_PASSWORD:-}"

SAVES="$SRV/RSDragonwilds/Saved/SaveGames"
if [ -d "$SAVES" ]; then
  tar -czf "/data/backups/saves-$(date +%Y%m%d-%H%M%S).tgz" -C "$SRV/RSDragonwilds/Saved" SaveGames
  ls -1t /data/backups/saves-*.tgz | tail -n +31 | xargs -r rm --
fi

chown -R rsdw:rsdw "$SRV" /data/config
cd "$BIN"
echo "[rsdw] iniciando servidor (mods=$MODS)..."
exec runuser -u rsdw -w WINEPREFIX,WINEARCH,WINEDEBUG,WINEDLLOVERRIDES -- \
  xvfb-run -a wine RSDragonwildsServer-Win64-Shipping.exe RSDragonwilds -log -nosound
