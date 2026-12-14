# HPLC Simulator

A browser-based model of isocratic and gradient HPLC separations. It includes interactive chromatograms, compound selection, column and mobile-phase controls, contextual help, and method/data export.

This repository contains only HPLC Simulator and the shared styling needed to run it. The other application, full website, contact service, old website backup, screenshots, and private configuration are not included.

---

## 中文版：本机部署与使用

纯静态站点，只依赖 Python 3 标准库，无需 Node、无需装包、无需联网。已提供 macOS 与 Windows 各自的部署脚本和启动脚本。

界面已中文化：界面文案、帮助主题（71 条）、错误提示、化合物名称均为中文；品牌与专业术语（HPLC、Waters Acquity BEH C18、Agilent Zorbax SB-C18、van Deemter、HETP）与单位符号保持原样，化合物英文名保留在悬停提示与 CSV 导出中便于对照文献。本版本**不含任何统计/遥测代码**，不写入 Cookie，不发起外部请求。

### 环境要求

| 项目 | 要求 |
|---|---|
| Python | 3.8 及以上（部署脚本会检测并提示） |
| macOS | 10.13+，系统自带 `python3` 或从 python.org / Homebrew 安装 |
| Windows | 10/11，安装 Python 时勾选 “Add python.exe to PATH” |
| 浏览器 | Chrome / Edge / Safari / Firefox 任一现代版本 |

### 文件说明

| 文件 | 平台 | 作用 |
|---|---|---|
| `deploy-macos.command` | macOS | **部署**：检查 Python 与文件完整性 → 重建前端 → 授予执行权限、解除隔离属性 →（可选）创建桌面快捷方式 |
| `start-macos.command` | macOS | **启动**（双击）：自动选空闲端口并打开浏览器；失败时窗口停留显示原因 |
| `start.sh` | macOS / Linux 终端 | 启动核心逻辑：端口策略 + 调用 `serve.py` |
| `deploy-windows.bat` | Windows | **部署**：同上，另可创建桌面快捷方式 |
| `start-windows.bat` | Windows | **启动**（双击）：同上，自动探测 `python` 或 `py -3` |
| `serve.py` | 全平台 | 静态文件服务器：自动挑选空闲端口，或按指定端口启动 |
| `build.py` | 全平台 | 由 `simulator/workspace.html` + 5 个 JS 生成 `public/index.html` 并刷新资源版本号 |
| `public/` | — | 构建产物，可直接丢到任意静态托管 |
| `tests/` | — | 数值模型与图表交互测试（Node.js） |

### macOS：部署与启动

```bash
# 1) 首次使用：部署（也可在 Finder 中双击 deploy-macos.command）
cd ~/Downloads/hplc-simulator-zh
./deploy-macos.command          # 交互式，最后询问是否创建桌面快捷方式
./deploy-macos.command -y       # 不询问，直接创建桌面快捷方式

# 2) 启动
./start-macos.command           # 或在 Finder 中双击；自动选端口并打开浏览器
./start-macos.command 8123      # 指定端口；被占用时先结束占用进程
```

第一次双击 `.command` 若提示“无法打开，因为无法验证开发者”，**右键 →「打开」**一次即可（或执行 `xattr -d com.apple.quarantine start-macos.command`）。

### Windows：部署与启动

```bat
REM 1) 首次使用：部署（在资源管理器中双击 deploy-windows.bat）
cd %USERPROFILE%\Downloads\hplc-simulator-zh
deploy-windows.bat
deploy-windows.bat /y           REM 不询问，直接创建桌面快捷方式

REM 2) 启动
start-windows.bat               REM 双击亦可；自动选端口并打开浏览器
start-windows.bat 8123          REM 指定端口；被占用时 taskkill /F 结束占用进程
```

若 PowerShell 拦截快捷方式创建，可忽略——直接双击 `start-windows.bat` 一样能启动。

### 端口策略

