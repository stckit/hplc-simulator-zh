#!/usr/bin/env bash
# HPLC 模拟器 · 启动核心（macOS / Linux 终端）
# macOS 双击入口是同目录的 start-macos.command，它最终调用本脚本。
#
# 用法:
#   ./start.sh                  不给端口：自动挑空闲端口（8000-8099，全占用则用系统端口），不结束任何进程
#   ./start.sh 8123             指定端口：若被占用，先结束占用进程再启动
#   KILL_PORT=0 ./start.sh 8123 指定端口且被占用时只报错退出
#   NO_OPEN=1 ./start.sh        不自动打开浏览器
set -euo pipefail
cd "$(dirname "$0")"

PORT="${1:-}"
KILL_PORT="${KILL_PORT:-1}"

PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1; then PY="$c"; break; fi
done
[ -n "$PY" ] || { echo "未找到 Python 3，请先安装：https://www.python.org/downloads/"; exit 1; }

# 列出监听指定端口的 PID（macOS/Linux 通用，依次尝试 lsof / ss / fuser）
port_pids() {
  local port="$1"
  if command -v lsof >/dev/null 2>&1; then
    lsof -nP -iTCP:"$port" -sTCP:LISTEN -t 2>/dev/null | sort -u
  elif command -v ss >/dev/null 2>&1; then
    ss -ltnpH "sport = :$port" 2>/dev/null | grep -o 'pid=[0-9]*' | cut -d= -f2 | sort -u
  elif command -v fuser >/dev/null 2>&1; then
    fuser -n tcp "$port" 2>/dev/null | tr ' ' '\n' | grep -E '^[0-9]+$' | sort -u
  fi
}

proc_name() {
  local pid="$1" name
  name=$(ps -p "$pid" -o command= 2>/dev/null | cut -c1-100)
  if [ -z "$name" ] && command -v lsof >/dev/null 2>&1; then
    name=$(lsof -p "$pid" -F c 2>/dev/null | sed -n 's/^c//p' | head -1)
  fi
  printf '%s' "${name:-?}"
}

# 结束占用端口的进程：先 SIGTERM，等 5 秒仍不退出再 SIGKILL
free_port() {
  local port="$1" pids
  pids=$(port_pids "$port")
  [ -z "$pids" ] && return 0

  if [ "$KILL_PORT" != "1" ]; then
    echo "端口 ${port} 已被占用（PID: $(echo $pids | tr '\n' ' ')），已按 KILL_PORT=0 退出。"
    return 1
  fi

  echo "端口 ${port} 已被占用，准备结束以下进程："
  for pid in $pids; do printf '  PID %-7s %s\n' "$pid" "$(proc_name "$pid")"; done

  # shellcheck disable=SC2086
  kill $pids 2>/dev/null || true
  for _ in $(seq 1 20); do
    sleep 0.25
    [ -z "$(port_pids "$port")" ] && { echo "端口 ${port} 已释放。"; return 0; }
  done

  pids=$(port_pids "$port")
  if [ -n "$pids" ]; then
    echo "进程未响应 SIGTERM，发送 SIGKILL…"
    # shellcheck disable=SC2086
    kill -9 $pids 2>/dev/null || true
    sleep 0.5
  fi
  if [ -z "$(port_pids "$port")" ]; then
    echo "端口 ${port} 已强制释放。"
    return 0
  fi
  echo "无法释放端口 ${port}，请手动检查：lsof -nP -iTCP:${port} -sTCP:LISTEN"
  return 1
}

if [ -z "$PORT" ]; then
  # 自动模式：由 serve.py 挑空闲端口，不结束任何进程
  exec "$PY" serve.py
fi

case "$PORT" in
  *[!0-9]*) echo "端口必须是非负整数：$PORT"; exit 1 ;;
esac
free_port "$PORT" || exit 1
exec "$PY" serve.py --port "$PORT"
