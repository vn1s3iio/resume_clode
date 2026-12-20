---
name: sync-mydocuments
description: 将 Windows 的 D 盘 mydocuments 文件夹递归上传到 vn1s3iio/resume_clode，配置每日同步，核实 GitHub 上传结果或排查定时任务。适用于“同步整个文件夹”“检查上传好了吗”“检查每日同步”等请求。
---

# 同步 mydocuments

按用户意图只执行所需步骤。询问上传状态时直接查远端，不触发上传或安装。使用中文报告结果。

## 检查 GitHub

在本仓库根目录逐条执行，任何命令失败时先排查，不使用旧的 FETCH_HEAD 作为成功证据。

```sh
git fetch origin main
git log -1 --format="%h %cI %s" FETCH_HEAD -- mydocuments/
git -c core.quotePath=false ls-tree -rl FETCH_HEAD -- mydocuments/
```

统计文件数，报告最近一次涉及目录的提交、时间及[远端目录](https://github.com/vn1s3iio/resume_clode/tree/main/mydocuments)。避免直接列出大量私人文件名。没有本地清单时只能确认远端内容，不能确认全部文件一致。远端提交无法证明 Windows 计划任务已运行。

## 上传范围

复用仓库根目录的 Sync-Resume.ps1。源为 `D:\mydocuments`，目标为公开仓库 main 分支的 `mydocuments/`。递归保留相对路径，上传新增和修改，保留远端旧文件。Git 不保存空目录。

提醒用户未来新增文件也会公开，脚本会强制包含被 .gitignore 忽略的文件。脚本跳过隐藏、系统、重解析点以及部分密钥和临时文件，无法识别所有隐私信息。单个文件超过 100 MiB 会中止本次同步。不要在聊天中索取凭据。

## 在 Windows 上操作

需要能访问源目录的 Windows 电脑和 Git for Windows。若当前只有云端，先完成可做的远端检查，再提供下方对应的本机 PowerShell 命令。不要要求重复打包。

### 已安装，立即同步一次

仅在用户要求立即上传且已安装文件夹版时运行。检查安装副本包含 Copy-PublicFolder 且目标仓库正确。旧版或缺失时走安装流程。

```powershell
$sync = "$env:LOCALAPPDATA\ResumeClode\Sync-Resume.ps1"
Select-String -LiteralPath $sync -Pattern 'Copy-PublicFolder','github.com','D:\\mydocuments'
```

确认后执行以下命令。-Daily 会立即上传，无交互，不修改计划。

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "$env:LOCALAPPDATA\ResumeClode\Sync-Resume.ps1" -Daily
```

### 首次安装或更新每日任务

仅在用户希望配置每日同步时使用。已有仓库时在干净的 main 分支执行 `git pull --ff-only origin main`。没有仓库时在源目录外执行以下命令。

```powershell
Set-Location $HOME
git clone https://github.com/vn1s3iio/resume_clode.git
Set-Location .\resume_clode
```

在仓库根目录执行以下命令。让用户在本机核对清单并输入大写 YES，按提示完成 GitHub 登录。安装会先同步，再注册每天本地时间 20:00 运行的 ResumeClodeDaily。更新仓库后需重新安装才能更新任务使用的脚本副本。

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Sync-Resume.ps1
```

## 验证和排错

上传后重新检查 GitHub。需要核对自动运行时，在本机执行以下命令。

```powershell
Get-ScheduledTask -TaskName ResumeClodeDaily | Select-Object State,Triggers
Get-ScheduledTaskInfo -TaskName ResumeClodeDaily | Select-Object LastRunTime,LastTaskResult,NextRunTime
Get-Content -LiteralPath "$env:LOCALAPPDATA\ResumeClode\sync.log" -Tail 5
```

Uploaded 表示已推送，Unchanged 表示没有变化，Cancelled 表示取消。结合最近运行时间、返回码和同一时间的日志判断定时运行结果。首次安装成功与定时执行成功分开报告。遇到 Failed 时查看具体错误，检查源目录、文件大小、网络和 Git 登录。推送冲突时重新运行以获取最新 main，禁止强制推送。
