#!/usr/bin/env bash
# Para o servidor de teste (Linux ou Windows/Wine) com segurança: pede para fechar e espera salvar.
pkill -INT -u rsdw -f '[R]SDragonwildsServer' || true
for i in $(seq 1 30); do pgrep -u rsdw -f '[R]SDragonwildsServer' >/dev/null || break; sleep 1; done
pkill -TERM -u rsdw -f '[R]SDragonwildsServer' 2>/dev/null || true
runuser -u rsdw -- env WINEPREFIX=/home/rsdw/.wine wineserver -k 2>/dev/null || true
pgrep -u rsdw -af '[R]SDragonwildsServer' || echo "servidor parado"
