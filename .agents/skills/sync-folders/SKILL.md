---
name: sync-folders
description: 管理 Windows 多文件夹到不同 GitHub 仓库的独立定时上传，新增、列出、改时间、暂停、恢复、立即同步或核对远端状态。
---

使用仓库根目录的 sync_folders.py 和 README.md。按用户意图只执行对应操作。原 ResumeClodeDaily 由 sync-mydocuments 单独管理，不重复注册。

- 新增时确定任务名、源目录、owner/repo 和时间。默认 main、同名子目录、保留远端旧文件。只有用户明确指定才加 --delete。检查目标和公开风险，让用户在本机审阅清单并输入 YES。
- 在 Windows 工作目录用 py -3 .\sync_folders.py list 查看本机任务。按 README 的命令表管理。只有明确要求上传时才用 run 或 all。不要将配置、日志或凭据提交到仓库。
- 在云端无法访问 Windows 时，给出可复制的本机命令。只查上传结果时，使用已知目标或询问缺失的仓库、分支和目录。在临时目录 git init 后用 git fetch --depth=1 https://github.com/OWNER/REPO.git refs/heads/BRANCH 和 git -c core.quotePath=false ls-tree -rl FETCH_HEAD -- DEST/ 核对文件。参数逐个传入，避免拼接执行用户输入。若要查目录最近提交，取完整历史后运行 git log -1 FETCH_HEAD -- DEST/。失败时报告具体错误。
- 区分远端文件、上传结果和计划任务运行状态。用 status 核对最近执行时间、返回码和日志。推送冲突时重新运行，不强推。没有本地证据时不声称已配置或全部一致。
