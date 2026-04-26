# C 盘解放 + D 盘工具链建设

> 适用对象：Windows C 盘紧张（< 20GB 可用），希望把所有 Python/Node 工具落到 D 盘

## 触发条件

满足任一即应执行：
- C 盘可用空间 < 20 GB
- 即将装 pipx / npm 全局工具（claude-code、codex、agent-reach 等）
- 准备克隆大型 MCP 仓库 / Docker 镜像 / Playwright 浏览器
- 多人共用机器或希望 dev 环境可整盘备份/迁移

## 核心思路

**不删文件，改默认路径。**

C 盘满时第一反应往往是"清理"——但真正的元凶不是历史垃圾，而是**未来还会一直往 C 盘写的工具**。把它们的"默认输出目录"改到 D 盘，C 盘就永远不会再涨。

## 三个并行通道

### 通道 1: pip / pipx (Python 工具链)

```powershell
# 用全局 Python 创建专门的 pipx 宿主 venv（不要用任何项目 venv 的 python）
$py313 = "C:\Users\<USER>\AppData\Local\Programs\Python\Python313\python.exe"
& $py313 -m venv "D:\python-tools\pipx-host"

# 在该 venv 里装 pipx（清华源避开 PyPI 直连超时）
& "D:\python-tools\pipx-host\Scripts\python.exe" -m pip install --upgrade pip pipx `
  -i "https://pypi.tuna.tsinghua.edu.cn/simple" `
  --cache-dir "D:\pip-cache"

# 永久环境变量（写入用户级注册表）
setx PIPX_HOME "D:\pipx"
setx PIPX_BIN_DIR "D:\pipx\bin"
setx PIP_CACHE_DIR "D:\pip-cache"
```

**关键点：**
- `pip install --user pipx` 会把 pipx 包文件写到 `%APPDATA%\Python`（C 盘），**避免使用**
- `PIPX_HOME` 控制所有 pipx 装的工具落盘位置，是关键环境变量
- 国内网络必须用清华源，pypi.org 直连有 SSL 重置概率

### 通道 2: npm 全局包

```powershell
# 改 npm 配置（写入 ~/.npmrc）
npm config set prefix "D:\npm-global"
npm config set cache "D:\npm-cache"

# 把 D:\npm-global 加到 USER PATH 最前面
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
$parts = ($userPath -split ';') | Where-Object { $_ -ne '' -and $_ -ne 'D:\npm-global' }
$parts = @('D:\npm-global') + $parts
[Environment]::SetEnvironmentVariable('Path', ($parts -join ';'), 'User')

# 用 npmmirror 重装现有全局包（避开 npmjs.org 国内不稳）
$packages = @('@anthropic-ai/claude-code','@openai/codex','agent-browser','bun','ccusage','docx','pnpm','mcporter')
foreach ($p in $packages) {
    npm install -g $p --registry https://registry.npmmirror.com
}
```

**关键点：**
- 改了 prefix 后**不需要**先卸载旧包——直接 `npm install -g <name>` 装到新位置
- 旧 C 盘 `~/AppData/Roaming/npm` 会暂留（claude.exe 在跑被占用）
- 写一个延迟清理脚本，下次重启 Claude Code 后跑一次（见 [scripts/cleanup-c-drive.ps1](../scripts/cleanup-c-drive.ps1)）
- npmmirror 比 npmjs.org 在国内快 5-10 倍，几乎没有失败

### 通道 3: 应用配置目录（用 Junction 透明重定向）

很多工具硬编码用 `~/.app-name/` 作为配置目录（如 agent-reach 的 `~/.agent-reach/`、xhs-cli 的 `~/.xiaohongshu-cli/`），无法通过环境变量改。

**用 NTFS Junction 做透明软链**（不需要管理员权限，对应用完全透明）：

```powershell
# 先把目标位置建好
New-Item -ItemType Directory -Path "D:\agent-reach-data" -Force | Out-Null

# 创建 Junction（注意：用 Junction 而不是 SymbolicLink，前者不需要管理员）
New-Item -ItemType Junction -Path "$env:USERPROFILE\.agent-reach" -Target "D:\agent-reach-data"
```

应用以为自己在写 `C:\Users\<name>\.agent-reach`，实际写到 `D:\agent-reach-data`。

