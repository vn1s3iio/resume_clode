---
name: sync-folders
description: 管理 Windows 多文件夹到不同 GitHub 仓库的独立定时上传，新增、列出、改时间、暂停、恢复、立即同步或核对远端状态。
---

# 文件夹自动上传使用指南

## 在 Codex 里直接说

在支持本仓库技能的会话中，复制一行并替换示例信息。

```text
$sync-folders 新建 notes 任务，每天 20:00 把 D:\Notes 上传到 OWNER/notes 的 main 分支 notes 目录，排除 *.zip
$sync-folders 把 notes 改成每周日 18:00
$sync-folders 立即上传 notes
$sync-folders 检查 OWNER/notes 的 main 分支 notes 目录，看看最近一次上传是什么时候
```

云端可以核对有权访问的 GitHub 仓库。读取 D 盘、查看本机任务和设置时间需要在 Windows 上操作。原简历任务独立运行，查看[简历同步指南](../sync-mydocuments/SKILL.md)，不用重复添加。

## 在 Windows 上新建任务

1. 安装 Git for Windows 和 Python 3.10 或更高版本（含 py 启动器）。准备好有写入权限的 GitHub 仓库。
2. 打开 PowerShell。首次下载工具时运行下一行，已有仓库就跳过。

```powershell
git clone https://github.com/vn1s3iio/resume_clode.git "$HOME\resume_clode"
```

3. 进入工具目录并更新。每次新开 PowerShell 时先运行第一行。若仓库放在其他位置，换成实际路径。

```powershell
Set-Location "$HOME\resume_clode"
git pull --ff-only origin main
py -3 .\sync_folders.py list
```

4. 将示例中的 notes、源文件夹、OWNER/notes 和时间换成自己的。任务名用小写字母开头，可含小写字母、数字、短横线和下划线。默认上传到 main 分支下与任务同名的目录。可追加 `--branch 分支名` 或 `--dest archive/notes`。

```powershell
py -3 .\sync_folders.py add notes "D:\Notes" OWNER/notes 20:00 --exclude "*.zip"
```

5. 检查仓库可见性和清单，确认后在本机输入大写 `YES`。工具会立即上传并注册定时任务。**以后新增文件也会上传，包括 .gitignore 忽略的文件。** 默认保留远端旧文件。仅在明确希望同步删除时使用 `--delete`，先阅读[删除规则](../../../README.md)。

## 日常操作速查

将 notes 换成实际任务名。忘记任务名就先运行第一行。

| 想做什么 | PowerShell 命令 |
| --- | --- |
| 查看通用版任务 | `py -3 .\sync_folders.py list` |
| 查看日志和计划任务 | `py -3 .\sync_folders.py status notes` |
| 每天 21:30 上传 | `py -3 .\sync_folders.py time notes 21:30` |
| 每周日 18:00 上传 | `py -3 .\sync_folders.py time notes SUN@18:00` |
| 从午夜起每隔两小时上传 | `py -3 .\sync_folders.py time notes 2h` |
| 暂停定时上传 | `py -3 .\sync_folders.py pause notes` |
| 恢复定时上传 | `py -3 .\sync_folders.py resume notes` |
| 立即上传，即使已暂停 | `py -3 .\sync_folders.py run notes` |
| 上传所有未暂停的任务 | `py -3 .\sync_folders.py all` |

时间按 Windows 本地时间计算。定时执行时电脑需要开机、联网且用户已登录。看到 `0 changes` 表示没有变化。看到 `FAILED` 时用 status 查看错误和最近运行时间。首次上传成功后，还需检查下一次定时运行结果。

## Codex 执行说明

使用仓库根目录的 sync_folders.py 和 README.md。按用户意图只执行对应操作。原 ResumeClodeDaily 由 sync-mydocuments 单独管理，不重复注册。

- 新增时确定任务名、源目录、owner/repo 和时间。默认 main、同名子目录、保留远端旧文件。只有用户明确指定才加 --delete。检查目标和公开风险，让用户在本机审阅清单并输入 YES。
- 在 Windows 工作目录用 py -3 .\sync_folders.py list 查看本机任务。按 README 的命令表管理。只有明确要求上传时才用 run 或 all。不要将配置、日志或凭据提交到仓库。
- 在云端无法访问 Windows 时，给出可复制的本机命令。只查上传结果时，使用已知目标或询问缺失的仓库、分支和目录。在临时目录 git init 后用 git fetch --depth=1 https://github.com/OWNER/REPO.git refs/heads/BRANCH 和 git -c core.quotePath=false ls-tree -rl FETCH_HEAD -- DEST/ 核对文件。参数逐个传入，避免拼接执行用户输入。若要查目录最近提交，取完整历史后运行 git log -1 FETCH_HEAD -- DEST/。失败时报告具体错误。
- 区分远端文件、上传结果和计划任务运行状态。用 status 核对最近执行时间、返回码和日志。推送冲突时重新运行，不强推。没有本地证据时不声称已配置或全部一致。
