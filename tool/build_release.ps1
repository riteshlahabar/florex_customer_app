# Release build for the FLOREX customer app. Always obfuscates and keeps the
# symbols (needed to read crash stack traces) in build/symbols.
#
#   .\tool\build_release.ps1 -ApiBaseUrl https://api.example.com/api/v1 -AppVersion 1.0.0 [-Target apk|appbundle|ipa]
param(
    [Parameter(Mandatory = $true)][string]$ApiBaseUrl,
    [Parameter(Mandatory = $true)][string]$AppVersion,
    [ValidateSet('apk', 'appbundle', 'ipa')][string]$Target = 'apk'
)

$ErrorActionPreference = 'Stop'

if (-not $ApiBaseUrl.StartsWith('https://')) {
    Write-Error 'The API base URL must start with https:// for a release build.'
    exit 1
}

if ($Target -ne 'ipa' -and -not (Test-Path 'android/key.properties')) {
    Write-Warning 'android/key.properties is missing - this build is signed with the DEBUG key. Do not ship it.'
}

flutter build $Target --release `
    --obfuscate `
    --split-debug-info=build/symbols `
    "--dart-define=FLOREX_API_BASE_URL=$ApiBaseUrl" `
    "--dart-define=FLOREX_APP_VERSION=$AppVersion"
exit $LASTEXITCODE
