$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    $productionEntry = Get-Content 'lib\main.dart' -Raw
    if ($productionEntry -match 'dev_gallery|fixtures') {
        throw 'Production startup must remain isolated from the development gallery and fixtures.'
    }

    $galleryRoot = (Resolve-Path 'lib\src\dev_gallery').Path
    $galleryEntry = (Resolve-Path 'lib\dev_gallery_main.dart').Path
    $leaks = Get-ChildItem -Path 'lib' -Recurse -Filter '*.dart' |
        Where-Object { -not $_.FullName.StartsWith($galleryRoot) -and $_.FullName -ne $galleryEntry } |
        Select-String -Pattern 'dev_gallery|fixtures' -List
    if ($leaks) {
        throw "Production code must not reference the development gallery or fixtures: $($leaks.Path -join ', ')"
    }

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
