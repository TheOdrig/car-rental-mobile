param([string]$ProviderDirectory)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$contractDir = Join-Path $repoRoot 'contracts\backend\v1'
$pin = Get-Content -LiteralPath (Join-Path $contractDir 'provider-pin.json') -Raw | ConvertFrom-Json

$failures = @()
foreach ($file in $pin.files) {
    $path = Join-Path $contractDir $file.path
    if (-not (Test-Path -LiteralPath $path)) {
        $failures += "Missing pinned file: $($file.path)"
        continue
    }
    $actual = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $file.sha256.ToLowerInvariant()) {
        $failures += "Hash mismatch for $($file.path): pinned $($file.sha256), actual $actual"
    }
}
if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Error $_ -ErrorAction Continue }
    throw 'Backend contract pin check failed.'
}
Write-Output "Pinned backend contract verified ($($pin.files.Count) files, provider commit $($pin.providerCommit))."

if (-not $ProviderDirectory -and $env:CAR_RENTAL_API_DIR) {
    $ProviderDirectory = $env:CAR_RENTAL_API_DIR
}
if (-not $ProviderDirectory) {
    $ProviderDirectory = Join-Path $repoRoot '..\car-rental-api'
}
if (-not (Test-Path -LiteralPath $ProviderDirectory)) {
    Write-Output 'Drift report skipped: car-rental-api checkout not found.'
    return
}

$drift = @()
foreach ($file in $pin.files) {
    $source = Join-Path $ProviderDirectory $file.source
    if (-not (Test-Path -LiteralPath $source)) {
        $drift += "Provider file missing: $($file.source)"
        continue
    }
    $actual = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $file.sha256.ToLowerInvariant()) {
        $drift += "Provider changed since pin: $($file.source)"
    }
}
if ($drift.Count -gt 0) {
    $drift | ForEach-Object { Write-Warning $_ }
    Write-Warning 'Provider drift is informational; re-pin deliberately when adopting the change.'
}
else {
    Write-Output 'No drift against the local car-rental-api checkout.'
}
