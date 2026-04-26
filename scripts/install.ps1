# install.ps1 — agent-reach Windows 中国一键安装脚本
#
# 跑这个之前请确认：
#   1. Windows 10/11
#   2. Python 3.10+ 已装（推荐 Python 3.13）
#   3. Node.js 已装（npm 工具用）
#   4. D 盘至少 5GB 可用空间
#
# 用法：
#   powershell -ExecutionPolicy Bypass -File scripts/install.ps1
#
# 安全模式（dry-run 不实际改变）：
#   powershell -ExecutionPolicy Bypass -File scripts/install.ps1 -DryRun

param(
    [switch]$DryRun = $false
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

function Run-Cmd($desc, $script) {
    Write-Host ""
    Write-Host "==> $desc" -ForegroundColor Cyan
    if ($DryRun) {
        Write-Host "[dry-run] would execute:" -ForegroundColor Yellow
        Write-Host $script
    } else {
        & $script
    }
}

Write-Host "================================================" -ForegroundColor Green
Write-Host " Agent Reach Windows 中国一键安装" -ForegroundColor Green
Write-Host " 模式: $(if ($DryRun) {'DRY-RUN (不实际改变)'} else {'真实安装'})" -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Green

# === Step 1: 找全局 Python 3.13 ===
Run-Cmd "Step 1: 检测全局 Python" {
    $python313 = "$env:LOCALAPPDATA\Programs\Python\Python313\python.exe"
    if (-not (Test-Path $python313)) {
        Write-Host "❌ Python 3.13 没找到 ($python313)" -ForegroundColor Red
        Write-Host "请先安装 Python 3.13: https://www.python.org/downloads/" -ForegroundColor Yellow
        exit 1
    }
    Write-Host "✅ Python: $python313"
    $script:PYTHON_EXE = $python313
}

# === Step 2: 创建 D 盘工具目录 ===
Run-Cmd "Step 2: 创建 D 盘目录" {
    @('D:\python-tools', 'D:\pipx', 'D:\pipx\bin', 'D:\pip-cache', 'D:\npm-global', 'D:\npm-cache', 'D:\agent-reach-data', 'D:\xiaohongshu-cli-data', 'D:\config') | ForEach-Object {
        if (-not (Test-Path $_)) {
            New-Item -ItemType Directory -Path $_ -Force | Out-Null
            Write-Host "  创建: $_"
        }
    }
}

# === Step 3: 设置环境变量 ===
Run-Cmd "Step 3: 设置永久环境变量" {
    setx PIPX_HOME "D:\pipx" | Out-Null
    setx PIPX_BIN_DIR "D:\pipx\bin" | Out-Null
    setx PIP_CACHE_DIR "D:\pip-cache" | Out-Null
    setx PIP_INDEX_URL "https://pypi.tuna.tsinghua.edu.cn/simple" | Out-Null
    Write-Host "  PIPX_HOME = D:\pipx"
    Write-Host "  PIP_INDEX_URL = 清华源"

    # 当前会话也注入
    $env:PIPX_HOME = "D:\pipx"
    $env:PIPX_BIN_DIR = "D:\pipx\bin"
    $env:PIP_CACHE_DIR = "D:\pip-cache"
    $env:PIP_INDEX_URL = "https://pypi.tuna.tsinghua.edu.cn/simple"
}

# === Step 4: 装 pipx 到 D 盘 venv ===
Run-Cmd "Step 4: 装 pipx 到 D:\python-tools\pipx-host" {
    if (-not (Test-Path "D:\python-tools\pipx-host\Scripts\pipx.exe")) {
        & $script:PYTHON_EXE -m venv "D:\python-tools\pipx-host"
        & "D:\python-tools\pipx-host\Scripts\python.exe" -m pip install --upgrade pip pipx `
            -i "https://pypi.tuna.tsinghua.edu.cn/simple" --cache-dir "D:\pip-cache"
    } else {
        Write-Host "  pipx 已装在 D:\python-tools\pipx-host"
    }
    $script:PIPX = "D:\python-tools\pipx-host\Scripts\pipx.exe"
}

# === Step 5: npm 配置改 D 盘 ===
Run-Cmd "Step 5: npm 配置 → D 盘" {
    npm config set prefix "D:\npm-global" 2>&1 | Out-Null
    npm config set cache "D:\npm-cache" 2>&1 | Out-Null
    npm config set registry https://registry.npmmirror.com 2>&1 | Out-Null
    Write-Host "  npm prefix = D:\npm-global"
    Write-Host "  npm registry = npmmirror.com"

    # 加 PATH
    $userPath = [Environment]::GetEnvironmentVariable('Path','User')
    if ($userPath -notlike "*D:\npm-global*") {
        $newPath = "D:\npm-global;D:\pipx\bin;$userPath"
        [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
        Write-Host "  USER PATH 已加 D:\npm-global 和 D:\pipx\bin"
    }
    $env:Path = "D:\npm-global;D:\pipx\bin;$env:Path"
}

# === Step 6: 装 mcporter ===
Run-Cmd "Step 6: 装 mcporter（npm 包）" {
    if (-not (Test-Path "D:\npm-global\mcporter.cmd")) {
        npm install -g mcporter --registry https://registry.npmmirror.com 2>&1 | Select-Object -Last 3
    } else {
        Write-Host "  mcporter 已装"
    }
}

# === Step 7: 装 agent-reach ===
Run-Cmd "Step 7: 装 agent-reach（pipx）" {
    if (-not (Test-Path "D:\pipx\bin\agent-reach.exe")) {
        & $script:PIPX install "https://github.com/Panniantong/agent-reach/archive/main.zip"
    } else {
        Write-Host "  agent-reach 已装"
    }
}

# === Step 8: Junction 重定向 agent-reach 配置目录 ===
Run-Cmd "Step 8: Junction ~/.agent-reach → D:\agent-reach-data" {
    $arPath = "$env:USERPROFILE\.agent-reach"
    if (Test-Path $arPath) {
        $item = Get-Item $arPath -Force
        if ($item.LinkType -ne 'Junction') {
            Write-Host "  $arPath 已存在但不是 Junction，跳过（可能含数据，请手动处理）" -ForegroundColor Yellow
        } else {
            Write-Host "  Junction 已存在 → $($item.Target)"
        }
    } else {
        New-Item -ItemType Junction -Path $arPath -Target "D:\agent-reach-data" | Out-Null
        Write-Host "  Junction 已建"
    }
}

# === Step 9: agent-reach install ===
Run-Cmd "Step 9: 跑 agent-reach install --env=auto" {
    & "D:\pipx\bin\agent-reach.exe" install --env=auto 2>&1 | Select-Object -Last 10
}

# === Step 10: 配 Exa 搜索 ===
Run-Cmd "Step 10: 配 Exa MCP（全网搜索）" {
    & "D:\npm-global\mcporter.cmd" config add exa "https://mcp.exa.ai/mcp" 2>&1 | Select-Object -Last 3
}

Write-Host ""
Write-Host "================================================" -ForegroundColor Green
Write-Host " 安装完成！" -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Green
Write-Host ""
Write-Host "下一步："
Write-Host "  1. agent-reach doctor   # 看所有渠道状态"
Write-Host "  2. 装可选渠道（小红书 / 雪球 / 抖音 / 小宇宙 / Twitter）："
Write-Host "     看 docs/03-platforms/<平台>.md 里的 Cookie 注入步骤"
Write-Host "  3. 重启 Claude Code 让所有环境变量自动继承"
