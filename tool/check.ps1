$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    & "$PSScriptRoot\assert-sdk.ps1"
    if ($LASTEXITCODE -ne 0) { throw 'SDK assertion failed.' }

    & "$PSScriptRoot\check-backend-contract.ps1"
    if ($LASTEXITCODE -ne 0) { throw 'Backend contract check failed.' }

    & dart format --output=none --set-exit-if-changed lib test tool
    if ($LASTEXITCODE -ne 0) { throw 'Dart formatting check failed.' }

    & flutter --suppress-analytics analyze --no-pub
    if ($LASTEXITCODE -ne 0) { throw 'Flutter analysis failed.' }

    & flutter --suppress-analytics test --no-pub
    if ($LASTEXITCODE -ne 0) { throw 'Flutter tests failed.' }
}
finally {
    Pop-Location
}
