[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TemplateRoot,

    [Parameter(Mandatory = $true)]
    [string]$ProjectRoot,

    [Parameter(Mandatory = $true)]
    [string]$ProjectName,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9_-]+$')]
    [string]$WorkflowId,

    [Parameter(Mandatory = $true)]
    [string]$EpisodeOutputName,

    [Parameter(Mandatory = $true)]
    [ValidateRange(1, 1000000)]
    [double]$TotalBudgetCny
)

$ErrorActionPreference = 'Stop'
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$template = (Resolve-Path -LiteralPath $TemplateRoot).Path
$target = [System.IO.Path]::GetFullPath($ProjectRoot)

if (Test-Path -LiteralPath $target) {
    throw "目标目录已存在，初始化脚本拒绝覆盖：$target"
}

$coordinationSource = Join-Path $template '项目协作模板'
$assetSource = Join-Path $template '素材目录模板'
$finalSource = Join-Path $template '成片目录模板'

foreach ($required in @($coordinationSource, $assetSource, $finalSource)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "模板目录缺失：$required"
    }
}

New-Item -ItemType Directory -Path $target | Out-Null
Copy-Item -LiteralPath $coordinationSource -Destination (Join-Path $target '项目协作') -Recurse
Copy-Item -LiteralPath $assetSource -Destination (Join-Path $target '素材') -Recurse
Copy-Item -LiteralPath $finalSource -Destination (Join-Path $target '成片') -Recurse
New-Item -ItemType Directory -Path (Join-Path $target "成片\$EpisodeOutputName") -Force | Out-Null

$projectId = ($WorkflowId -replace '[^A-Za-z0-9]', '_').ToUpperInvariant()
$tokens = [ordered]@{
    '{{PROJECT_ID}}' = $projectId
    '{{PROJECT_NAME}}' = $ProjectName
    '{{WORKFLOW_ID}}' = $WorkflowId
    '{{EPISODE_OUTPUT_NAME}}' = $EpisodeOutputName
    '{{PROJECT_ROOT}}' = $target
}

$textExtensions = @('.md', '.json', '.ps1', '.txt', '.toml')
Get-ChildItem -LiteralPath $target -Recurse -File | Where-Object {
    $_.Extension -in $textExtensions
} | ForEach-Object {
    $content = [System.IO.File]::ReadAllText($_.FullName, [System.Text.Encoding]::UTF8)
    foreach ($entry in $tokens.GetEnumerator()) {
        $replacement = [string]$entry.Value
        if ($_.Extension -eq '.json') {
            $replacement = $replacement.Replace('\', '\\').Replace('"', '\"')
        }
        $content = $content.Replace($entry.Key, $replacement)
    }
    [System.IO.File]::WriteAllText($_.FullName, $content, $utf8NoBom)
}

$controlRoot = Join-Path $target '项目协作\00_总控'
$stateTemplate = Join-Path $controlRoot '协同状态_唯一真源.template.json'
$routeTemplate = Join-Path $controlRoot '协同路由_机器表.template.json'
$referenceTemplate = Join-Path $controlRoot '人设参考图manifest.template.json'

$statePath = Join-Path $controlRoot '协同状态_唯一真源.json'
$routePath = Join-Path $controlRoot '协同路由_机器表.json'
$referencePath = Join-Path $controlRoot '人设参考图manifest.json'

Move-Item -LiteralPath $stateTemplate -Destination $statePath
Move-Item -LiteralPath $routeTemplate -Destination $routePath
Move-Item -LiteralPath $referenceTemplate -Destination $referencePath

$state = [System.IO.File]::ReadAllText($statePath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
$state.updated_at = (Get-Date).ToString('o')
$state.api_policy.total_budget_cny = [math]::Round($TotalBudgetCny, 2)
$state.api_policy.spent_cny = 0.0
$state.api_policy.remaining_cny = [math]::Round($TotalBudgetCny, 2)
$state.api_policy.central_reserve_cny = [math]::Round($TotalBudgetCny * 0.08, 2)
$state.api_policy.role_limits.'03_分镜AI'.budget_cny = [math]::Round($TotalBudgetCny * 0.02, 2)
$state.api_policy.role_limits.'05_角色场景定稿AI'.budget_cny = [math]::Round($TotalBudgetCny * 0.08, 2)
$state.api_policy.role_limits.'07_视频生成执行AI'.budget_cny = [math]::Round($TotalBudgetCny * 0.80, 2)
$state.api_policy.role_limits.'09_声音音效AI'.budget_cny = [math]::Round($TotalBudgetCny * 0.02, 2)
[System.IO.File]::WriteAllText($statePath, ($state | ConvertTo-Json -Depth 20), $utf8NoBom)

$configTemplate = Join-Path $template '配置示例\project_config.example.json'
$configPath = Join-Path $controlRoot '项目配置.json'
$configText = [System.IO.File]::ReadAllText($configTemplate, [System.Text.Encoding]::UTF8)
foreach ($entry in $tokens.GetEnumerator()) {
    $replacement = ([string]$entry.Value).Replace('\', '\\').Replace('"', '\"')
    $configText = $configText.Replace($entry.Key, $replacement)
}
$config = $configText | ConvertFrom-Json
$config.budget.total_budget_cny = [math]::Round($TotalBudgetCny, 2)
[System.IO.File]::WriteAllText($configPath, ($config | ConvertTo-Json -Depth 20), $utf8NoBom)

New-Item -ItemType File -Path (Join-Path $controlRoot "协同事件账本_$WorkflowId.jsonl") | Out-Null
New-Item -ItemType File -Path (Join-Path $controlRoot "API调用账本_$WorkflowId.jsonl") | Out-Null

$automationConfig = [ordered]@{
    schema_version = '1.0'
    project_name = $ProjectName
    project_root = $target
    controller = [ordered]@{ automation_id = $null; target_thread_id = $null }
    roles = @(
        '01_导演AI','02_编剧AI','03_分镜AI','04_视觉执行导演AI','05_角色场景定稿AI',
        '06_镜头提示词AI','07_视频生成执行AI','08_场记质检AI','09_声音音效AI','10_剪辑AI'
    ) | ForEach-Object { [ordered]@{ role = $_; automation_id = $null; target_thread_id = $null } }
    note = '线程ID和自动化ID必须由接收方在Codex Desktop中重新配置；初始全部PAUSED。'
}
[System.IO.File]::WriteAllText(
    (Join-Path $target '自动化配置待填写.json'),
    ($automationConfig | ConvertTo-Json -Depth 10),
    $utf8NoBom
)

$startReadme = @"
# $ProjectName 启动清单

- 工作流：$WorkflowId
- 当前状态：awaiting_user_start
- 总预算：$TotalBudgetCny 元
- API：disabled
- 角色heartbeat：全部PAUSED

启动前放入故事文档、人设参考、服务商/模型/单价配置，并完成三个用户质量闸门说明。用户明确发出“开启项目”后，才允许总控推进到E01-S01。
"@
[System.IO.File]::WriteAllText((Join-Path $target 'README_项目启动.md'), $startReadme, $utf8NoBom)

[pscustomobject]@{
    ok = $true
    project_root = $target
    project_name = $ProjectName
    workflow_id = $WorkflowId
    total_budget_cny = $TotalBudgetCny
    state = $statePath
    api_mode = 'disabled'
    status = 'awaiting_user_start'
} | ConvertTo-Json -Depth 5
