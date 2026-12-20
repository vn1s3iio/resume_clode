---
name: sync-folders
description: 将 Windows 的 D:\mydocuments 手动上传到 GitHub，或开启持续监控，在文件新增、修改后自动更新 vn1s3iio/resume_clode。
---

用户要求上传或立即更新时用 publish，明确要求持续监控时用 watch。仅在用户要求执行、可访问其 Windows 源目录且目标一致时运行。先提示公开风险，检查 Git 写入凭据和工作目录。若请求不同路径或仓库，不运行固定目标脚本。不要重复启动监控、注册计划任务或强推。

始终在 resume_clode 仓库运行，不能用 skills_clode、技能安装目录或云端仓库副本代替本机源目录。无法执行时简短说明尚未执行，仅给出所选模式的本机命令。已确认快捷命令配置正确时直接给快捷命令，否则给 Bash 调用。仅在需要时补充克隆、进入仓库或更新步骤。不要要求手动下载脚本。只有用户要求设置快捷命令时才运行 setup。

Uploaded 表示已推送，Unchanged 表示无变化，Watching 仅表示开始监控。失败时报告具体错误。

# 上传与更新

在 Windows PowerShell 中使用 Git for Windows。命令将 `D:\mydocuments` 推送到 `vn1s3iio/resume_clode` 的 `main` 分支下的 `mydocuments/`。请确认文件适合公开，脚本也会上传未被排除的 Git 忽略文件。同名文件以本地为准，远端旧文件保留。

首次使用才需要克隆。已有仓库时直接进入仓库目录并更新。

```powershell
git clone https://github.com/vn1s3iio/resume_clode.git
cd resume_clode
git pull --ff-only origin main
```

可选快捷命令只需在这个仓库配置一次。若 Git 安装位置不同，请替换 Bash 路径。

```powershell
& "D:\Git_for_windows\bin\bash.exe" tools/sync.sh setup
```

## 1. 手动上传

配置后运行 `git publish`。未配置时直接执行以下命令，上传一次后退出。

```powershell
& "D:\Git_for_windows\bin\bash.exe" tools/sync.sh publish
```

## 2. 监控更新

配置后运行 `git watch`。未配置时直接执行以下命令。启动时先同步一次，随后自动上传变化。保持窗口打开，按 Ctrl+C 停止。

```powershell
& "D:\Git_for_windows\bin\bash.exe" tools/sync.sh watch
```
