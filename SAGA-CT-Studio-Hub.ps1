$ErrorActionPreference = "SilentlyContinue"
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WinInput {
    [DllImport("user32.dll")] public static extern void mouse_event(int flags, int dx, int dy, int data, int extra);
    [DllImport("user32.dll")] public static extern bool LockWorkStation();
}
"@

$vaultDir = "$HOME\SAGA-CT-Vault"
$photoDir = Join-Path $vaultDir "Photos"
$notesFile = Join-Path $vaultDir "notes.json"
$scFile = Join-Path $vaultDir "shortcuts.json"
$htmlFile = Join-Path $PSScriptRoot "studio_hub.html"

New-Item -ItemType Directory -Force -Path $vaultDir, $photoDir | Out-Null
if (-not (Test-Path $notesFile)) { "[]" | Set-Content $notesFile -Encoding UTF8 }
if (-not (Test-Path $scFile)) { "[]" | Set-Content $scFile -Encoding UTF8 }

$myIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -match "Wi-Fi|Wireless" -and $_.IPAddress -notlike "169.254.*" } | Select-Object -First 1).IPAddress
if (-not $myIp) { $myIp = "127.0.0.1" }
Write-Host "[SAGA-CT STUDIO HUB v2] Online at http://${myIp}:8096" -ForegroundColor Cyan

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://+:8096/")
$listener.Start()

while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $req = $ctx.Request; $res = $ctx.Response
    $res.Headers.Add("Access-Control-Allow-Origin", "*")
    $path = $req.Url.AbsolutePath

    if ($path -eq "/") {
        $bytes = [System.IO.File]::ReadAllBytes($htmlFile)
        $res.ContentType = "text/html; charset=utf-8"
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
    }
    elseif ($path -eq "/api/mouse") {
        $dx = [int]$req.QueryString["dx"]; $dy = [int]$req.QueryString["dy"]
        $click = $req.QueryString["click"]
        if ($dx -ne 0 -or $dy -ne 0) {
            $pos = [System.Windows.Forms.Cursor]::Position
            [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point(($pos.X + $dx), ($pos.Y + $dy))
        }
        if ($click -eq "left") { [WinInput]::mouse_event(0x02, 0, 0, 0, 0); [WinInput]::mouse_event(0x04, 0, 0, 0, 0) }
        if ($click -eq "right") { [WinInput]::mouse_event(0x08, 0, 0, 0, 0); [WinInput]::mouse_event(0x10, 0, 0, 0, 0) }
        $buf = [Text.Encoding]::UTF8.GetBytes("OK"); $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/key") {
        $k = $req.QueryString["k"]
        if ($k) { [System.Windows.Forms.SendKeys]::SendWait($k) }
        $buf = [Text.Encoding]::UTF8.GetBytes("OK"); $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/power") {
        $act = $req.QueryString["act"]
        $msg = "Command sent."
        if ($act -eq "lock") { [WinInput]::LockWorkStation() | Out-Null; $msg = "PC Locked." }
        elseif ($act -eq "sleep") { rundll32.exe powrprof.dll,SetSuspendState 0,1,0; $msg = "Entering Sleep..." }
        elseif ($act -eq "wol") {
            $mac = (Get-NetAdapter | Where-Object { $_.Status -eq "Up" } | Select-Object -First 1).MacAddress -replace "-", ""
            if ($mac.Length -eq 12) {
                $macBytes = 0..5 | ForEach-Object { [Convert]::ToByte($mac.Substring($_*2, 2), 16) }
                $pkt = (,0xFF * 6) + ($macBytes * 16)
                $udp = New-Object System.Net.Sockets.UdpClient; $udp.EnableBroadcast = $true
                $udp.Send($pkt, $pkt.Length, (New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Broadcast, 9))) | Out-Null
                $msg = "Wake-on-LAN Magic Packet broadcast for $mac."
            }
        }
        $buf = [Text.Encoding]::UTF8.GetBytes($msg); $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/photos/upload") {
        $fn = [System.IO.Path]::GetFileName($req.QueryString["name"])
        if (-not $fn) { $fn = "photo_$(Get-Date -Format 'yyyyMMdd_HHmmss').jpg" }
        $dest = Join-Path $photoDir $fn
        $fs = [System.IO.File]::Create($dest); $req.InputStream.CopyTo($fs); $fs.Close()
        $buf = [Text.Encoding]::UTF8.GetBytes("SAVED"); $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/photos") {
        $items = Get-ChildItem -Path $photoDir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 40 | ForEach-Object { @{ name = $_.Name; path = $_.FullName } }
        $json = if ($items) { @($items) | ConvertTo-Json -Compress } else { "[]" }
        $buf = [Text.Encoding]::UTF8.GetBytes($json); $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/shortcuts") {
        if ($req.HttpMethod -eq "POST") {
            $sr = New-Object System.IO.StreamReader($req.InputStream); $entry = $sr.ReadToEnd() | ConvertFrom-Json
            $curr = @(Get-Content $scFile -Raw | ConvertFrom-Json); $curr = @($entry) + $curr
            $curr | ConvertTo-Json -Compress | Set-Content $scFile -Encoding UTF8
            $buf = [Text.Encoding]::UTF8.GetBytes("OK")
        } else { $buf = [Text.Encoding]::UTF8.GetBytes((Get-Content $scFile -Raw)) }
        $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/media") {
        $dirs = @("$HOME\Music", "$HOME\Videos") | Where-Object { Test-Path $_ }
        $items = Get-ChildItem -Path $dirs -Recurse -File | Where-Object { $_.Extension -in @(".mp3",".wav",".flac",".m4a",".mp4",".webm",".mkv") } | Select-Object -First 60 | ForEach-Object {
            @{ name = $_.Name; path = $_.FullName; isVideo = ($_.Extension -in @(".mp4",".webm",".mkv")) }
        }
        $json = if ($items) { @($items) | ConvertTo-Json -Compress } else { "[]" }
        $buf = [Text.Encoding]::UTF8.GetBytes($json); $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/health") {
        $os = Get-CimInstance Win32_OperatingSystem
        $mem = [math]::Round((($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize) * 100)
        $cpu = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
        $freeGB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
        $json = @{ host = $env:COMPUTERNAME; cpu = $cpu; mem = $mem; freeGB = $freeGB } | ConvertTo-Json -Compress
        $buf = [Text.Encoding]::UTF8.GetBytes($json); $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/notes") {
        if ($req.HttpMethod -eq "POST") {
            $sr = New-Object System.IO.StreamReader($req.InputStream); $entry = $sr.ReadToEnd() | ConvertFrom-Json
            $curr = @(Get-Content $notesFile -Raw | ConvertFrom-Json); $curr = @($entry) + $curr
            $curr | ConvertTo-Json -Compress | Set-Content $notesFile -Encoding UTF8
            $buf = [Text.Encoding]::UTF8.GetBytes("OK")
        } else { $buf = [Text.Encoding]::UTF8.GetBytes((Get-Content $notesFile -Raw)) }
        $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/stream") {
        $fp = $req.QueryString["path"]
        if ($fp -and (Test-Path $fp)) {
            $bytes = [System.IO.File]::ReadAllBytes($fp)
            $res.ContentLength64 = $bytes.Length; $res.OutputStream.Write($bytes, 0, $bytes.Length)
        }
    }
    $res.Close()
}