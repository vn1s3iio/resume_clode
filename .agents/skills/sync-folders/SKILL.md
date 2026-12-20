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

## 回复规则

- 上传、立即更新用 git publish。只有明确要求持续监控时用 git watch。只问用法不执行。
- 默认回复只给所选模式的一行命令，使用实际路径和明确的 GitHub owner/repo，用户指定分支时追加分支。PowerShell 参数用单引号包裹，内部单引号加倍。不要输出脚本正文、函数、日志教程或本地技能安装步骤。
- “本仓库”指用户发出请求时的项目，先查其 origin。不要把存放工具的 resume_clode 当成默认目标。缺少必要信息时只问缺失项。示例值不是默认值。
- 不能读取用户电脑时简述尚未上传，并提示在已配置的 resume_clode 目录执行。仅在首次使用、用户询问配置或命令不可用时补充一次性配置。明确提醒文件公开风险，监控时提示 Ctrl+C 停止。
- 仅在用户要求且可以读取真实源目录、已核实快捷命令及目标时执行。不得强推。Uploaded 表示推送成功，Unchanged 表示无变化，Watching 只代表开始监控。

## 首次配置

在 Windows PowerShell 中运行一次，需要 Git for Windows。已有 resume_clode 时跳过克隆，在仓库根目录先运行 `git pull --ff-only origin main`，再运行 `.\setup.cmd`。

```powershell
git clone https://github.com/vn1s3iio/resume_clode.git
cd resume_clode
.\setup.cmd
```

配置只在这个副本内生效，无需安装本地 Codex、技能或 Python。以后在该目录运行下列命令之一。把示例仓库换成实际目标。

## 上传一次

```powershell
git publish 'D:\lunwen' vn1s3iio/full_speed_sensorless_clode
```

## 监控更新

```powershell
git watch 'D:\lunwen' vn1s3iio/full_speed_sensorless_clode
```

启动后先同步一次，按 Ctrl+C 停止。需要目标仓库的写入权限。默认使用远端默认分支，空仓库首次推送创建 main，无需 README。指定分支时把分支名追加在仓库后面。文件放在同名子目录，远端旧文件保留。请先检查公开风险，包括 Git 忽略的文件。
