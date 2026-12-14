@echo off
REM ============================================================
REM  HPLC 模拟器 · Windows 部署脚本（双击运行）
REM  检查 Python 3 与项目文件 -> 重建前端产物 ->（可选）创建桌面快捷方式
REM  用法: deploy-windows.bat      交互式，最后询问是否创建快捷方式
REM        deploy-windows.bat /y   不询问，直接创建桌面快捷方式
REM ============================================================
chcp 65001 >nul
setlocal EnableExtensions
cd /d "%~dp0"

set "ROOT=%~dp0"
set "WITH_SHORTCUT="
if /i "%~1"=="/y" set "WITH_SHORTCUT=yes"
if /i "%~1"=="-y" set "WITH_SHORTCUT=yes"

echo =========================================
echo  HPLC 模拟器 · Windows 部署
echo  目录：%ROOT%
echo =========================================

echo.
echo [1/4] 检查 Python 3
set "PYEXE="
where python >nul 2>nul
if not errorlevel 1 (
  set "PYEXE=python"
  goto :pyfound
)
where py >nul 2>nul
if not errorlevel 1 (
  set "PYEXE=py -3"
  goto :pyfound
)
echo     x 未找到 Python 3。
echo       请从 https://www.python.org/downloads/ 安装，安装时勾选 "Add python.exe to PATH"。
goto :fail

:pyfound
%PYEXE% -c "import sys;sys.exit(0 if sys.version_info >= (3,8) else 1)"
if errorlevel 1 (
  echo     x Python 版本过低，需要 3.8 或更高版本。
  %PYEXE% -V
  goto :fail
)
for /f "delims=" %%v in ('%PYEXE% -V 2^>^&1') do echo     + %%v  ^(启动命令：%PYEXE%^)

echo.
echo [2/4] 检查项目文件
set "MISSING="
if not exist "serve.py" set "MISSING=%MISSING% serve.py"
if not exist "build.py" set "MISSING=%MISSING% build.py"
if not exist "public\index.html" set "MISSING=%MISSING% public\index.html"
if not exist "simulator\workspace.html" set "MISSING=%MISSING% simulator\workspace.html"
if not exist "public\assets\simulator\app.js" set "MISSING=%MISSING% public\assets\simulator\app.js"
if defined MISSING (
  echo     x 缺少文件：%MISSING%
  echo       请确认整个目录被完整复制（含 public\ 与 simulator\）。
  goto :fail
)
echo     + 核心文件齐全（serve.py、build.py、public\、simulator\）

echo.
echo [3/4] 重建前端产物
%PYEXE% build.py
if errorlevel 1 (
  echo     x build.py 执行失败，请把上面的报错发给开发者。
  goto :fail
)
echo     + public\index.html 已按当前源码重新生成

echo.
echo [4/4] 桌面快捷方式
if /i "%WITH_SHORTCUT%"=="yes" goto :mkshortcut
choice /c YN /n /m "    是否在桌面创建「HPLC 模拟器」快捷方式？[Y/N] "
if errorlevel 2 (
  echo     + 跳过
  goto :done
)

:mkshortcut
powershell -NoProfile -ExecutionPolicy Bypass -Command "$w=New-Object -ComObject WScript.Shell;$p=[IO.Path]::Combine([Environment]::GetFolderPath('Desktop'),'HPLC 模拟器.lnk');$s=$w.CreateShortcut($p);$s.TargetPath='%ROOT%start-windows.bat';$s.WorkingDirectory='%ROOT%';$s.IconLocation='%SystemRoot%\System32\shell32.dll,13';$s.Save()"
if errorlevel 1 (
  echo     ! 创建快捷方式失败，可直接双击 start-windows.bat 启动。
) else (
  echo     + 已在桌面创建「HPLC 模拟器」快捷方式
)

:done
echo.
echo =========================================
echo  部署完成
echo =========================================
echo  启动：双击 start-windows.bat（或桌面快捷方式）
echo  指定端口：start-windows.bat 8123（被占用会先结束占用进程）
echo  停止：在运行窗口按 Ctrl+C，或直接关闭窗口
echo.
pause
exit /b 0

:fail
echo.
echo 部署未完成，请按上面的提示处理后重试。
echo.
pause
exit /b 1
