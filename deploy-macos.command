#!/usr/bin/env bash
# HPLC 模拟器 · macOS 部署脚本（双击运行）
#
# 做四件事：检查 Python 3 与项目文件 → 重建前端产物 → 授予执行权限、解除隔离属性
#          →（可选）在桌面创建快捷方式
#
# 用法：
#   双击运行                    交互式，会在最后询问是否创建桌面快捷方式
#   ./deploy-macos.command -y   不询问，直接创建桌面快捷方式
set -uo pipefail
cd "$(dirname "$0")"
ROOT="$PWD"
WITH_SHORTCUT=""

for arg in "$@"; do
  case "$arg" in
    -y|--shortcut) WITH_SHORTCUT="yes" ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
  esac
done

step() { printf '\n[%s] %s\n' "$1" "$2"; }
ok()   { printf '    ✓ %s\n' "$1"; }
warn() { printf '    ! %s\n' "$1"; }
die()  { printf '    ✗ %s\n' "$1"; finish 1; }
finish() {
  printf '\n'
  if [ -t 0 ]; then read -r -p "按回车键关闭窗口…" _ || true; fi
  exit "${1:-0}"
}

printf '=========================================\n'
printf ' HPLC 模拟器 · macOS 部署\n'
printf ' 目录：%s\n' "$ROOT"
printf '=========================================\n'

# 1. Python 3
step 1/5 "检查 Python 3"
PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1; then PY="$c"; break; fi
done
if [ -z "$PY" ]; then
  die "未找到 Python 3。请安装后重试：https://www.python.org/downloads/ （或 brew install python）"
fi
if ! "$PY" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 8) else 1)' 2>/dev/null; then
  die "Python 版本过低（$("$PY" -V 2>&1)），需要 3.8 或更高版本。"
fi
ok "$("$PY" -V 2>&1) → $(command -v "$PY")"

# 2. 项目文件完整性
step 2/5 "检查项目文件"
missing=""
for f in serve.py build.py public/index.html simulator/workspace.html public/assets/simulator/app.js; do
  [ -e "$f" ] || missing="$missing $f"
done
if [ -n "$missing" ]; then
  die "缺少文件：$missing —— 请确认整个目录被完整复制（含 public/ 与 simulator/）。"
fi
ok "核心文件齐全（serve.py、build.py、public/、simulator/）"

# 3. 重建前端产物
step 3/5 "重建前端产物"
if ! "$PY" build.py; then
  die "build.py 执行失败，请把上面的报错发给开发者。"
fi
ok "public/index.html 已按当前源码重新生成"

# 4. 权限与隔离属性
step 4/5 "设置执行权限"
chmod +x serve.py start.sh start-macos.command deploy-macos.command 2>/dev/null || true
for f in serve.py start.sh start-macos.command deploy-macos.command; do
  [ -x "$f" ] && ok "$f 可执行" || warn "$f 未能设置执行权限"
done
# 从网络下载的 .command 会被 Gatekeeper 打上隔离标记，导致双击无反应
if command -v xattr >/dev/null 2>&1; then
  cleared=0
  for f in start-macos.command deploy-macos.command start.sh; do
    if xattr "$f" 2>/dev/null | grep -q com.apple.quarantine; then
      xattr -d com.apple.quarantine "$f" 2>/dev/null && cleared=$((cleared + 1))
    fi
  done
  [ "$cleared" -gt 0 ] && ok "已解除 $cleared 个脚本的隔离属性" || ok "无隔离属性需要处理"
fi

# 5. 桌面快捷方式
step 5/5 "桌面快捷方式"
want="$WITH_SHORTCUT"
if [ -z "$want" ] && [ -t 0 ]; then
  read -r -p "    是否在桌面创建「HPLC 模拟器」快捷方式？[y/N] " reply || true
  case "$reply" in [yY]*) want="yes" ;; esac
fi
if [ "$want" = "yes" ]; then
  DESKTOP="$HOME/Desktop"
  if [ -d "$DESKTOP" ]; then
    LINK="$DESKTOP/HPLC 模拟器.command"
    ln -sfn "$ROOT/start-macos.command" "$LINK" && chmod +x "$ROOT/start-macos.command"
    ok "已创建：$LINK"
  else
    warn "未找到 ~/Desktop，跳过快捷方式"
  fi
else
  ok "跳过（随时可执行 ./deploy-macos.command -y 创建）"
fi

printf '\n=========================================\n'
printf ' 部署完成\n'
printf '=========================================\n'
printf ' 启动：双击 start-macos.command，或终端执行 ./start.sh\n'
printf ' 指定端口：./start.sh 8123（被占用会先结束占用进程）\n'
printf ' 停止：在运行窗口按 Ctrl+C\n'
printf ' 提示：首次双击 .command 若提示“无法验证开发者”，请右键 →“打开”一次。\n'
finish 0
