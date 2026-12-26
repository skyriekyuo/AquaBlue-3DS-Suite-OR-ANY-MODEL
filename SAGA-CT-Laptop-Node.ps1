$ErrorActionPreference = "SilentlyContinue"
$vaultDir = "$HOME\SAGA-CT-Vault"
New-Item -ItemType Directory -Force -Path $vaultDir | Out-Null

$myIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -match "Wi-Fi|Wireless" -and $_.IPAddress -notlike "169.254.*" } | Select-Object -First 1).IPAddress
if (-not $myIp) { $myIp = "127.0.0.1" }

Write-Host "[SAGA-CT MESH] Laptop Node Online at http://${myIp}:8095 | Vault: $vaultDir" -ForegroundColor Cyan

# Background UDP Beacon + Listener (Port 53539) so phone & laptop auto-discover each other
Start-Job -ScriptBlock {
    param($ip)
    $udp = New-Object System.Net.Sockets.UdpClient(53539)
    $udp.EnableBroadcast = $true
    $bcast = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Broadcast, 53539)
    $msg = [Text.Encoding]::UTF8.GetBytes("SAGA-CT-NODE|LAPTOP|$env:COMPUTERNAME|$ip|8095")
    while ($true) {
        $udp.Send($msg, $msg.Length, $bcast) | Out-Null
        Start-Sleep -Seconds 4
    }
} -ArgumentList $myIp | Out-Null

# HTTP Listener (Port 8095) for AirDrop uploads, Clipboard sync, Telemetry & Vault backups
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://+:8095/")
$listener.Start()

while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response
    $res.Headers.Add("Access-Control-Allow-Origin", "*")
    $path = $req.Url.AbsolutePath

    if ($path -eq "/telemetry") {
        $os = Get-CimInstance Win32_OperatingSystem
        $memPct = [math]::Round((($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize) * 100)
        $cpu = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
        $json = @{ node = $env:COMPUTERNAME; ip = $myIp; cpu = $cpu; mem = $memPct; vault = $vaultDir } | ConvertTo-Json -Compress
        $buf = [Text.Encoding]::UTF8.GetBytes($json)
        $res.ContentType = "application/json"
        $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/clipboard") {
        if ($req.HttpMethod -eq "POST") {
            $sr = New-Object System.IO.StreamReader($req.InputStream)
            $txt = $sr.ReadToEnd()
            Set-Clipboard -Value $txt
            Write-Host "[AIRDROP CLIPBOARD] Received $($txt.Length) chars from Phone." -ForegroundColor Green
            $buf = [Text.Encoding]::UTF8.GetBytes("OK")
        } else {
            $clip = Get-Clipboard -Raw
            if (-not $clip) { $clip = "" }
            $buf = [Text.Encoding]::UTF8.GetBytes($clip)
        }
        $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/vault/upload") {
        $fn = $req.QueryString["name"]
        if (-not $fn) { $fn = "drop_$(Get-Date -Format 'yyyyMMdd_HHmmss').bin" }
        $dest = Join-Path $vaultDir ([System.IO.Path]::GetFileName($fn))
        $fs = [System.IO.File]::Create($dest)
        $req.InputStream.CopyTo($fs)
        $fs.Close()
        Write-Host "[SAGA-CT VAULT] Synced file from Phone: $dest" -ForegroundColor Magenta
        $buf = [Text.Encoding]::UTF8.GetBytes("SAVED")
        $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    else {
        $buf = [Text.Encoding]::UTF8.GetBytes("SAGA-CT Laptop Mesh Node Active")
        $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    $res.Close()
}