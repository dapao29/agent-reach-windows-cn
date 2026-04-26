# 抖音 — 1.0.1 sweet spot + 双 ASR 后端切换

> 工具：[douyin-mcp-server](https://github.com/yzfly/douyin-mcp-server) **必须用 1.0.1，不是 1.2.1**
> 触发场景：抖音视频解析、无水印下载链接、视频转文字

## 为什么必须降级到 1.0.1

| 版本 | 后端 | API key 强校验 | 适用 |
|---|---|---|---|
| 0.2.0 | SiliconFlow | 否 | 工具太少（只有 1 个）|
| **1.0.1** ⭐ | SiliconFlow（可换 Groq）| **否** | **推荐**——3 个工具齐全 + 0 强制校验 |
| 1.2.1 | 阿里云百炼（DASHSCOPE）| 是（连下载链接都要 key）| 商业用户 |

1.2.1 在所有工具入口都强校验 `DASHSCOPE_API_KEY`——**包括 `get_douyin_download_link` 这种纯 HTTP 调用**。这是商业引导，不是技术升级。

**装 1.0.1 = 视频信息解析 + 无水印下载完全免费 + ASR 转文字可选**。

## 安装

```powershell
$env:PIP_INDEX_URL = "https://pypi.tuna.tsinghua.edu.cn/simple"
& "D:/python-tools/pipx-host/Scripts/pipx.exe" install "douyin-mcp-server==1.0.1"
```

## 双 ASR 后端切换

douyin-mcp-server 1.0.1 的 ASR 调用是**标准 OpenAI Whisper API 格式**，可以无缝换 endpoint。

### 后端 A: SiliconFlow（推荐默认）

```bash
mcporter config add douyin \
  --command "D:/pipx/bin/douyin-mcp-server.exe" \
  --env "DOUYIN_API_KEY=<YOUR_SF_KEY>" \
  --env "DOUYIN_API_BASE_URL=https://api.siliconflow.cn/v1/audio/transcriptions" \
  --env "DOUYIN_MODEL=FunAudioLLM/SenseVoiceSmall"
```

- ✅ **SenseVoiceSmall 完全免费**，无每日上限
- ✅ 中文 ASR SOTA
- ⚠️ 单次约 12 秒

### 后端 B: Groq（更快但有上限）

```bash
mcporter config add douyin \
  --command "D:/pipx/bin/douyin-mcp-server.exe" \
  --env "DOUYIN_API_KEY=<YOUR_GROQ_KEY>" \
  --env "DOUYIN_API_BASE_URL=https://api.groq.com/openai/v1/audio/transcriptions" \
  --env "DOUYIN_MODEL=whisper-large-v3"
```

- ✅ **2 秒**搞定（比 SiliconFlow 快 6 倍）
- ⚠️ 每天免费 7200 秒，超出 $0.00185/分

## 价格对比（10 小时视频）

| 后端 | 单价 | 成本 |
|---|---|---|
| **SiliconFlow** | 免费 | **¥0** |
| Groq | $0.00185/分 | **¥7.8** |
| 阿里云 paraformer-v2 | ¥0.00015/秒 | ¥5.4 |
| OpenAI Whisper | $0.006/分 | ¥26 |

## 实测命令

```bash
mcporter call 'douyin.parse_douyin_video_info(share_link: "https://v.douyin.com/xxxxx/")'
mcporter call 'douyin.get_douyin_download_link(share_link: "https://v.douyin.com/xxxxx/")'
mcporter call 'douyin.extract_douyin_text(share_link: "https://v.douyin.com/xxxxx/")'
```

## 工作流原理

抖音视频本身处理零成本，**只有 ASR 转文字这一步用 key**。如果只要视频信息和下载链接，**完全不需要任何 API key**。
