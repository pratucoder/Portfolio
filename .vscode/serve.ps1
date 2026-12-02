$ErrorActionPreference = 'Stop'

$siteRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\SnapFolio')).TrimEnd('\')
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add('http://localhost:8080/')

Write-Output 'Starting SnapFolio server'
$listener.Start()
Write-Output 'Serving SnapFolio at http://localhost:8080/'

$contentTypes = @{
    '.css'   = 'text/css'
    '.html'  = 'text/html'
    '.ico'   = 'image/x-icon'
    '.jpeg'  = 'image/jpeg'
    '.jpg'   = 'image/jpeg'
    '.js'    = 'application/javascript'
    '.json'  = 'application/json'
    '.png'   = 'image/png'
    '.svg'   = 'image/svg+xml'
    '.ttf'   = 'font/ttf'
    '.webp'  = 'image/webp'
    '.woff'  = 'font/woff'
    '.woff2' = 'font/woff2'
}

try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $response = $context.Response

        try {
            if ($context.Request.HttpMethod -notin @('GET', 'HEAD')) {
                $response.StatusCode = 405
                continue
            }

            $relativePath = [Uri]::UnescapeDataString($context.Request.Url.AbsolutePath.TrimStart('/'))
            if ([string]::IsNullOrWhiteSpace($relativePath)) {
                $relativePath = 'index.html'
            }

            $filePath = [System.IO.Path]::GetFullPath((Join-Path $siteRoot $relativePath))
            if (-not $filePath.StartsWith($siteRoot + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
                $response.StatusCode = 404
                continue
            }

            if (-not [System.IO.File]::Exists($filePath)) {
                $response.StatusCode = 404
                continue
            }

            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            $extension = [System.IO.Path]::GetExtension($filePath).ToLowerInvariant()
            $response.ContentType = if ($contentTypes.ContainsKey($extension)) {
                $contentTypes[$extension]
            }
            else {
                'application/octet-stream'
            }
            $response.ContentLength64 = $bytes.Length

            if ($context.Request.HttpMethod -eq 'GET') {
                $response.OutputStream.Write($bytes, 0, $bytes.Length)
            }
        }
        finally {
            $response.Close()
        }
    }
}
finally {
    $listener.Stop()
    $listener.Close()
}
