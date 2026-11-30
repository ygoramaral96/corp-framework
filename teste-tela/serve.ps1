# Local static server for the test: http://127.0.0.1:5199/terminal.html (loopback only).
$ErrorActionPreference = 'Stop'
$web = Join-Path $PSScriptRoot 'web'
if (Get-Command python -ErrorAction SilentlyContinue) {
    python -m http.server 5199 --bind 127.0.0.1 --directory $web
} else {
    $l = [System.Net.HttpListener]::new()
    $l.Prefixes.Add('http://127.0.0.1:5199/')
    $l.Start()
    Write-Host 'Serving web/ at http://127.0.0.1:5199/ (Ctrl+C to stop)'
    $types = @{ '.html' = 'text/html; charset=utf-8'; '.js' = 'text/javascript'; '.css' = 'text/css' }
    while ($l.IsListening) {
        $c = $l.GetContext()
        $name = [IO.Path]::GetFileName($c.Request.Url.LocalPath); if (-not $name) { $name = 'terminal.html' }
        $f = Join-Path $web $name
        if (Test-Path $f -PathType Leaf) {
            $b = [IO.File]::ReadAllBytes($f)
            $c.Response.ContentType = $types[[IO.Path]::GetExtension($f)]
            $c.Response.OutputStream.Write($b, 0, $b.Length)
        } else { $c.Response.StatusCode = 404 }
        $c.Response.Close()
    }
}
