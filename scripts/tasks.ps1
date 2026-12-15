param(
    [string]$Task,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
# OpenOCD 的 -c 参数由 Tcl 解析，路径统一用正斜杠。
$workspace = $root.Replace('\', '/')
$configPath = Join-Path $root '.vscode/tasks.json'
$config = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $config.tasks) {
    throw "$configPath 中没有任务。"
}

$byLabel = @{}
foreach ($item in $config.tasks) {
    if ([string]::IsNullOrWhiteSpace($item.label) -or $byLabel.ContainsKey($item.label)) {
        throw "任务名称为空或重复：$($item.label)"
    }
    $byLabel[$item.label] = $item
}

if (-not $Task) {
    for ($i = 0; $i -lt $config.tasks.Count; $i++) {
        Write-Host ('[{0}] {1}' -f ($i + 1), $config.tasks[$i].label)
    }
    $choice = Read-Host '输入任务编号，直接回车退出'
    if ([string]::IsNullOrWhiteSpace($choice)) {
        exit 0
    }
    $number = 0
    if (-not [int]::TryParse($choice, [ref]$number) -or $number -lt 1 -or $number -gt $config.tasks.Count) {
        throw "任务编号无效：$choice"
    }
    $Task = $config.tasks[$number - 1].label
}

# 先解析整条依赖链，避免发现循环或缺失依赖前已执行部分任务。
$state = @{}
function Resolve-TaskOrder([string]$Label) {
    if ($state[$Label] -eq 'visiting') {
        throw "任务存在循环依赖：$Label"
    }
    if ($state[$Label] -eq 'resolved') {
        return
    }
    $entry = $byLabel[$Label]
    if (-not $entry) {
        throw "找不到任务：$Label"
    }
    if ($entry.type -ne 'process' -or [string]::IsNullOrWhiteSpace($entry.command)) {
        throw "仅支持指定了 command 的 process 任务：$Label"
    }

    $state[$Label] = 'visiting'
    foreach ($dependency in $entry.dependsOn) {
        Resolve-TaskOrder $dependency
    }
    $state[$Label] = 'resolved'
    return $entry
}

$plan = @(Resolve-TaskOrder $Task)
foreach ($entry in $plan) {
    $command = $entry.command.Replace('${workspaceFolder}', $workspace)
    $arguments = @(foreach ($argument in $entry.args) {
        $argument.Replace('${workspaceFolder}', $workspace)
    })
    Write-Host "==> $($entry.label)"
    Push-Location -LiteralPath $root
    try {
        if ($entry.options.cwd) {
            Set-Location -LiteralPath $entry.options.cwd.Replace('${workspaceFolder}', $workspace)
        }
        if ($DryRun) {
            # 用引号标明参数边界，尤其是 OpenOCD 的整个 -c 参数。
            $preview = foreach ($token in @($command) + $arguments) {
                "'" + $token.Replace("'", "''") + "'"
            }
            Write-Host "    $PWD> & $preview"
            continue
        }

        # 逐项传参，保留含空格的路径和完整的 OpenOCD 命令串。
        & $command @arguments
        if ($LASTEXITCODE -ne 0) {
            Write-Host "任务失败：$($entry.label)（退出码 $LASTEXITCODE）" -ForegroundColor Red
            exit $LASTEXITCODE
        }
    }
    finally {
        Pop-Location
    }
}
exit 0
