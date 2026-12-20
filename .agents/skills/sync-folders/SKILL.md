---
name: sync-folders
description: 把指定 Windows 文件夹上传或更新到当前或指定的 GitHub 仓库，支持单次同步和持续监控。
---

## 可以直接发给 Codex 的提示词

```text
$sync-folders 上传 D:\lunwen 到本仓库
$sync-folders 把 E:\项目资料 更新到本仓库，保留远端旧文件
$sync-folders 上传 D:\mydocuments 到 owner/repo 的 main 分支
$sync-folders 监控 D:\lunwen，有变化就自动更新到本仓库
```

## 回复规则

- 上传、立即更新用 git publish。只有明确要求持续监控时用 git watch。只问用法不执行。
- 默认回复只给所选模式的一行命令，使用实际路径和明确的 GitHub owner/repo，用户指定分支时追加分支。PowerShell 参数用单引号包裹，内部单引号加倍。不要输出脚本正文、函数、日志教程或本地技能安装步骤。
- “本仓库”指用户发出请求时的项目，先查其 origin。不要将工具的来源仓库当成目标。缺少必要信息时只问缺失项。示例值不是默认值。
- 不能读取用户电脑时简述尚未上传，提示配置后可在任意目录执行，不要求切换到任何仓库。仅在首次使用、用户询问配置或命令不可用时补充一次性配置。明确提醒文件公开风险，监控时提示 Ctrl+C 停止。
- 仅在用户要求且可以读取真实源目录、已核实快捷命令及目标时执行。不得强推。Uploaded 表示推送成功，Unchanged 表示无变化，Watching 只代表开始监控。

## 一次配置，全局使用

Windows PowerShell 中运行一次，需要 Git for Windows。已有 skills_clode 时先在该仓库更新，再运行 `.\setup.cmd`。

```powershell
git clone --depth 1 https://github.com/vn1s3iio/skills_clode.git
.\skills_clode\setup.cmd
```

配置会把运行文件复制到当前用户的 `~/.local/share/sync-folders` 并注册两个全局 Git 命令。无需保留克隆目录。之后在任意目录运行，显式指定目标仓库。已有同名仓库级别名会优先于全局设置。

## 上传一次

```powershell
git publish 'D:\lunwen' vn1s3iio/full_speed_sensorless_clode
```

## 监控更新

```powershell
git watch 'D:\lunwen' vn1s3iio/full_speed_sensorless_clode
```

启动后先同步一次，按 Ctrl+C 停止。需要目标仓库的写入权限。默认使用远端默认分支，空仓库首次推送创建 main，无需 README。指定分支时把分支名追加在仓库后面。文件放在同名子目录，远端旧文件保留。请先检查公开风险，包括 Git 忽略的文件。
