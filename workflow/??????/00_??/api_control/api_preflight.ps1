param(
    [string]$ProviderId = 'siliconflow-cn',
    [ValidateSet('', 'image', 'text', 'video', 'audio')]
    [string]$ModelType = '',
    [string]$RequiredModel = '',
    [string]$ConfigPath = (Join-Path $PSScriptRoot 'api_endpoint_lock.json')
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $ConfigPath)) {
    throw "API endpoint lock config is missing: $ConfigPath"
}

$config = Get-Content -LiteralPath $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
$providerProperty = $config.providers.PSObject.Properties[$ProviderId]

if ($null -eq $providerProperty) {
    throw "Provider is not allowlisted: $ProviderId"
}

$provider = $providerProperty.Value
$baseUri = [Uri]$provider.base_url
$allowedHosts = @($provider.allowed_hosts)

if ($allowedHosts -notcontains $baseUri.Host) {
    throw "Configured API host is not allowlisted: $($baseUri.Host)"
}

if (@($provider.forbidden_hosts) -contains $baseUri.Host) {
    throw "Configured API host is forbidden for this credential region: $($baseUri.Host)"
}

$credentialScope = [System.EnvironmentVariableTarget]::$($provider.credential_scope)
$key = [Environment]::GetEnvironmentVariable($provider.credential_env, $credentialScope)

if ([string]::IsNullOrWhiteSpace($key)) {
    throw "$($provider.credential_env) is missing from Windows $($provider.credential_scope) scope."
}

$modelsPath = [string]$provider.endpoints.models
$requestUri = "$($provider.base_url)$modelsPath"

if (-not [string]::IsNullOrWhiteSpace($ModelType)) {
    $requestUri += "?type=$([Uri]::EscapeDataString($ModelType))"
}

$requestHost = ([Uri]$requestUri).Host
if ($allowedHosts -notcontains $requestHost) {
    throw "Preflight request host is not allowlisted: $requestHost"
}

Add-Type -AssemblyName System.Net.Http
$handler = [System.Net.Http.HttpClientHandler]::new()
$client = [System.Net.Http.HttpClient]::new($handler)
$client.Timeout = [TimeSpan]::FromSeconds(20)
$client.DefaultRequestHeaders.Authorization =
    [System.Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer', $key)

try {
    $response = $client.GetAsync($requestUri).GetAwaiter().GetResult()
    $body = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()

    if (-not $response.IsSuccessStatusCode) {
        [pscustomobject]@{
            ok = $false
            provider_id = $ProviderId
            region = $provider.region
            base_url = $provider.base_url
            status = [int]$response.StatusCode
            model_type = $ModelType
            required_model = $RequiredModel
            required_model_available = $false
        } | ConvertTo-Json -Compress
        exit 2
    }

    $json = $body | ConvertFrom-Json
    $modelIds = @($json.data | ForEach-Object { $_.id })
    $requiredAvailable = [string]::IsNullOrWhiteSpace($RequiredModel) -or
        ($modelIds -contains $RequiredModel)

    [pscustomobject]@{
        ok = $requiredAvailable
        provider_id = $ProviderId
        region = $provider.region
        base_url = $provider.base_url
        status = [int]$response.StatusCode
        model_type = $ModelType
        model_count = $modelIds.Count
        required_model = $RequiredModel
        required_model_available = $requiredAvailable
    } | ConvertTo-Json -Compress

    if (-not $requiredAvailable) {
        exit 3
    }
}
finally {
    $client.Dispose()
    $handler.Dispose()
    Remove-Variable key -ErrorAction SilentlyContinue
}
