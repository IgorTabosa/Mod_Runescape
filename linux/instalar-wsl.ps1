# Rodar DEPOIS de reiniciar o Windows (os recursos WSL e VirtualMachinePlatform já foram ativados).
# Pode pedir permissão de administrador (UAC).
$ErrorActionPreference = 'Stop'

Write-Host '1/3 Atualizando o WSL para a versão da Microsoft Store/GitHub...'
wsl.exe --update --web-download

Write-Host '2/3 Definindo WSL 2 como padrão...'
wsl.exe --set-default-version 2

Write-Host '3/3 Instalando Ubuntu 24.04 (sem abrir)...'
wsl.exe --install -d Ubuntu-24.04 --web-download --no-launch

Write-Host 'Pronto. Na primeira abertura (wsl -d Ubuntu-24.04) o Ubuntu pede um usuário e senha Linux.'
wsl.exe -l -v
