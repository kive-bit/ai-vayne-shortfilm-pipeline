[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProjectRoot
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $ProjectRoot).Path
$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]

$requiredDirectories = @(
    '项目协作\00_总控',
    '项目协作\01_导演AI',
    '项目协作\02_编剧AI',
    '项目协作\03_分镜AI',
    '项目协作\04_视觉执行导演AI',
    '项目协作\05_角色场景定稿AI',
    '项目协作\06_镜头提示词AI',
    '项目协作\07_视频生成执行AI',
    '项目协作\08_场记质检AI',
    '项目协作\09_声音音效AI',
    '项目协作\10_剪辑AI',
    '素材',
    '成片'
)

foreach ($relative in $requiredDirectories) {
    if (-not (Test-Path -LiteralPath (Join-Path $root $relative))) {
        $errors.Add("目录缺失：$relative")
    }
}

$statePath = Join-Path $root '项目协作\00_总控\协同状态_唯一真源.json'
$routePath = Join-Path $root '项目协作\00_总控\协同路由_机器表.json'
$configPath = Join-Path $root '项目协作\00_总控\项目配置.json'

$state = $null
foreach ($path in @($statePath, $routePath, $configPath)) {
    if (-not (Test-Path -LiteralPath $path)) {
        $errors.Add("文件缺失：$path")
        continue
    }
    try {
        $parsed = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
        if ($path -eq $statePath) { $state = $parsed }
    } catch {
        $errors.Add("JSON不可解析：$path")
    }
}

if ($null -ne $state) {
    $taskIds = @($state.workflow.stage_route | ForEach-Object { $_.task_id })
    $stageIds = @($state.workflow.stage_route | ForEach-Object { $_.stage_id })
    if (($taskIds | Sort-Object -Unique).Count -ne $taskIds.Count) {
        $errors.Add('stage_route中task_id不唯一')
    }
    if (($stageIds | Sort-Object -Unique).Count -ne $stageIds.Count) {
        $errors.Add('stage_route中stage_id不唯一')
    }

    $roleBudget = 0.0
    foreach ($property in $state.api_policy.role_limits.psobject.Properties) {
        $roleBudget += [double]$property.Value.budget_cny
    }
    $allocated = $roleBudget + [double]$state.api_policy.central_reserve_cny
    if ($allocated -gt ([double]$state.api_policy.total_budget_cny + 0.01)) {
        $errors.Add("岗位预算与机动额度合计超过总预算：$allocated")
    }
    if ($state.api_policy.mode -ne 'disabled' -and $state.workflow.status -eq 'awaiting_user_start') {
        $errors.Add('等待启动状态下API必须为disabled')
    }
}

$roles = @(
    '01_导演AI','02_编剧AI','03_分镜AI','04_视觉执行导演AI','05_角色场景定稿AI',
    '06_镜头提示词AI','07_视频生成执行AI','08_场记质检AI','09_声音音效AI','10_剪辑AI'
)
foreach ($role in $roles) {
    $roleRoot = Join-Path $root "项目协作\$role"
    if (-not (Test-Path -LiteralPath (Join-Path $roleRoot '角色职责卡.md'))) {
        $errors.Add("职责卡缺失：$role")
    }
    if (-not (Get-ChildItem -LiteralPath $roleRoot -File -Filter 'INBOX_README*.md' -ErrorAction SilentlyContinue)) {
        $errors.Add("收信规则缺失：$role")
    }
}

$textExtensions = @('.md', '.json', '.jsonl', '.ps1', '.txt', '.toml', '.ass', '.srt')
$secretPattern = 'sk-[A-Za-z0-9_-]{20,}'
$placeholderPattern = '\{\{(PROJECT_NAME|PROJECT_ROOT|WORKFLOW_ID|PROJECT_ID|EPISODE_OUTPUT_NAME)\}\}'

Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object {
    $_.Extension -in $textExtensions -and $_.Length -lt 20MB
} | ForEach-Object {
    $content = [System.IO.File]::ReadAllText($_.FullName, [System.Text.Encoding]::UTF8)
    if ($content -match $secretPattern) {
        $errors.Add("疑似明文密钥：$($_.FullName)")
    }
    if ($content -match $placeholderPattern) {
        $warnings.Add("仍有模板占位符：$($_.FullName)")
    }
}

$result = [ordered]@{
    ok = ($errors.Count -eq 0)
    project_root = $root
    errors = @($errors)
    warnings = @($warnings)
}
$result | ConvertTo-Json -Depth 6

if ($errors.Count -gt 0) { exit 1 }
