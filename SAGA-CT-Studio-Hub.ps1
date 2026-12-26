$ErrorActionPreference = "SilentlyContinue"
$vaultDir = "$HOME\SAGA-CT-Vault"
$notesFile = Join-Path $vaultDir "notes.json"
$htmlFile = Join-Path $PSScriptRoot "studio_hub.html"
New-Item -ItemType Directory -Force -Path $vaultDir | Out-Null
if (-not (Test-Path $notesFile)) { "[]" | Set-Content $notesFile -Encoding UTF8 }

$myIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -match "Wi-Fi|Wireless" -and $_.IPAddress -notlike "169.254.*" } | Select-Object -First 1).IPAddress
if (-not $myIp) { $myIp = "127.0.0.1" }
Write-Host "[SAGA-CT STUDIO HUB] Online at http://${myIp}:8096" -ForegroundColor Cyan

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
    elseif ($path -eq "/api/media") {
        $dirs = @("$HOME\Music", "$HOME\Videos") | Where-Object { Test-Path $_ }
        $items = Get-ChildItem -Path $dirs -Recurse -File | Where-Object { $_.Extension -in @(".mp3",".wav",".flac",".m4a",".mp4",".webm",".mkv") } | Select-Object -First 60 | ForEach-Object {
            @{ name = $_.Name; path = $_.FullName; isVideo = ($_.Extension -in @(".mp4",".webm",".mkv")) }
        }
        $json = if ($items) { @($items) | ConvertTo-Json -Compress } else { "[]" }
        $buf = [Text.Encoding]::UTF8.GetBytes($json)
        $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/health") {
        $os = Get-CimInstance Win32_OperatingSystem
        $mem = [math]::Round((($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize) * 100)
        $cpu = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
        $freeGB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
        $json = @{ host = $env:COMPUTERNAME; cpu = $cpu; mem = $mem; freeGB = $freeGB } | ConvertTo-Json -Compress
        $buf = [Text.Encoding]::UTF8.GetBytes($json)
        $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/saves") {
        $dirs = @($vaultDir, "$HOME\Documents") | Where-Object { Test-Path $_ }
        $items = Get-ChildItem -Path $dirs -Recurse -File | Where-Object { $_.Extension -in @(".sav",".srm",".dsv",".mcr",".ps2",".gci") } | Select-Object -First 60 | ForEach-Object {
            @{ name = $_.Name; path = $_.FullName }
        }
        $json = if ($items) { @($items) | ConvertTo-Json -Compress } else { "[]" }
        $buf = [Text.Encoding]::UTF8.GetBytes($json)
        $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/api/notes") {
        if ($req.HttpMethod -eq "POST") {
            $sr = New-Object System.IO.StreamReader($req.InputStream)
            $entry = $sr.ReadToEnd() | ConvertFrom-Json
            $curr = @(Get-Content $notesFile -Raw | ConvertFrom-Json)
            $curr = @($entry) + $curr
            $curr | ConvertTo-Json -Compress | Set-Content $notesFile -Encoding UTF8
            $buf = [Text.Encoding]::UTF8.GetBytes("OK")
        } else {
            $buf = [Text.Encoding]::UTF8.GetBytes((Get-Content $notesFile -Raw))
        }
        $res.ContentType = "application/json"; $res.OutputStream.Write($buf, 0, $buf.Length)
    }
    elseif ($path -eq "/stream") {
        $fp = $req.QueryString["path"]
        if ($fp -and (Test-Path $fp)) {
            $bytes = [System.IO.File]::ReadAllBytes($fp)
            $res.ContentLength64 = $bytes.Length
            $res.OutputStream.Write($bytes, 0, $bytes.Length)
        }
    }
    $res.Close()
}