---
name: sync-folders
description: 将 Windows 的 D:\mydocuments 手动上传到 GitHub，或开启持续监控，在文件新增、修改后自动更新 vn1s3iio/resume_clode。
---

# 上传与更新

固定目标为 `vn1s3iio/resume_clode` 的 `main` 分支、`mydocuments/` 目录。源目录为 `D:\mydocuments`。如果用户指定其他路径或仓库，别运行这两个固定目标脚本。

仅在用户明确要求上传或开启监控时执行。先提醒用户检查公开风险，脚本会直接推送，包括未被脚本排除的 Git 忽略文件。同名文件以本地为准，本地删除或改名会保留远端旧文件。两种模式都不创建或修改计划任务，避免与已有上传进程同时运行。

在 Windows 上检查源目录、Git for Windows 和仓库写入凭据。优先使用本技能目录内的脚本，仓库版使用仓库根目录的脚本。用绝对路径调用。下列命令假定当前目录为脚本所在目录。用户只问用法时直接给出命令。

**无法直接操作时的回复规则**

用户请求执行时，先判断当前环境能否访问用户电脑的 `D:\mydocuments`。若无法访问，或用户要求监控但当前会话无法持续运行 Windows 进程，立即在同一条回复中提供以下本机操作指引，无需等用户追问。能直接执行时按下方对应模式处理，省略这些准备提示。

1. 说明具体限制和实际执行状态，例如“当前云端无法读取你电脑的 D 盘，本次未启动监控，也未上传文件。”不要用仓库副本代替本地源目录，也不要推断用户电脑上已有任务的状态。
2. 提醒用户在 Windows 打开 PowerShell，确认已安装 Git for Windows，Git 已有目标仓库写入凭据，并检查文件是否适合公开。直接运行脚本无需 Python、计划任务或保持 Codex 打开。
3. 手动上传需要 `Sync-Resume.ps1`，监控还需要同目录的 `Watch-Resume.ps1`。提示从包含所需脚本的项目副本复制到电脑，例如 `D:\sync`。未知本机路径时注明这是示例，可替换为实际目录。不要假定云端文件已同步到 Windows 或 GitHub。
4. 按请求给出可复制的一行命令。只请求一种模式时仅列对应命令，询问两种时分别列出。手动上传运行一次即退出。监控时说明启动即同步、变更后自动上传、失败重试、窗口可最小化、按 Ctrl+C 停止。
   - 手动上传 `powershell.exe -NoProfile -File "D:\sync\Sync-Resume.ps1" -Daily`
   - 监控更新 `powershell.exe -NoProfile -File "D:\sync\Watch-Resume.ps1"`
5. 给出查看日志的命令 `Get-Content "$env:LOCALAPPDATA\ResumeClode\sync.log" -Tail 10`。提醒核对时间，说明 Uploaded 表示已上传，Unchanged 表示无变化，Failed 表示失败。

## 1. 手动上传

用户说「上传」「立即更新」或「同步一次」时，执行一次后退出。

```powershell
powershell.exe -NoProfile -File .\Sync-Resume.ps1 -Daily
```

保留 `-Daily` 参数以使用非交互模式。根据本次输出报告结果。Uploaded 表示已推送，Unchanged 表示没有变化。失败时报告具体错误，可查看 `$env:LOCALAPPDATA\ResumeClode\sync.log` 的最新记录。不要强推。

## 2. 监控更新

用户说「打开监控」「持续更新」或「有变化就上传」时，在可持续运行的 Windows PowerShell 窗口启动以下命令。确保两个脚本在同一目录。

```powershell
powershell.exe -NoProfile -File .\Watch-Resume.ps1
```

启动后先同步一次，再递归监控子目录。文件停止变化约 2–4 秒后同步，失败约 30 秒后重试。Watching 只表示开始监控，上传结果按第一部分判断。保持窗口打开，按 Ctrl+C 停止。停止监控不会停用已有的定时任务。
