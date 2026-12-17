param(
    [int]$Port = 8080,
    [switch]$SkipSetup,
    [ValidateSet('chrome', 'edge', 'web-server')][string]$Device = 'chrome',
    [switch]$Release
)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)

function Invoke-Checked {
    param([string]$Command, [string[]]$Arguments)
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Command failed (exit $LASTEXITCODE)" }
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Install Flutter (see .fvmrc) and add flutter/bin to PATH.'
}
if (-not (Test-Path .env)) {
    @'
SENTRY_DNS=https://stub@sentry.io/0
SUPABASE_PROJECT_URL=https://stub.supabase.co
SUPABASE_PROJECT_ANON_KEY=ci-stub
'@ | Set-Content -Encoding ascii .env
    Write-Warning 'Created local stub .env. Reference-food backend will not work until configured. No service-role key belongs in a browser build.'
}
if (-not $SkipSetup) {
    Invoke-Checked flutter @('pub', 'get')
    Invoke-Checked flutter @('gen-l10n')
    Invoke-Checked dart @('run', 'build_runner', 'build', '--delete-conflicting-outputs')
}
Write-Host "OpenNutriTracker preview: http://localhost:$Port"
$flutterArgs = @('run', '-d', $Device, '--web-hostname', 'localhost', '--web-port', "$Port", '--no-web-resources-cdn')
if ($Release) { $flutterArgs += '--release' }
Invoke-Checked flutter $flutterArgs
