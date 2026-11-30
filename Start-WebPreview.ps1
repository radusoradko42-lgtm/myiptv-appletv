param(
    [int]$Port = 8765,
    [switch]$NoBrowser
)

$ErrorActionPreference = "Stop"
$webRoot = Join-Path $PSScriptRoot "web-preview"

$listener = New-Object System.Net.HttpListener
$prefix = "http://localhost:$Port/"
$listener.Prefixes.Add($prefix)
$listener.Start()

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  myiptv. Apple TV Web Preview + Xtream CORS Proxy" -ForegroundColor Green
Write-Host "  URL: $prefix" -ForegroundColor Yellow
Write-Host "  Stlacte Ctrl+C pre ukoncenie servera." -ForegroundColor Gray
Write-Host "==========================================================" -ForegroundColor Cyan

if (-not $NoBrowser) {
    Start-Process $prefix | Out-Null
}

$mimeTypes = @{
    ".html" = "text/html; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".json" = "application/json; charset=utf-8"
    ".jpg"  = "image/jpeg"
    ".jpeg" = "image/jpeg"
    ".png"  = "image/png"
    ".svg"  = "image/svg+xml"
}

try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $req = $context.Request
        $res = $context.Response
        $res.Headers.Add("Access-Control-Allow-Origin", "*")

        try {
            if ($req.Url.AbsolutePath -eq "/xtream-proxy") {
                $targetUrl = $req.QueryString["url"]
                if ([string]::IsNullOrWhiteSpace($targetUrl)) {
                    $res.StatusCode = 400
                    $res.Close()
                    continue
                }
                $wc = New-Object System.Net.WebClient
                $wc.Encoding = [System.Text.Encoding]::UTF8
                $payload = $wc.DownloadData($targetUrl)
                $res.ContentType = "application/json; charset=utf-8"
                $res.ContentLength64 = $payload.Length
                $res.OutputStream.Write($payload, 0, $payload.Length)
                $res.Close()
                continue
            }

            $relPath = $req.Url.AbsolutePath.TrimStart("/")
            if ([string]::IsNullOrEmpty($relPath)) { $relPath = "index.html" }
            $filePath = Join-Path $webRoot ($relPath -replace "/", "\")

            if (Test-Path $filePath -PathType Leaf) {
                $ext = [System.IO.Path]::GetExtension($filePath).ToLowerInvariant()
                $res.ContentType = if ($mimeTypes.ContainsKey($ext)) { $mimeTypes[$ext] } else { "application/octet-stream" }
                $bytes = [System.IO.File]::ReadAllBytes($filePath)
                $res.ContentLength64 = $bytes.Length
                $res.OutputStream.Write($bytes, 0, $bytes.Length)
            } else {
                $res.StatusCode = 404
            }
        } catch {
            $res.StatusCode = 502
        } finally {
            $res.Close()
        }
    }
} finally {
    $listener.Stop()
}
