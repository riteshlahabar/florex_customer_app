# Release build for the FLOREX customer app. Always obfuscates and keeps the
# symbols (needed to read crash stack traces) in build/symbols.
#
#   .\tool\build_release.ps1 -ApiBaseUrl https://api.example.com/api/v1 -AppVersion 1.0.0 [-Target apk|appbundle|ipa] [-BuildNumber 2]
#
# BuildNumber must go up with every upload to a store; without it the one in
# pubspec.yaml is used.
param(
    [Parameter(Mandatory = $true)][string]$ApiBaseUrl,
    [Parameter(Mandatory = $true)][string]$AppVersion,
    [ValidateSet('apk', 'appbundle', 'ipa')][string]$Target = 'apk',
    [ValidateRange(1, 2100000000)][Nullable[int]]$BuildNumber
)

$ErrorActionPreference = 'Stop'

if (-not $ApiBaseUrl.StartsWith('https://')) {
    Write-Error 'The API base URL must start with https:// for a release build.'
    exit 1
}

if ($Target -ne 'ipa' -and -not (Test-Path 'android/key.properties')) {
    Write-Error 'android/key.properties is missing, so this build cannot be signed. See ARCHITECTURE.md -> Release signing.'
    exit 1
}

$numberArgs = @()
if ($null -ne $BuildNumber) { $numberArgs = @("--build-number=$BuildNumber") }

flutter build $Target --release `
    --obfuscate `
    --split-debug-info=build/symbols `
    "--build-name=$AppVersion" $numberArgs `
    "--dart-define=FLOREX_API_BASE_URL=$ApiBaseUrl" `
    "--dart-define=FLOREX_APP_VERSION=$AppVersion"
exit $LASTEXITCODE
