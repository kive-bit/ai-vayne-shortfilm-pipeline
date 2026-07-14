param(
    [string]$RequiredModel = 'Qwen/Qwen-Image-Edit-2509'
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$controlDir = Get-ChildItem -LiteralPath $projectRoot -Directory | Where-Object {
    Test-Path -LiteralPath (Join-Path $_.FullName 'api_control\api_preflight.ps1')
} | Select-Object -First 1

if ($null -eq $controlDir) {
    throw 'Shared API preflight directory was not found.'
}

$sharedPreflight = Join-Path $controlDir.FullName 'api_control\api_preflight.ps1'

& $sharedPreflight `
    -ProviderId 'siliconflow-cn' `
    -ModelType 'image' `
    -RequiredModel $RequiredModel

exit $LASTEXITCODE
