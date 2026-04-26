# 国内镜像源选型表

国内 Windows 上跑 agent-reach，**默认源 70% 概率撞 SSL 重置 / 连接 reset**。必须配镜像。

## 速查表（按工具）

| 工具 | 直连成功率 | 推荐镜像 | URL |
|---|---|---|---|
| pip | 30%（频繁 SSL EOF） | 清华 | `https://pypi.tuna.tsinghua.edu.cn/simple` |
| npm | 50% | npmmirror（淘宝） | `https://registry.npmmirror.com` |
| GitHub `archive/main.zip` | 80% | 不需要镜像 | 直连 |
| GitHub raw（`raw.githubusercontent.com`）| 20% | ghfast.top | `https://ghfast.top/<原 URL>` |
| GitHub `git+https://...` clone | 30%（120s 超时常见） | 不要用 git+ | 改用 archive zip 或 ghfast 镜像 |
| Twitter / X.com | 0%（被墙） | - | 必须代理 |
| YouTube | 0% | - | 必须代理 |

## 永久配置 pip 用清华源

**方式 1：环境变量（推荐，对所有 pip 调用都生效）**

```powershell
setx PIP_INDEX_URL "https://pypi.tuna.tsinghua.edu.cn/simple"
setx PIP_EXTRA_INDEX_URL "https://pypi.org/simple"  # 清华没有的包 fallback
```

**为什么必须用环境变量而不是 `--pip-args`**：

`pipx install` 走 `--pip-args` 不能影响 pipx 内部的 shared libs 升级，环境变量才能让所有 pip 调用走清华源。

**方式 2：pip.ini 配置文件**

```ini
# %APPDATA%\pip\pip.ini
[global]
index-url = https://pypi.tuna.tsinghua.edu.cn/simple
extra-index-url = https://pypi.org/simple
```

⚠️ 这个文件本身在 C 盘，但只有几 KB，可以忽略。

## 永久配置 npm 用 npmmirror

```powershell
npm config set registry https://registry.npmmirror.com
```

写入 `~/.npmrc`，所有 `npm install` 自动走 npmmirror。

## 替代 git clone：GitHub archive zip

国内 git 协议（`git+https://...`）超时常见，**用 archive zip**：

```bash
# 不能用：
pip install git+https://github.com/user/repo.git  # 大概率 120s timeout

# 改用：
curl -L -o repo.zip https://github.com/user/repo/archive/refs/heads/main.zip
pip install ./repo.zip
```

或直接：

```bash
pip install https://github.com/user/repo/archive/refs/heads/main.zip
```

## ghfast.top（GitHub raw 镜像）

`raw.githubusercontent.com` 国内成功率 20%，包装成 ghfast.top：

```bash
# 原 URL：
https://raw.githubusercontent.com/user/repo/main/file.md

# 镜像 URL：
https://ghfast.top/https://raw.githubusercontent.com/user/repo/main/file.md
```

## 代理（必须的几个平台）

| 平台 | 国内可达 | 解决 |
|---|---|---|
| Twitter / X | ❌ | 必须代理 |
| YouTube | ❌ | 必须代理 |
| Reddit | ❌（封 server IP）| 住宅代理 |
| LinkedIn | ❌ | 必须代理 |
| 国内平台（小红书/雪球/B站/微信公众号）| ✅ | 不需要 |

代理工具推荐：
- **本地 PC**：Clash Verge / V2RayN / sstap
- **服务器部署**：webshare.io 住宅代理（约 $1/月）

代理生效后给 twitter-cli 等设环境变量：

```powershell
setx HTTPS_PROXY "http://127.0.0.1:7890"
setx HTTP_PROXY "http://127.0.0.1:7890"
```

注意：sstap 是 layer-3 透明代理（走 TAP 网卡）**不需要 HTTP_PROXY**，开了它所有流量自动走代理。

## 实战速查：什么时候配什么

| 场景 | 必配 |
|---|---|
| 装 Python 工具（pipx install / pip install） | `PIP_INDEX_URL` 清华 |
| 装 npm 全局包（npm install -g） | `--registry https://registry.npmmirror.com` |
| 装 agent-reach 自己 | 环境变量 + `--pip-args` 双保险 |
| 装 mcp-server-* （来自 GitHub git+） | curl 下 archive zip + 本地装 |
| 调 Twitter/X | 代理（HTTPS_PROXY）|
| 调 YouTube/Reddit | 代理 |
| 调国内任何平台 | 不需要代理 |
