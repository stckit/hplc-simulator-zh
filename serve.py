#!/usr/bin/env python3
"""HPLC 模拟器本地服务器。

不指定 --port 时自动挑选空闲端口（先试 8000-8099，全占用则交给系统分配），
因此不会与已经运行的服务冲突，也不会结束任何进程。
"""
import argparse
import functools
import http.server
import os
import sys
import threading
import webbrowser
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PUBLIC = ROOT / "public"
HOST = "127.0.0.1"
SCAN_START, SCAN_END = 8000, 8099


class Handler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, fmt, *args):
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))


def make_server(port: int):
    handler = functools.partial(Handler, directory=str(PUBLIC))
    return http.server.ThreadingHTTPServer((HOST, port), handler)


def bind_server(fixed=None):
    """绑定服务器；fixed 为空时依次尝试候选端口，返回 (server, 是否自动选择)。"""
    if fixed is not None:
        try:
            return make_server(fixed), False
        except OSError as exc:
            print(f"端口 {fixed} 无法绑定：{exc}", file=sys.stderr)
            return None, False
    for port in [*range(SCAN_START, SCAN_END + 1), 0]:
        try:
            return make_server(port), True
        except OSError:
            continue
    return None, True


def main() -> int:
    parser = argparse.ArgumentParser(description="启动 HPLC 模拟器本地服务")
    parser.add_argument("--port", type=int, default=None, help="固定端口；省略则自动选择空闲端口")
    parser.add_argument("--no-open", action="store_true", help="不自动打开浏览器")
    args = parser.parse_args()

    if not PUBLIC.is_dir():
        print(f"未找到静态目录：{PUBLIC}", file=sys.stderr)
        return 1

    httpd, auto = bind_server(args.port)
    if httpd is None:
        print("没有可用端口，请稍后重试或手动指定 --port。", file=sys.stderr)
        return 1

    port = httpd.server_address[1]
    url = f"http://localhost:{port}/"
    if auto:
        print(f"已自动选择空闲端口 {port}")
    print(f"HPLC 模拟器 → {url}")
    print("按 Ctrl+C 停止服务。")
    sys.stdout.flush()

    if not args.no_open and os.environ.get("NO_OPEN") != "1":
        threading.Timer(0.8, webbrowser.open, args=(url,)).start()

    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\n已停止。")
    finally:
        httpd.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
