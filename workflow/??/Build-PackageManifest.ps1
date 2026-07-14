[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$PackageRoot
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $PackageRoot).Path
$outputRoot = Join-Path $root '03_交付校验'
New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null

$manifestPath = Join-Path $outputRoot 'PACKAGE_MANIFEST.json'
$checksumPath = Join-Path $outputRoot 'SHA256SUMS.txt'
$excluded = @($manifestPath, $checksumPath)

$files = Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object {
    $_.FullName -notin $excluded
} | Sort-Object FullName

$entries = foreach ($file in $files) {
    $relative = $file.FullName.Substring($root.Length).TrimStart('\')
    [ordered]@{
        path = $relative
        size_bytes = $file.Length
        sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    }
}

$manifest = [ordered]@{
    schema_version = '1.0'
    package_name = Split-Path -Leaf $root
    generated_at = (Get-Date).ToString('o')
    file_count = @($entries).Count
    total_size_bytes = ($files | Measure-Object Length -Sum).Sum
    files = @($entries)
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($manifestPath, ($manifest | ConvertTo-Json -Depth 8), $utf8NoBom)
$lines = $entries | ForEach-Object { "$($_.sha256)  $($_.path)" }
[System.IO.File]::WriteAllLines($checksumPath, $lines, $utf8NoBom)

[pscustomobject]@{
    ok = $true
    package_root = $root
    file_count = @($entries).Count
    total_size_bytes = $manifest.total_size_bytes
    manifest = $manifestPath
    checksums = $checksumPath
} | ConvertTo-Json -Depth 5
