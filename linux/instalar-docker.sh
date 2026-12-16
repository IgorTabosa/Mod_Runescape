#!/usr/bin/env bash
# Instala Docker Engine (repositório oficial da Docker) no Ubuntu do WSL2.
# Rodar como root: wsl -d Ubuntu-24.04 -u root -- bash /mnt/d/Documentos/CODE/Mods_Dragonwild/linux/instalar-docker.sh
set -euo pipefail

if ! grep -q '^\[boot\]' /etc/wsl.conf 2>/dev/null; then
  printf '[boot]\nsystemd=true\n' >> /etc/wsl.conf
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
. /etc/os-release
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${UBUNTU_CODENAME} stable" \
  > /etc/apt/sources.list.d/docker.list
apt-get update -q
apt-get install -y -q docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
docker --version
docker compose version
echo "Docker instalado. Reinicie o WSL (wsl --shutdown) para ativar o systemd."
