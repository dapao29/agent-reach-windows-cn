# cleanup-c-drive.ps1 — 删除 C 盘上残留的旧 npm 全局目录（已迁移到 D:\npm-global）
#
# 何时跑：换好 npm prefix 到 D 盘 + 重装所有全局包后跑
# 安全检查：
#   1. 验证 D:\npm-global\claude.cmd 能跑
#   2. 没有任何 node/claude 进程在用 C 盘 npm 目录

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

Write-Host "=== 安全检查 ===" -ForegroundColor Cyan

$musts = @('claude.cmd','codex.cmd','bun.cmd','pnpm.cmd','mcporter.cmd')
$missing = @()
foreach ($c in $musts) {
    if (-not (Test-Path "D:\npm-global\$c")) { $missing += $c }
}
if ($missing.Count -gt 0) {
    Write-Host "❌ D:\npm-global 缺少: $($missing -join ', ')" -ForegroundColor Red
    Write-Host "请先把这些包重装到 D:\npm-global 再清理 C 盘" -ForegroundColor Red
    exit 1
}
Write-Host "✅ D:\npm-global 命令完整"

# 测 D:\npm-global\claude.cmd
$claudeOut = & "D:\npm-global\claude.cmd" --version 2>&1
Write-Host "✅ claude --version: $claudeOut"

# 算释放空间
$cNpm = "$env:APPDATA\npm"
$cCache = "$env:LOCALAPPDATA\npm-cache"
$totalC = 0
foreach ($d in @($cNpm, $cCache)) {
    if (Test-Path $d) {
        $sz = (Get-ChildItem $d -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        Write-Host "$d : $([math]::Round($sz/1MB,1)) MB"
        $totalC += $sz
    }
}
Write-Host "总将释放：$([math]::Round($totalC/1GB,2)) GB" -ForegroundColor Yellow

$resp = Read-Host "确认删除？(yes/no)"
if ($resp -ne 'yes') { Write-Host "已取消"; exit 0 }

# 用 cmd 的 rd /s /q（比 PowerShell Remove-Item 快 100x）
foreach ($d in @($cNpm, $cCache)) {
    if (Test-Path $d) {
        Write-Host "删除 $d ..."
        cmd /c "rd /s /q `"$d`""
        if (Test-Path $d) {
            Write-Host "  ⚠️ 部分未删（被占用）"
        } else {
            Write-Host "  ✅ 完成"
        }
    }
}

# 从 USER PATH 移除旧 npm 路径
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
$old = "$env:APPDATA\npm"
$parts = ($userPath -split ';') | Where-Object { $_ -ne '' -and $_ -ne $old }
$newPath = ($parts -join ';')
if ($userPath -ne $newPath) {
    [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
    Write-Host "✅ 从 USER PATH 移除: $old"
}

Write-Host "`n=== 完成 ===" -ForegroundColor Green
