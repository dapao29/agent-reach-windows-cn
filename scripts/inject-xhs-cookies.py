#!/usr/bin/env python3
"""
inject-xhs-cookies.py — 把浏览器导出的 cookie 写入 xhs-cli 的 cookies.json

用法：
    1. 修改下方 COOKIES 字典，填入你 Cookie-Editor 导出的值
    2. 在 agent-reach 的 venv 里跑：
       D:/pipx/venvs/xiaohongshu-cli/Scripts/python.exe scripts/inject-xhs-cookies.py

关键 cookie（必填）：
    a1            xhs 验证主 token
    web_session   会话标识
    webId         设备指纹

可选 cookie：
    gid, xsecappid, webBuild, websectiga, id_token

用 Python 写避免 PowerShell 的 UTF-8 BOM 问题。
"""

import json
import time
from pathlib import Path

# === 在这里填你的 cookie ===
COOKIES = {
    'a1': '<YOUR_A1_HERE>',
    'web_session': '<YOUR_WEB_SESSION_HERE>',
    'webId': '<YOUR_WEB_ID_HERE>',
    'gid': '<YOUR_GID_HERE>',
    'xsecappid': 'xhs-pc-web',
    'webBuild': '6.7.4',
    'websectiga': '<YOUR_WEBSECTIGA_HERE>',
    'id_token': '<YOUR_ID_TOKEN_HERE>',
}

def main():
    cookies = {**COOKIES, 'saved_at': time.time()}

    # 校验必填
    must_have = ['a1', 'web_session']
    missing = [k for k in must_have if cookies.get(k, '').startswith('<YOUR_')]
    if missing:
        print(f'❌ 缺少必填 cookie: {missing}')
        print('请先在脚本里填入实际值')
        return 1

    p = Path.home() / '.xiaohongshu-cli' / 'cookies.json'
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(cookies, indent=2), encoding='utf-8')

    print(f'✅ 写入: {p}')
    print(f'   大小: {p.stat().st_size} bytes')

    # 验证能被 xhs-cli 读
    try:
        from xhs_cli.cookies import load_saved_cookies
        saved = load_saved_cookies()
        if saved and saved.get('a1'):
            print(f'✅ xhs-cli 能正常加载 cookie')
        else:
            print(f'⚠️ xhs-cli 加载失败，检查 cookie 格式')
            return 1
    except ImportError:
        print(f'ℹ️ 未在 xhs-cli venv 里跑，跳过验证')

    return 0


if __name__ == '__main__':
    raise SystemExit(main())
