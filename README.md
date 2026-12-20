# 上传与更新 · $sync-folders

## 手动上传或监控 D:\mydocuments

在 Windows PowerShell 中进入本仓库根目录或已安装的技能目录。需要 Git for Windows 和已登录的 GitHub 写入凭据。先检查文件是否适合公开，两个命令都会直接上传到 vn1s3iio/resume_clode 的 main 分支 mydocuments/，包括未被脚本排除的 Git 忽略文件。删除本地文件会保留远端副本。

单次上传（-Daily 复用原任务的非交互执行模式，不注册任务）：

```powershell
powershell.exe -NoProfile -File .\Sync-Resume.ps1 -Daily
```

启动时上传一次，之后递归监控，连续变更停止约 2–4 秒后上传，失败后约 30 秒重试：

```powershell
powershell.exe -NoProfile -File .\Watch-Resume.ps1
```

按 Ctrl+C 停止监控。已有的 ResumeClodeDaily 计划任务不受影响，避免多个上传进程同时运行。


## 一键安装到当前用户的 Codex

Windows 安装 Python 3.10+（含 py 启动器）后，在最新的完整仓库中双击 **Install-Skill.cmd**。已有仓库可先在仓库目录运行 `git pull --ff-only origin main`。首次下载可[获取 ZIP](https://github.com/vn1s3iio/resume_clode/archive/refs/heads/main.zip)，请完整解压，保留 .agents 目录。Linux 云环境在仓库根目录运行 `python3 install_skill.py`。

看到 Installed 或 Already installed 后重新打开 Codex，在其他项目输入 `$sync-folders 查看上传和监控命令`。安装目录为 `~/.agents/skills/sync-folders`。更新时重新运行，旧版如有差异会整体备份到 `~/.agents/sync-folders-backups`。安装只复制技能、脚本和说明，不上传文件或修改计划任务。每个独立环境需分别安装。Windows 定时任务仍须在本机运行。

每个任务将一个 Windows 文件夹递归上传到一个 GitHub 仓库的独立子目录。原有简历任务 ResumeClodeDaily 继续独立运行，无需重装，也不会出现在新工具的 list 中。避免重复上传同一目标。

## 可选的多文件夹定时任务

需要 Git for Windows、Python 3.10+（含 py 启动器）和目标仓库写权限。目标仓库须已创建，可为空。已有提交时请使用已有分支。打开 PowerShell，在已克隆的仓库中运行以下命令。没有本地仓库时先执行 `git clone https://github.com/vn1s3iio/resume_clode.git "$HOME\resume_clode"`。

```powershell
Set-Location "$HOME\resume_clode"
git pull --ff-only origin main
py -3 --version
py -3 .\sync_folders.py list
```

将下面的路径和仓库替换成自己的，按需逐条运行。任务名用小写字母开头，可包含数字、下划线和短横线。时间为 Windows 本地时间，间隔任务从午夜开始计算。

```powershell
py -3 .\sync_folders.py add notes "D:\Notes" OWNER/notes 20:00
py -3 .\sync_folders.py add study "D:\Study" OWNER/study SUN@18:00 --branch main --dest archive/study --exclude "*.zip" --exclude node_modules
py -3 .\sync_folders.py add code "D:\Code" OWNER/projects 2h
```

核对文件清单、目标仓库及可见性，输入 YES 后立即上传并注册计划任务。按 Git 提示在本机登录。**未来新增文件会自动上传，包括被 .gitignore 忽略的文件。** 跳过隐藏、系统、链接、部分凭据和临时文件，详见脚本 SKIP。请将敏感资料放在源目录之外。单个文件超过 100 MiB 会中止任务。排除规则可重复，匹配文件名或用 / 分隔的相对路径。空目录不会上传。

默认保留远端旧文件，同路径内容以本地为准。新增任务时可选 `--delete`，会删除上次同步后本地消失或被排除的文件。远端内容已变时停止删除。源目录为空时停止整个任务。不要让不同电脑或旧任务写入重叠目录。

## 日常管理

在仓库目录执行 `py -3 .\sync_folders.py` 并追加下表参数。

| 参数 | 操作 |
| --- | --- |
| list | 查看本机配置 |
| time notes 21:30 | 修改时间，也支持 MON@09:00 或 3h |
| pause notes / resume notes | 暂停或恢复定时任务 |
| run notes | 立即上传指定任务，包括已暂停的任务 |
| all | 逐个上传未暂停的任务 |
| status notes | 查看最近日志和 Windows 计划任务详情 |

任务使用当前登录用户，电脑需要开机、联网且用户已登录。配置、安装副本、上次文件记录和日志存在 %LOCALAPPDATA%\FolderSync。更新仓库后用 time 重新设置原时间即可刷新对应脚本副本。若首次上传成功但注册失败，修复任务计划程序权限后执行 time 再 resume。定时登录失败时用 run 在本机重新认证。多个任务同时写同一分支可能推送冲突，建议错开时间，失败后重新运行。

云端只能验证有权限读取的远端内容，无法直接操作 Windows D 盘。
