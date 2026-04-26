# 小红书 — Cookie 注入完整步骤

> 工具：[xiaohongshu-cli (xhs)](https://github.com/jackwener/xiaohongshu-cli) v0.6.4
> 原理：通过逆向 API 调用 + Cookie 认证，**不需要 Docker**
> 触发场景：传奇页游素材调研、UGC 评论挖掘、博主竞品分析

## 安装

```powershell
$env:PIP_INDEX_URL = "https://pypi.tuna.tsinghua.edu.cn/simple"

# 装到 D 盘 pipx
& "D:/python-tools/pipx-host/Scripts/pipx.exe" install xiaohongshu-cli

# 验证
& "D:/pipx/bin/xhs.exe" --version
# xhs, version 0.6.4
```

## Cookie 注入（核心）

xhs-cli 的 cookie 存储路径：`~/.xiaohongshu-cli/cookies.json`

### 步骤 1：先做 Junction 把目录指向 D 盘

```powershell
New-Item -ItemType Directory -Path "D:\xiaohongshu-cli-data" -Force | Out-Null
# 如果 ~/.xiaohongshu-cli 已存在且是空目录，先删
if (Test-Path "$env:USERPROFILE\.xiaohongshu-cli") {
    Remove-Item "$env:USERPROFILE\.xiaohongshu-cli" -Force
}
New-Item -ItemType Junction -Path "$env:USERPROFILE\.xiaohongshu-cli" -Target "D:\xiaohongshu-cli-data"
```

### 步骤 2：用 Cookie-Editor 浏览器扩展导出 Cookie

1. 用浏览器打开 https://www.xiaohongshu.com 登录
2. 装 [Cookie-Editor](https://chromewebstore.google.com/detail/cookie-editor/hlkenndednhfkekhgcdicdfddnkalmdm) Chrome 扩展
3. 点扩展图标 → **Export** → **Netscape** 或 **Header String**（哪个都行）
4. 复制全部内容

### 步骤 3：用 Python 写入 cookies.json（**重要：不能用 PowerShell 写**）

```python
# scripts/inject-xhs-cookies.py 用法：
# python scripts/inject-xhs-cookies.py path/to/cookies.txt
# 或者直接编辑下面的脚本贴入 cookie

import json
import time
from pathlib import Path

cookies = {
    'a1': '<YOUR_A1_COOKIE>',                    # 必填，xhs 验证主 token
    'web_session': '<YOUR_WEB_SESSION>',         # 必填
    'webId': '<YOUR_WEB_ID>',
    'gid': '<YOUR_GID>',
    'xsecappid': 'xhs-pc-web',
    'webBuild': '6.7.4',
    'websectiga': '<YOUR_WEBSECTIGA>',
    'id_token': '<YOUR_ID_TOKEN>',
    'saved_at': time.time()
}

p = Path.home() / '.xiaohongshu-cli' / 'cookies.json'
p.write_text(json.dumps(cookies, indent=2), encoding='utf-8')
print(f'Written: {p}')

# 验证
from xhs_cli.cookies import load_saved_cookies  # 从 xhs venv 跑
saved = load_saved_cookies()
print(f'Loaded: {saved is not None}')
print(f'a1 present: {"a1" in (saved or {})}')
```

### ⚠️ 关键踩坑：PowerShell 写 cookies.json 必带 BOM

PowerShell `Out-File -Encoding utf8` 默认带 **UTF-8 BOM**（字节 `EF BB BF`），xhs-cli 用 `json.loads()` 读会报：

```
json.decoder.JSONDecodeError: Unexpected UTF-8 BOM (decode using utf-8-sig): line 1 column 1 (char 0)
```

**解决**：必须用 Python 写入（Python `write_text` 默认无 BOM）。或者 PowerShell 5.1 用 `[System.IO.File]::WriteAllText()` 显式不带 BOM。

PowerShell 7+ 可以 `Set-Content -Encoding UTF8NoBOM`。

## 实测命令

```bash
export PYTHONIOENCODING=utf-8

# 搜索笔记
"D:/pipx/bin/xhs.exe" search "传奇页游" --json

# 按 sort 类型
"D:/pipx/bin/xhs.exe" search "Big Win" --sort popular --type video

# 读笔记详情（cookie 配置好之后）
"D:/pipx/bin/xhs.exe" read <NOTE_ID>

# 读评论
"D:/pipx/bin/xhs.exe" comments <NOTE_ID>

# 看自己发的笔记
"D:/pipx/bin/xhs.exe" my-notes

# 看推荐 feed
"D:/pipx/bin/xhs.exe" feed
```

## Cookie 失效征兆

- 调用返回 `{"ok": false, "error": {"code": "not_authenticated"}}` 或
- 报 `No 'a1' cookie found`

→ 重新走 Cookie-Editor 导出步骤。一般 cookie 有效期 2-4 周。

## 安全提醒

- xhs cookie 等同登录态，**不要 commit 到 git**
- 推荐用**专用小号**而非主账号（cookie 泄露 = 账号被劫持，且 API 调用可能被检测异常）
- cookies.json 文件权限 600（仅自己可读）

## 实战例子

```bash
# 调研传奇页游用户在小红书的吐槽
"D:/pipx/bin/xhs.exe" search "传奇 氪金" --sort popular --type all --json | \
  jq '.data.items[] | {title: .note_card.display_title, likes: .note_card.interact_info.liked_count}'

# 抓某个博主的最近笔记
"D:/pipx/bin/xhs.exe" search "@user_id_here" --json
```
