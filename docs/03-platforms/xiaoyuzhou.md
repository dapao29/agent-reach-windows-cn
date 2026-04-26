# 小宇宙播客 — Groq Whisper 转文字

> 工具：agent-reach 内置 transcribe.sh + Groq API
> 触发场景：把感兴趣的播客转成中文文字稿

## 安装

agent-reach 自带，**装 agent-reach 即装好**。脚本在 `~/.agent-reach/tools/xiaoyuzhou/transcribe.sh`（junction 后落 D 盘）。

## 配 Groq Key

去 https://console.groq.com 注册（GitHub 登录 30 秒），拿 API Key（gsk_ 开头）：

```bash
agent-reach configure groq-key gsk_<YOUR_KEY>
```

## 调用

```bash
bash ~/.agent-reach/tools/xiaoyuzhou/transcribe.sh https://www.xiaoyuzhoufm.com/episode/xxxxx
```

自动下载音频 → 转码切片 → Groq Whisper 转录 → 输出完整中文文字稿。

## 限制

- 每小时约 2 小时音频（7200 秒），超出等 15 分钟自动恢复
- 转录质量高（Whisper large-v3），但**不区分说话人**
- 2 小时以上的播客建议分批处理

## 实战

把每周通勤听的几期播客转文字 → 喂给 Claude Code 做"播客知识沉淀"，几分钟就能拿到结构化笔记。
