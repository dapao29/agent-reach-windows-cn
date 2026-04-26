# 雪球 — Python 直调（没有 mcporter 接口）

> 工具：agent-reach 内置 channel `agent_reach.channels.xueqiu`
> 原理：用 cookie 调雪球公开 API（无 SDK），返回 JSON
> 触发场景：A 股量化研究、热门股票/帖子监控

## 安装

雪球渠道是 agent-reach 自带的，**装 agent-reach 即装好**。

不需要 cookie 也能用一部分（行情/搜索/热门帖），但配 cookie 后**全功能解锁**。

## Cookie 注入

雪球 cookie 存在 agent-reach 的 `config.yaml` 里 `xueqiu_cookie` 字段。

**问题**：`agent-reach configure` 子命令**没有暴露 `xueqiu-cookies` 接口**（只有 twitter-cookies / xhs-cookies / groq-key 等）。

**解决**：直接用 Python 调 `agent_reach.config.Config` 写入。

```python
# 必须用 agent-reach 的 venv 跑：
# D:/pipx/venvs/agent-reach/Scripts/python.exe
from agent_reach.config import Config

cookie_str = (
    'xq_a_token=<YOUR_TOKEN>; '
    'xqat=<YOUR_XQAT>; '
    'xq_id_token=<YOUR_ID_TOKEN>; '
    'xq_r_token=<YOUR_R_TOKEN>; '
    'xq_is_login=1; '
    'u=<YOUR_USER_ID>; '
    'cookiesu=<YOUR_COOKIESU>; '
    'device_id=<YOUR_DEVICE_ID>'
)

cfg = Config()
cfg.set('xueqiu_cookie', cookie_str)
cfg.save()
print('xueqiu_cookie 写入成功')
```

获取 cookie 同样走 [Cookie-Editor 流程](xiaohongshu.md#步骤-2用-cookie-editor-浏览器扩展导出-cookie)，登录 xueqiu.com 后导出 Header String 格式。

## 调用方式

雪球**没有暴露 mcporter 接口**——只能 Python 直调。

```python
from agent_reach.channels.xueqiu import XueqiuChannel
ch = XueqiuChannel()

# 1. 行情数据
quote = ch.get_stock_quote('SZ300750')  # 宁德时代
# 返回字段：current, percent, chg, high, low, open, last_close,
#         volume, amount, market_capital, turnover_rate, pe_ttm

# 2. 搜股票
results = ch.search_stock('宁德', limit=10)
# 返回：[{'symbol': 'SZ300750', 'name': '宁德时代', 'exchange': 'SZ'}, ...]

# 3. 雪球热门帖
posts = ch.get_hot_posts(limit=20)
# 返回：[{'id', 'title', 'text', 'author', ...}, ...]

# 4. 热门股票排行
stocks = ch.get_hot_stocks(limit=10)
```

## 实战例子

```python
# 监控持仓的实时价格
import json
from agent_reach.channels.xueqiu import XueqiuChannel

watchlist = ['SH600519', 'SZ300750', 'SH601318']  # 茅台/宁德/平安
ch = XueqiuChannel()
for symbol in watchlist:
    q = ch.get_stock_quote(symbol)
    print(f"{q['name']:8} {q['current']:>8.2f} ({q['percent']:+.2f}%)  amt={q['amount']/1e8:.1f}亿")

# 输出例：
# 贵州茅台   1487.35 (+0.83%)  amt=89.3亿
# 宁德时代    444.90 (+1.37%)  amt=175.2亿
# 中国平安     56.78 (-0.12%)  amt=42.1亿
```

```python
# 雪球热门帖每日 cron 推送（监控热点话题）
posts = ch.get_hot_posts(limit=10)
for p in posts:
    print(f"【{p.get('author')}】{p['title']}")
    print(f"  {p['text'][:100]}...")
    print()
```

## Cookie 失效

雪球 cookie 周期较长（一般 1-3 个月）。失效征兆：
- API 返回 `401 Unauthorized` 或 `权限不足`
- `xq_is_login` 在请求里被服务端清掉

→ 重新登录 xueqiu.com → Cookie-Editor 导出 → 重写 config.yaml。

## 与 mcporter 集成的可能性

如果未来想让雪球能通过 `mcporter call 'xueqiu.xxx'` 调用，需要：
1. 用 `fastmcp` 把 `XueqiuChannel` 包成 MCP server
2. 注册到 mcporter

但目前**不建议**——agent-reach 的 Python channel 直调更简洁，多一层 mcporter 没意义。
