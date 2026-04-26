# Twitter — Windows 半装真相

> 工具：[twitter-cli](https://github.com/public-clis/twitter-cli) v0.8.5
> 状态：**部分功能可用**——feed 能用，search/list 卡 curl_cffi
> 触发场景：量化研究海外 KOL 监控（自己时间线即可）

## 当前 Windows 限制

twitter-cli 用 `curl_cffi` 库模拟 Chrome TLS 指纹来生成 `X-Client-Transaction-Id` header（Twitter 反爬要求）。这个库在 **Windows 上撞 OpenSSL 库冲突**：

```
WARNING twitter_cli.client: Failed to init ClientTransaction: 
Failed to perform, curl: (35) TLS connect error: 
error:00000000:invalid library (0):OPENSSL_internal:invalid library (0)
```

结果：
- ✅ `twitter feed` (你关注人的时间线)
- ✅ `twitter show <ID>` (按 ID 看推文)
- ✅ `twitter like` / `twitter follow` 等基础操作
- ❌ `twitter search` (报 "Query not found" / 404)
- ❌ `twitter list <user>` (同样)

## 安装

```powershell
$env:PIP_INDEX_URL = "https://pypi.tuna.tsinghua.edu.cn/simple"
& "D:/python-tools/pipx-host/Scripts/pipx.exe" install twitter-cli
```

## 配 Cookie + 代理

```powershell
# 必须代理（x.com 国内 403）
setx HTTPS_PROXY "http://127.0.0.1:7890"  # 你的代理端口

# Cookie（从浏览器 Cookie-Editor 导 x.com 的 cookie）
setx TWITTER_AUTH_TOKEN "<YOUR_AUTH_TOKEN>"
setx TWITTER_CT0 "<YOUR_CT0>"

# 同时灌进 agent-reach config（备份）
agent-reach configure twitter-cookies "auth_token=...; ct0=...; ..."
```

## ⚠️ 必须用小号

Twitter 对 CLI/API 调用检测严格——**不要用主账号**。封号风险高。

## 替代方案：Exa 全网搜索

如果你需要 search（找特定话题/人的推文）但搜索功能挂了：

```bash
mcporter call 'exa.web_search_exa(query: "site:x.com 你要搜的关键词", numResults: 10)'
```

Exa 对 Twitter 的索引很全，国内可达，cookie 都不需要。

## 修复尝试（实测无效）

- `pip install --force-reinstall curl_cffi` → 还是同样错
- 升级 twitter-cli 到 PyPI 最新（0.8.5）→ 这就是最新版
- 装 VC++ Redistributable → 没改善

可能解决：
- 用 Conda 装 curl_cffi（带 Conda 自己的 OpenSSL）—— 没试
- 等 twitter-cli 上游修 Windows 兼容 → 关注 GitHub commits

## 实测命令（能用的部分）

```powershell
$env:TWITTER_AUTH_TOKEN = "<YOUR>"
$env:TWITTER_CT0 = "<YOUR>"

# 看时间线
& "D:/pipx/bin/twitter.exe" --compact feed -n 10

# 按 ID 读特定推文
& "D:/pipx/bin/twitter.exe" --compact show <TWEET_ID>

# 看自己的收藏
& "D:/pipx/bin/twitter.exe" --compact bookmarks
```
