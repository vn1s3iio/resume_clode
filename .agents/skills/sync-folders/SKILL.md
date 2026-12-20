---
name: sync-folders
description: 把指定 Windows 文件夹上传或更新到当前或指定的 GitHub 仓库，支持单次同步和持续监控。
---

## 可以直接发给 Codex 的提示词

```text
$sync-folders 上传 D:\lunwen 到本仓库
$sync-folders 把 E:\项目资料 更新到本仓库，保留远端旧文件
$sync-folders 上传 D:\mydocuments 到 vn1s3iio/resume_clode 的 main 分支
$sync-folders 监控 D:\lunwen，有变化就自动更新到本仓库
```

## 如何处理请求

- 上传、更新一次用 publish。明确要求持续监控才用 watch。只问用法时不执行。示例路径和仓库仅供参考。
- “本仓库”指用户发出请求时所在的项目。先从该项目的 origin 或明确的项目上下文识别 owner/repo，再定位工具。不要把安装技能的仓库当成目标。源路径或目标不明确时只问缺失项，不猜测。命令中优先显式传入已确认的 owner/repo 和用户指定的分支。
- 执行前提示公开风险和实际目标。仅在可访问用户源目录时执行。无法读取 D 盘时，说明尚未执行，并直接给对应的一行本机命令。脚本优先取自本机技能目录，或从含 tools/sync.sh 的项目调用。不要假设普通目标仓库也有脚本或本机已安装技能。路径使用 PowerShell 单引号，内部单引号加倍。仅在需要时提示更新工具。不要自动注册计划任务、修改 Git 配置或强推。
- 仅在快捷命令确实指向正确源目录和仓库时使用无参数形式。Uploaded 表示推送成功，Unchanged 表示无变化，Watching 仅表示开始监控。报告具体错误。

## 手动上传和自动更新

在目标项目的 Windows PowerShell 中运行。只传文件夹时读取当前项目的 GitHub origin。默认推送到远端默认分支的同名子目录，例如 `D:\lunwen` 对应 `lunwen/`。同名文件以本地为准，本地删除不删除远端旧文件。确认文件适合公开，未被排除的 Git 忽略文件也会上传。需要 Git for Windows 和有写权限的账号。

已在 Windows 安装新版技能时，任选一行。监控启动后先同步一次，按 Ctrl+C 停止。

```powershell
& "D:\Git_for_windows\bin\bash.exe" "$HOME/.agents/skills/sync-folders/tools/sync.sh" publish 'D:\lunwen'
& "D:\Git_for_windows\bin\bash.exe" "$HOME/.agents/skills/sync-folders/tools/sync.sh" watch 'D:\lunwen'
```

也可直接在新版 resume_clode 项目根目录运行。指定仓库后可选填已有分支。按实际安装位置替换 Bash 路径。

```powershell
& "D:\Git_for_windows\bin\bash.exe" tools/sync.sh publish 'D:\mydocuments' vn1s3iio/resume_clode main
```

如需仓库级快捷命令，在 resume_clode 根目录运行一次 `& "D:\Git_for_windows\bin\bash.exe" tools/sync.sh setup 'D:\mydocuments'`。以后用 `git publish` 或 `git watch`。旧版快捷命令升级后需指定文件夹或重新配置。可用 `git publish 'D:\lunwen' owner/repo` 临时覆盖目标。