**适用场景：**
- agent-reach（克隆 MCP 仓库到 ~/.agent-reach/tools/）
- xhs-cli（cookies 在 ~/.xiaohongshu-cli/cookies.json）
- huggingface 模型缓存（~/.cache/huggingface）
- 任何用 `~/.config-dir/` 的工具

**前置条件**：目标 junction 路径**不能已存在**，否则要先备份+删除再建。

## 关键踩坑

### 1. setx 在长会话进程中不生效

`setx` 写入的是用户级**注册表**，新启动的进程才会读到。但 Claude Code、IDE 等长会话工具的子进程**继承的是父进程启动时的环境**——父进程没重启，setx 写入的值在当前会话里读不到。

```powershell
# 这个返回空：
$env:PIPX_HOME

# 这个能读到（直接从注册表查）：
[System.Environment]::GetEnvironmentVariable('PIPX_HOME','User')
```

**解决**：当前会话执行 setx 后，要让它立刻生效，必须手动注入到当前 shell：
```powershell
$env:PIPX_HOME = "D:\pipx"
$env:Path = "D:\npm-global;D:\pipx\bin;$env:Path"
```

下次重启 Claude Code 后所有子进程自动继承，不需要手动注入。

### 2. claude.exe 占用导致旧 npm 目录无法立即删除

`@anthropic-ai/claude-code-win32-x64\bin\claude.exe` 在 Claude Code 运行时被锁，整个 `~/AppData/Roaming/npm` 目录无法清空。

**解决方案**：分两阶段
1. **当前会话**：改 npm prefix 到 D 盘 → 重装所有全局包到 D 盘（旧文件继续留在 C 盘）
2. **延迟清理脚本**：下次重启 Claude Code 后用户主动跑一次，删除 C 盘旧 npm 目录

### 3. PowerShell Remove-Item 在大量小文件上卡死，bash rm -rf 秒杀

实测 1579 个 npm 全局包小文件（共 1090 MB）：

| 工具 | 耗时 | 备注 |
|---|---|---|
| `Remove-Item -Recurse -Force` | **30+ 分钟未完成（强制 kill）** | 每删一个文件都走 PowerShell 对象管道 |
| `rm -rf` (Git Bash) | **0.442 秒** | 调用 Win32 API 批量删 |
| `rd /s /q` (cmd.exe) | 同 rm -rf 量级 | 原生 Windows 命令 |

**结论**：在 Windows 上删大量小文件时，**永远不要用 PowerShell Remove-Item**，改用：
```bash
# Git Bash
rm -rf "C:/path/with/many/files"

# 或在 PowerShell 里调用 cmd
cmd /c "rd /s /q C:\path\with\many\files"
```

**症状识别**：如果 PowerShell 后台任务卡住没输出超过 5 分钟、且确认是文件删除操作，立刻 kill 改用 rm -rf。不要等。

## 验收清单

执行完后这些路径应该全部在 D 盘：

```powershell
# Python 工具链
"D:\python-tools\pipx-host\Scripts\pipx.exe"  # pipx 自身
"D:\pipx\venvs\<tool-name>"                    # pipx 装的工具
"D:\pip-cache\"                                # pip 缓存

# npm 工具链
"D:\npm-global\<tool>.cmd"                     # 全局 shim
"D:\npm-cache\"                                # npm 缓存
npm config get prefix  # → D:\npm-global

# 应用配置（Junction）
"$env:USERPROFILE\.agent-reach"  # ↗ junction → D:\agent-reach-data
```

C 盘不应该再有 npm 全局包、pipx 包、agent-reach 工具数据。

## 性能数据（实测 2026-04-26）

| 操作 | 耗时 |
|---|---|
| 装 pipx 本身（D 盘 venv，清华源） | 12 秒 |
| 装 agent-reach（pipx + 清华源） | 30 秒 |
| 重装 7 个 npm 全局包到 D 盘 | 95 分钟（codex 35 min + bun 29 min 是大头）|
| 装 mcporter | 3 分钟 |
| **总计 C 盘空间释放** | **~5.2 GB**（pip cache 0.95 + Temp 残留 4.25）|
| **D 盘新增占用** | **~1.13 GB**（npm-global，含 bun.exe / claude-code-win32-x64 二进制）|