| 启动方式 | 端口选择 | 遇到端口被占用 |
|---|---|---|
| 不带参数（推荐） | 依次试 8000–8099，全占用则交系统分配临时端口 | 自动换下一个**空闲**端口，不结束任何进程 |
| 带端口参数 | 使用该端口 | 先列出占用者（PID + 命令名）→ SIGTERM → 5 秒未退则 SIGKILL → 再启动（Windows 用 `taskkill /F`） |
| 带端口 + `KILL_PORT=0` | 使用该端口 | 只报错退出（退出码 1），不动别人的进程 |

启动日志会打印实际地址，例如：

```
已自动选择空闲端口 8002
HPLC 模拟器 → http://localhost:8002/
按 Ctrl+C 停止服务。
```

其他开关：`NO_OPEN=1`（不自动开浏览器，适合脚本/服务器环境）。

### 停止服务

- 在运行窗口按 `Ctrl+C`；Windows 也可直接关闭窗口。
- 指定端口启动时，下次启动会自动清理该端口的旧进程，无需手动处理。

### 修改源码后

界面源码位于 `simulator/workspace.html` 与 `public/assets/simulator/*.js`。改完必须重建，否则页面仍是旧内容：

```bash
python3 build.py        # Windows: python build.py 或 py -3 build.py
```

`deploy-macos.command` / `deploy-windows.bat` 每次运行都会自动重建一次。

### 自测

```bash
cd ~/Downloads/hplc-simulator-zh
node --test tests/model.test.js     # 数值模型 18 项
node tests/plot-interactions.cjs    # 缩放/拖拽/提示/峰标注
```

测试需 Node.js 18+；仅开发用，日常运行不需要 Node。

### 常见问题

| 现象 | 处理 |
|---|---|
| 双击 `.command` 无反应 | 右键 →「打开」一次；或 `chmod +x start-macos.command deploy-macos.command` |
| `Permission denied` | `chmod +x start.sh start-macos.command deploy-macos.command serve.py` |
| 提示未找到 Python 3 | 安装 python.org 版本或 `brew install python`；Windows 重装时勾选 Add to PATH |
| Windows 提示 SmartScreen | 「更多信息」→「仍要运行」 |
| 端口被占用 | 不传端口即自动选空闲端口；或 `KILL_PORT=0` 只报错不杀进程 |
| 页面样式/文案是旧的 | 执行 `python3 build.py` 重建；浏览器强制刷新（Cmd/Ctrl+Shift+R） |
| 中文显示异常 | 已内置 `PingFang SC` / `微软雅黑` 字体栈；Windows 终端乱码请确认脚本为 UTF-8 |

### 许可

本衍生版本继续遵循原项目的 **CC BY-NC-SA 3.0 US**。请保留原作者与来源信息；不得用于商业目的；分发改编版本时须遵循相同许可。详见 `LICENSE`、`LICENSE.zh-CN.md` 与 `NOTICE`。

---

## Run locally

The built application is in `public/`. No Java, package installation, or build step is required to run it. Serve it locally with Python:

```
python -m http.server 8000 --directory public
```

Then open http://localhost:8000/.

Or use the bundled launcher, which picks a free port automatically (8000–8099, then a system-assigned port) and never terminates other processes:

```
./start.sh              # macOS / Linux
start-windows.bat       # Windows
```

Passing an explicit port (e.g. `./start.sh 8123`) will first terminate whatever is listening on it.

## Edit and build

- `public/assets/simulator/`: application source, data, and styles.
- `simulator/workspace.html`: application page template.
- `public/assets/site.css`: shared page styles.
- `build.py`: generates `public/index.html` and asset cache versions.

After editing, run:

```
python build.py
```

The build uses Python's standard library and has no dependencies on the original Eclipse workspaces or the full website. The generated HTML is committed for immediate use.

## Tests

Run from the repository root with Node.js:

```
node  --test tests/model.test.js
node tests/plot-interactions.cjs
```

The reference fixtures are included. Tests do not require Java or external services. Numerical agreement with the original model is not validation against experimental measurements.

## Hosting

Deploy the `public` directory to a static web host. For Cloudflare Pages, use `python build.py` as the build command and `public` as the output directory. This application has no server-side functions.

## License and attribution

The original software license, CC BY-NC-SA 3.0 US, is retained. See `LICENSE`, `LICENSE.zh-CN.md`, and `NOTICE`.
