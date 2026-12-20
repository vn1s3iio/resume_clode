---
name: sync-folders
description: 将 Windows 的 D:\mydocuments 手动上传到 GitHub，或开启持续监控，在文件新增、修改后自动更新 vn1s3iio/resume_clode。
---

# 上传与更新

固定目标为 `vn1s3iio/resume_clode` 的 `main` 分支、`mydocuments/` 目录。源目录为 `D:\mydocuments`。如果用户指定其他路径或仓库，别运行这两个固定目标脚本。

仅在用户明确要求上传或开启监控时执行。先提醒用户检查公开风险，脚本会直接推送，包括未被脚本排除的 Git 忽略文件。同名文件以本地为准，本地删除或改名会保留远端旧文件。两种模式都不创建或修改计划任务，避免与已有上传进程同时运行。

用户说“上传”或“立即更新”时选第一项，明确要求持续监控时选第二项。在可访问源目录的 Windows 上优先直接使用技能目录或仓库根目录的脚本，单次运行 `Sync-Resume.ps1 -Daily`，监控运行 `Watch-Resume.ps1`。

无法读取用户 D 盘或保持监控时，简短说明本次未执行，直接给出对应的一行 Windows PowerShell 命令。只给请求的模式。说明需要 Git for Windows 和已登录的写入账号，命令会自动获取固定版本脚本。省略手动下载、建目录、安装教程和日志步骤。监控时提示 Ctrl+C 停止。

仅在排错或查询结果时提供 `Get-Content "$env:LOCALAPPDATA\ResumeClode\sync.log" -Tail 10`。核对时间，Uploaded 表示已推送，Unchanged 表示无变化，Failed 表示失败。Watching 仅表示开始监控。

## 1. 手动上传

上传一次后退出。

```powershell
& { $t=Join-Path $env:TEMP ([guid]::NewGuid()); git init -q "$t"; if ($LASTEXITCODE) { throw 'Git init failed' }; try { git -C "$t" fetch -q --depth=1 https://github.com/vn1s3iio/resume_clode.git d95b75c1e2a69f75c4604895542446dab6686f9d; if ($LASTEXITCODE) { throw 'Fetch failed' }; git -C "$t" checkout FETCH_HEAD -- Sync-Resume.ps1; if ($LASTEXITCODE) { throw 'Checkout failed' }; powershell.exe -NoProfile -File "$t\Sync-Resume.ps1" -Daily } finally { Remove-Item -LiteralPath $t -Recurse -Force } }
```

## 2. 监控更新

启动时同步一次，随后自动上传变更。保持窗口打开，按 Ctrl+C 停止。

```powershell
& { $t=Join-Path $env:TEMP ([guid]::NewGuid()); git init -q "$t"; if ($LASTEXITCODE) { throw 'Git init failed' }; try { git -C "$t" fetch -q --depth=1 https://github.com/vn1s3iio/resume_clode.git d95b75c1e2a69f75c4604895542446dab6686f9d; if ($LASTEXITCODE) { throw 'Fetch failed' }; git -C "$t" checkout FETCH_HEAD -- Sync-Resume.ps1 Watch-Resume.ps1; if ($LASTEXITCODE) { throw 'Checkout failed' }; powershell.exe -NoProfile -File "$t\Watch-Resume.ps1" } finally { Remove-Item -LiteralPath $t -Recurse -Force } }
```
