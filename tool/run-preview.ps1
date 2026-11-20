$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    & "$PSScriptRoot\assert-sdk.ps1"
    if ($LASTEXITCODE -ne 0) { throw 'SDK assertion failed.' }

    $port = 5180
    $listener = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue
    if ($listener) {
        throw "Port $port already has a listener. Stop it yourself before starting this preview; this script never kills processes."
    }

    $sha = (& git rev-parse --short HEAD).Trim()
    if ($LASTEXITCODE -ne 0) { throw 'git rev-parse failed.' }

    & flutter --suppress-analytics run -d web-server --web-hostname 127.0.0.1 --web-port $port `
        --no-web-resources-cdn -t lib/dev_gallery_main.dart "--dart-define=PREVIEW_SHA=$sha"
    if ($LASTEXITCODE -ne 0) { throw 'Flutter preview exited with an error.' }
}
finally {
    Pop-Location
}
