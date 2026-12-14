@echo off
REM ============================================================
REM  HPLC 模拟器 · Windows 启动入口（双击运行）
REM  双击：自动挑选空闲端口并打开浏览器，不结束任何进程
REM  命令行：start-windows.bat 8123  指定端口，被占用时先结束占用进程
REM         设置 KILL_PORT=0 则只报错退出
REM ============================================================
chcp 65001 >nul
setlocal EnableExtensions
cd /d "%~dp0"
set "PORT=%~1"
if "%KILL_PORT%"=="" set "KILL_PORT=1"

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
echo 未找到 Python 3，请先安装：https://www.python.org/downloads/
echo 安装时请勾选 "Add python.exe to PATH"。
pause
exit /b 1

:pyfound
if not exist "serve.py" (
  echo 未找到 serve.py，请在本目录运行 deploy-windows.bat 完成部署。
  pause
  exit /b 1
)

if "%PORT%"=="" (
  echo 未指定端口，自动选择空闲端口…
  %PYEXE% serve.py
  if errorlevel 1 pause
  exit /b 0
)

echo %PORT%| findstr /r "^[0-9][0-9]*$" >nul
if errorlevel 1 (
  echo 端口必须是非负整数：%PORT%
  pause
  exit /b 1
)

REM 查找并结束监听该端口的进程
set "FOUND="
for /f "tokens=5" %%a in ('netstat -ano ^| findstr /r /c:"TCP .*:%PORT% .*LISTENING"') do (
  if not "%%a"=="0" (
    set "FOUND=1"
    if "%KILL_PORT%"=="0" (
      echo 端口 %PORT% 已被占用（PID %%a），已按 KILL_PORT=0 退出。
      pause
      exit /b 1
    )
    echo 端口 %PORT% 已被占用，正在结束 PID %%a
    taskkill /PID %%a /F >nul 2>nul
  )
)
if defined FOUND (
  echo 端口 %PORT% 已释放。
  timeout /t 1 >nul
)

%PYEXE% serve.py --port %PORT%
if errorlevel 1 pause
exit /b 0
