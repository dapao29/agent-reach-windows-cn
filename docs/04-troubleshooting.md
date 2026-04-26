# 故障排查总集

> 本次安装中实际遇到的所有坑 + 解决方案。按问题症状索引。

## 1. PowerShell `Out-File -Encoding utf8` 加 BOM

**症状**：写完 cookies.json，应用读时报 `JSONDecodeError: Unexpected UTF-8 BOM`

**原因**：Windows PowerShell 5.1 的 utf8 默认含 BOM (0xEF 0xBB 0xBF)

**解决**：用 Python 写文件，或 PowerShell 7+ 用 `Set-Content -Encoding UTF8NoBOM`

```python
# Python 默认无 BOM
Path("cookies.json").write_text(json.dumps(data), encoding='utf-8')
```

## 2. PowerShell `Remove-Item` 删大量小文件卡死

**症状**：PowerShell 后台任务删 1000+ 小文件，卡 30+ 分钟无反应

**原因**：Remove-Item 走 PowerShell 对象管道，每个文件都有开销

**解决**：用 Git Bash 的 `rm -rf` 或 cmd 的 `rd /s /q`

```bash
rm -rf "C:/path/with/many/files"  # 0.5 秒
# 或
cmd /c "rd /s /q C:\path\with\many\files"
```

## 3. setx 写完当前会话读不到

**症状**：`setx PIPX_HOME "D:\pipx"` 后 `$env:PIPX_HOME` 还是空

**原因**：setx 写入用户级注册表，**只有新启动的进程**才继承

**解决**：当前会话手动注入

```powershell
$env:PIPX_HOME = "D:\pipx"
```

或者关掉重开 PowerShell/Claude Code。

## 4. `pip install git+https://...` 国内 120 秒超时

**症状**：装 mcp-server-weibo 等 git+ 协议包，120 秒后报 timeout

**原因**：git smart protocol 国内 ISP 不友好

**解决**：改用 GitHub archive zip

```bash
# 不要这样：
pip install git+https://github.com/user/repo.git

# 改这样：
curl -L -o /tmp/repo.zip https://github.com/user/repo/archive/refs/heads/main.zip
pip install /tmp/repo.zip --index-url https://pypi.tuna.tsinghua.edu.cn/simple
```

## 5. fastmcp 装不上（pip 解析依赖卡死）

**症状**：装 mcp-server-weibo 时 pip 在解析 fastmcp 依赖卡 5+ 分钟

**原因**：fastmcp 依赖树大（pydantic + starlette + uvicorn + websockets），加上 PIP 默认源国内不稳

**解决方案**（按尝试顺序）：
1. 设 `PIP_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple`
2. 用 `pipx install --pip-args="--index-url ..."`
3. 还不行就**跳过这个渠道**——微博等不是核心，留作后期

## 6. agent-reach `--from-browser chrome` 报 "requires admin"

**症状**：`agent-reach configure --from-browser chrome` 提取失败

**原因**：Chrome 在跑（cookie DB 锁住）+ DPAPI 加密需特定权限

**解决**：跳过这条路，**直接用 Cookie-Editor 浏览器扩展手动导**

```
1. 浏览器登录目标平台（小红书/雪球/Twitter）
2. 装 Cookie-Editor 扩展
3. 在目标网站点扩展 → Export → Header String
4. 复制粘给 Claude Code
5. Claude 用 agent-reach configure xxx-cookies "..." 注入
```

## 7. xhs cookie 在 ~/.xiaohongshu-cli/cookies.json 默认 C 盘

**症状**：xhs-cli 把 cookies.json 写到 `C:\Users\<USER>\.xiaohongshu-cli\`

**原因**：xhs 用 `Path.home()` 硬编码，无法通过环境变量改

**解决**：Junction 重定向（不需要管理员）

```powershell
New-Item -ItemType Directory -Path "D:\xiaohongshu-cli-data" -Force
Remove-Item "$env:USERPROFILE\.xiaohongshu-cli" -Force  # 必须先清掉
New-Item -ItemType Junction -Path "$env:USERPROFILE\.xiaohongshu-cli" -Target "D:\xiaohongshu-cli-data"
```

## 8. curl_cffi 在 Windows OpenSSL 冲突

**症状**：twitter-cli search/list 报 `OPENSSL_internal:invalid library (0)`

**原因**：curl_cffi 用的 OpenSSL 跟系统库冲突（疑似 Git for Windows 自带的 OpenSSL）

**解决**：暂时无解。**接受 twitter-cli 半装状态**——feed 能用，search 用 Exa 全网搜替代

```bash
mcporter call 'exa.web_search_exa(query: "site:x.com 关键词")'
```

## 9. mcporter list 显示死配置

**症状**：`mcporter config list` 列出 weibo 但 .exe 不存在

**原因**：之前 agent-reach install 失败但 mcporter 留了死配置

**解决**：

```bash
mcporter config remove weibo
```

## 10. agent-reach 的 RSS 用全局 python 报 ModuleNotFoundError

**症状**：`python -c "import feedparser"` 在全局 Python 里失败

**原因**：feedparser 装在 agent-reach 的 venv 里（D:/pipx/venvs/agent-reach），不是全局

**解决**：用 agent-reach venv 的 Python

```bash
"D:/pipx/venvs/agent-reach/Scripts/python.exe" -c "import feedparser; ..."
```

或者给 agent-reach venv 装额外依赖：

```bash
"D:/pipx/venvs/agent-reach/Scripts/python.exe" -m pip install <pkg> \
  --index-url https://pypi.tuna.tsinghua.edu.cn/simple
```
