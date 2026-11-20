$ErrorActionPreference = 'Stop'

$sdk = (& flutter --suppress-analytics --version --machine | ConvertFrom-Json)
if ($LASTEXITCODE -ne 0) {
    throw 'Flutter SDK version query failed.'
}

if ($sdk.frameworkVersion -ne '3.47.6' -or $sdk.dartSdkVersion -notlike '3.13.5*') {
    throw "Expected Flutter 3.47.6 / Dart 3.13.5; found Flutter $($sdk.frameworkVersion) / Dart $($sdk.dartSdkVersion)."
}

Write-Output "Pinned SDK verified: Flutter $($sdk.frameworkVersion), Dart $($sdk.dartSdkVersion)."
