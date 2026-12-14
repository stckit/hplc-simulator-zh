#!/usr/bin/env bash
# HPLC 模拟器 · macOS 启动入口（双击运行）
# 双击：自动挑选空闲端口并打开浏览器；已运行的服务不受影响
# 终端：./start-macos.command [端口]    指定端口时会先结束占用该端口的进程
cd "$(dirname "$0")" || exit 1

[ -x ./start.sh ] || chmod +x ./start.sh 2>/dev/null

./start.sh "$@"
code=$?

# Ctrl+C 属于正常停止，不打扰；其它错误停住窗口便于看提示
if [ "$code" -ne 0 ] && [ "$code" -ne 130 ] && [ -t 0 ]; then
  printf '\n启动失败（退出码 %s）。\n' "$code"
  read -r -p "按回车键关闭窗口…" _ || true
fi
exit "$code"
