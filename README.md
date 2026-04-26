# Agent Reach Windows · 中国实战 SOP

> 给 [Agent Reach](https://github.com/Panniantong/Agent-Reach) 在**国内 Windows** 环境下踩平所有坑的完整安装手册 + 实战经验。
>
> Agent Reach 是 [@Panniantong](https://github.com/Panniantong) 做的 AI Agent 全互联网抓取脚手架，本仓库**不重写它**，只是把**国内 Windows 用户**遇到的所有问题（C 盘满、镜像源、Cookie 注入、curl_cffi 兼容、PowerShell BOM、setx 不继承...）整理成可复用方案。

---

## 这个仓库解决的问题

如果你用 Windows 在国内跑 Agent Reach，会撞这些坑（按惨烈程度）：

| 问题 | 影响 |
|---|---|
| `pip install git+https://...` 走 git 协议**国内 120s 超时** | 装不上 mcp-server-weibo 等 |
| C 盘装到 92% 满 | pipx/npm 全局包再装就崩 |
| `setx` 写注册表后**当前 Claude Code 进程读不到** | 配完看起来没生效 |
| PowerShell `Out-File -Encoding utf8` 加 **UTF-8 BOM** | xhs-cli 读 cookies.json 直接 `JSONDecodeError` |
| PowerShell `Remove-Item` 删 1500 个小文件**卡 30 分钟** | bash `rm -rf` 0.5 秒搞定 |
| `agent-reach configure --from-browser chrome` 报 "requires admin" | DPAPI 加密 + Chrome 在跑 |
| `curl_cffi` 在 Windows 撞 OpenSSL 库冲突 | twitter-cli 的 search/list 半残 |
| `douyin-mcp-server` 1.2.1 锁阿里云付费 ASR | 1.0.1 才有 SiliconFlow 免费档位 |
| 国内直连 PyPI/GitHub raw/Twitter API 频繁 SSL 重置 | 必须配镜像源 + 代理 |

本仓库给你**全部解决方案**——不是抽象建议，是真实跑通过的命令。

---

## 实测可用的渠道矩阵（2026-04 验证）

| 平台 | 状态 | 调用方式 | 国内代理需求 |
|---|---|---|---|
| GitHub | ✅ 完美 | `gh search repos` | 不需要（gh CLI 自带处理）|
| Web (Jina Reader) | ✅ 完美 | `curl https://r.jina.ai/<URL>` | 不需要 |
| Exa 全网搜索 | ✅ 完美 | `mcporter call 'exa.web_search_exa(...)'` | 不需要（Exa MCP 走 https）|
| 微信公众号 | ✅ 完美 | 走 Exa（搜 `site:mp.weixin.qq.com`）| 不需要 |
| RSS | ✅ 完美 | `feedparser` | 不需要 |
| B 站视频 | ✅ 完美 | `yt-dlp` | 不需要 |
| 小宇宙播客 | ✅ 完美 | agent-reach Python + Groq Key | 需要（Groq 海外）|
| 小红书 | ✅ 完美 | `xhs.exe` + Cookie 注入 | 不需要 |
| 雪球 | ✅ 完美 | agent-reach Python 直调 | 不需要 |
| 抖音 | ✅ 完美 | mcporter + douyin-mcp 1.0.1 + SiliconFlow/Groq ASR | 不需要 |
| Twitter | ⚠️ 半装 | `twitter feed` 能用，`search/list` 卡 curl_cffi | 需要 |
| YouTube | ✅ 完美（带代理） | `yt-dlp` | 需要 |
| 微博 | ⏸ 跳过 | fastmcp 装包国内卡循环 | 留作后期 |
| V2EX | ❌ 不通 | SSL 阻断 | 需要代理（我没装）|
| Reddit | 🟡 没装 | 单独 `pipx install rdt-cli` | 需要 |
| LinkedIn | ⏭ 不装 | （本仓库主作者用不到）| - |

---

## 快速开始（一键安装）

> **前置**：Windows 10/11 + Python 3.10+ + Node.js（可选，npm 工具用）+ 至少 5GB D 盘空间

```powershell
# 1. clone 这个仓库
git clone https://github.com/dapao29/agent-reach-windows-cn.git
cd agent-reach-windows-cn

# 2. 跑一键安装（会安装 pipx、Agent Reach、所有零配置渠道）
powershell -ExecutionPolicy Bypass -File scripts/install.ps1

# 3. 验证
agent-reach doctor
```

要装需要 Cookie 的平台（小红书/雪球/Twitter），看 `docs/03-platforms/<平台>.md` 里的 Cookie 注入步骤。

---

## 文档导航

按你的需要读：

- 📁 [01-c-drive-setup.md](docs/01-c-drive-setup.md) — **C 盘解放 + D 盘工具链布局**（pipx/npm/Junction）
- 🌐 [02-mirror-sources.md](docs/02-mirror-sources.md) — 国内镜像源选型表（清华/npmmirror/ghproxy）
- 🛠️ [04-troubleshooting.md](docs/04-troubleshooting.md) — 所有踩坑（PowerShell BOM、curl_cffi、setx、git timeout）
- 📚 平台专题：
  - [小红书](docs/03-platforms/xiaohongshu.md) — Cookie 注入 + cookies.json BOM 踩坑
  - [雪球](docs/03-platforms/xueqiu.md) — Python 直调（没有 mcporter 接口）
  - [抖音](docs/03-platforms/douyin.md) — 1.0.1 sweet spot + 双 ASR 后端切换
  - [小宇宙](docs/03-platforms/xiaoyuzhou.md) — Groq Whisper 配置
  - [Twitter](docs/03-platforms/twitter.md) — Windows curl_cffi 半装真相

---

## 致谢 🙏

感谢 [@Panniantong](https://github.com/Panniantong) 做的 [Agent Reach](https://github.com/Panniantong/Agent-Reach) — 一个把 AI Agent 互联网能力化简为一句话的脚手架。

本仓库不重写它，只是把"在国内 Windows 上让它彻底跑通"这件事做完整。

---

## License

MIT — 跟原项目一致。
