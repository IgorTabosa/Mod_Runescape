# Repassa UDP 7777 (jogo) e 8888 (beacon) do Windows para o servidor dentro do WSL2.
# Necessário só no Windows 10 (rede do WSL2 em NAT; netsh portproxy não faz UDP).
# Uso: powershell -ExecutionPolicy Bypass -File linux\repasse-udp.ps1   (deixe a janela aberta)
param([int[]]$Portas = @(7777, 8888), [string]$Distro = 'Ubuntu-24.04')

$env:WSL_UTF8 = 1
$ipWsl = ((wsl.exe -d $Distro -u root -- hostname -I) -split '\s+' | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' } | Select-Object -First 1)
if (-not $ipWsl) { throw "Não achei o IP do WSL ($Distro). O Ubuntu está ligado?" }
Write-Host "IP do Linux (WSL): $ipWsl"

Add-Type -TypeDefinition @'
using System;
using System.Collections.Concurrent;
using System.Net;
using System.Net.Sockets;
using System.Threading;

public static class RepasseUdp {
    public static void Iniciar(int porta, string destino) {
        var externo = new UdpClient(new IPEndPoint(IPAddress.Any, porta));
        var alvo = new IPEndPoint(IPAddress.Parse(destino), porta);
        var sessoes = new ConcurrentDictionary<string, UdpClient>();
        var vistos = new ConcurrentDictionary<string, DateTime>();
        new Thread(() => {
            while (true) {
                IPEndPoint cliente = new IPEndPoint(IPAddress.Any, 0);
                byte[] dados;
                try { dados = externo.Receive(ref cliente); } catch (SocketException) { continue; }
                string chave = cliente.ToString();
                vistos[chave] = DateTime.UtcNow;
                var c = cliente;
                UdpClient interno = sessoes.GetOrAdd(chave, k => {
                    var u = new UdpClient(new IPEndPoint(IPAddress.Any, 0));
                    Console.WriteLine(DateTime.Now.ToString("HH:mm:ss") + " porta " + porta + ": novo cliente " + k);
                    new Thread(() => {
                        while (true) {
                            try {
                                IPEndPoint de = new IPEndPoint(IPAddress.Any, 0);
                                byte[] resp = u.Receive(ref de);
                                externo.Send(resp, resp.Length, c);
                            } catch (Exception) { break; }
                        }
                    }) { IsBackground = true }.Start();
                    return u;
                });
                try { interno.Send(dados, dados.Length, alvo); } catch (SocketException) { }
            }
        }) { IsBackground = true }.Start();
        // Limpa clientes parados há mais de 5 minutos.
        new Thread(() => {
            while (true) {
                Thread.Sleep(60000);
                foreach (var kv in vistos) {
                    if ((DateTime.UtcNow - kv.Value).TotalMinutes > 5) {
                        UdpClient u; DateTime t;
                        if (sessoes.TryRemove(kv.Key, out u)) u.Close();
                        vistos.TryRemove(kv.Key, out t);
                    }
                }
            }
        }) { IsBackground = true }.Start();
    }
}
'@

foreach ($p in $Portas) {
    [RepasseUdp]::Iniciar($p, $ipWsl)
    Write-Host "Repassando UDP $p -> ${ipWsl}:$p"
}
Write-Host 'Repasse ativo. Feche esta janela (ou Ctrl+C) para parar.'
while ($true) { Start-Sleep -Seconds 3600 }
