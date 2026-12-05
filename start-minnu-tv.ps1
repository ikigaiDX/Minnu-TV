# Serves Minnu TV on http://localhost:8321 (needed for YouTube videos to play) and opens it in its own window.
# Close this window to stop it.
param([switch]$NoOpen)
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8321
$url = "http://localhost:$port/"

function Open-MinnuTV {
    if ($NoOpen) { return }
    $edge = @(
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($edge) { Start-Process $edge "--app=$url --start-maximized" } else { Start-Process $url }
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($url)
try { $listener.Start() } catch {
    # Already running in another window: just open it.
    Open-MinnuTV
    exit
}

Write-Host "Minnu TV is running at $url  (close this window to stop it)"
Open-MinnuTV

# Only these files are ever served.
$files = @{
    '/'             = @('index.html', 'text/html; charset=utf-8')
    '/index.html'   = @('index.html', 'text/html; charset=utf-8')
    '/manifest.json'= @('manifest.json', 'application/manifest+json')
    '/icon.svg'     = @('icon.svg', 'image/svg+xml')
    '/icon-180.png' = @('icon-180.png', 'image/png')
    '/icon-512.png' = @('icon-512.png', 'image/png')
}
while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $res = $ctx.Response
    $f = $files[$ctx.Request.Url.AbsolutePath]
    if ($f) {
        $bytes = [IO.File]::ReadAllBytes((Join-Path $root $f[0]))
        $res.ContentType = $f[1]
        $res.Headers.Add('Cache-Control', 'no-cache')
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
    } else {
        $res.StatusCode = 404
    }
    $res.Close()
}
