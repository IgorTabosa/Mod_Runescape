# linux — bancada de teste Linux (WSL2) no Windows 10

Este Linux serve **só para testes**. O produto final roda no container Linux do Mac mini do host.

## Instalação do zero (outro PC Windows 10/11)
1. Ativar os recursos (PowerShell como administrador) e reiniciar:
   ```powershell
   dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
   dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
   ```
2. Depois do reinício: `powershell -ExecutionPolicy Bypass -File linux\instalar-wsl.ps1`
3. (Opcional) mover o disco para esta pasta: `wsl --shutdown; wsl --manage Ubuntu-24.04 --move <pasta>\linux\instancia`
4. Docker: `wsl -d Ubuntu-24.04 -u root -- bash /mnt/<drive>/.../linux/instalar-docker.sh` e depois `wsl --terminate Ubuntu-24.04`

## Estado neste PC
- WSL 3.0.5, Ubuntu 24.04.5 (x86_64), 8 GB de RAM e 16 núcleos visíveis.
- Disco do Ubuntu: `linux\instancia\ext4.vhdx` (fora do git).
- Docker 29.10.2 + Compose, systemd ligado.

## Deixar o Xbox/PS5 entrar no servidor de teste (Windows 10)
A rede do WSL2 no Windows 10 é NAT e o `netsh portproxy` não repassa UDP. Então:
1. Regra de firewall (admin): `New-NetFirewallRule -DisplayName 'Dragonwilds teste (UDP 7777, 8888)' -Direction Inbound -Protocol UDP -LocalPort 7777,8888 -Action Allow -Program "$PSHOME\powershell.exe"`
2. Deixar rodando: `powershell -ExecutionPolicy Bypass -File linux\repasse-udp.ps1` (descobre o IP do WSL sozinho; rode de novo se o PC reiniciar)
3. No roteador: encaminhar UDP 7777 e 8888 para o IP do PC (aqui 192.168.1.12) e, de preferência, reservar esse IP no DHCP.
