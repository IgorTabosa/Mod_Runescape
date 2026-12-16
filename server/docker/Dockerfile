# Servidor de RuneScape: Dragonwilds com mods (UE4SS + DragonwildsQoL) — build Windows do servidor sob Wine.
# Imagem amd64 (no Mac M4 roda via Rosetta no OrbStack, como o servidor atual do host).
# Os arquivos do jogo NÃO vão na imagem: são baixados da Steam (app 4019830, anônimo) ou montados em /data/server.

# --- Etapa 1: compila o proxy version.dll que carrega o UE4SS ---
FROM --platform=linux/amd64 ubuntu:24.04 AS proxy
RUN for i in 1 2 3 4; do apt-get update && break || sleep 30; done && apt-get install -y --no-install-recommends gcc-mingw-w64-x86-64 && rm -rf /var/lib/apt/lists/*
COPY server/proxy-version/ /src/
RUN x86_64-w64-mingw32-gcc -shared -O2 -o /src/version.dll /src/version_proxy.c /src/version.def -s

# --- Etapa 2: imagem final ---
FROM --platform=linux/amd64 ubuntu:24.04
ARG UE4SS_VERSAO=v4.0.0
ENV DEBIAN_FRONTEND=noninteractive \
    WINEPREFIX=/home/rsdw/.wine WINEARCH=win64 WINEDEBUG=-all \
    WINEDLLOVERRIDES="version=n,b;dwmapi=b"
RUN dpkg --add-architecture i386 && (for i in 1 2 3 4; do apt-get update && break || sleep 30; done) && apt-get install -y --no-install-recommends \
      wine wine64 libwine wine32:i386 xvfb xauth winbind ca-certificates curl unzip lib32gcc-s1 tini \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --shell /bin/bash rsdw
# SteamCMD oficial da Valve e UE4SS oficial (GitHub UE4SS-RE/RE-UE4SS).
RUN mkdir -p /opt/steamcmd /opt/ue4ss \
    && curl -fsSL https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz | tar -xz -C /opt/steamcmd \
    && curl -fsSL -o /tmp/ue4ss.zip "https://github.com/UE4SS-RE/RE-UE4SS/releases/download/${UE4SS_VERSAO}/UE4SS_${UE4SS_VERSAO}.zip" \
    && unzip -q /tmp/ue4ss.zip -d /opt/ue4ss && rm /tmp/ue4ss.zip \
    && chown -R rsdw:rsdw /opt/steamcmd
COPY --from=proxy /src/version.dll /opt/proxy/version.dll
COPY mods/DragonwildsQoL /opt/mods/DragonwildsQoL
# Placa de som "nula": sem ela o áudio do Wine trava o servidor dentro do container.
COPY server/docker/asound.conf /etc/asound.conf
COPY server/docker/entrypoint.sh /entrypoint.sh
RUN sed -i 's/\r$//' /entrypoint.sh && chmod +x /entrypoint.sh \
    && find /opt/mods -name '*.lua' -exec sed -i 's/\r$//' {} +
VOLUME ["/data"]
EXPOSE 7777/udp 8888/udp
ENTRYPOINT ["/usr/bin/tini", "--", "/entrypoint.sh"]
