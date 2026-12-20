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

## 直接在 Windows PowerShell 中使用

在云端发送上面的提示词，复制回复中的整段命令到 Windows PowerShell 即可。只需 Git for Windows 和目标 GitHub 仓库的写入权限，无需在电脑上安装技能、Python 或另存脚本。目标仓库可以为空，首次推送自动创建分支，无需预建 README。

文件上传到与本地文件夹同名的子目录。同名文件以本地为准，保留远端旧文件。请确认内容适合公开，包括可能被 Git 忽略的文件。持续更新时保持窗口打开，按 Ctrl+C 停止。

## 如何回复

- 用户只问用法时给示例。上传、立即更新均执行一次，只有明确要求监控时才持续运行。示例参数不作默认值。
- “本仓库”取用户发出请求时项目的 GitHub origin。先确定实际 owner/repo，不能用技能所在仓库替代。未指定分支时用 git ls-remote --symref 检查远端 HEAD。确认无分支时默认 main。访问失败不能判为空仓库。无法确定源或目标时只询问缺失信息。
- 云端不能访问 Windows 文件时，说明本次未执行，简述目标和公开风险，直接给一个可整段粘贴的 PowerShell 代码块。只给请求的模式。不要要求用户下载或安装技能、手动克隆、创建 README、配置快捷命令、安装 Bash 或寻找脚本。不要调用本地技能路径、外部脚本或远程代码。
- 用下面的模板填入真实源目录、HTTPS GitHub 仓库 URL 和分支。验证 owner/repo，PowerShell 单引号内的单引号写成两个单引号，不插入凭据。保留过滤、错误处理和临时目录清理。不要强推、删除远端文件或修改全局配置。
- 仅在用户明确要求且能访问真实源目录时直接执行。只在推送成功后报告 Uploaded，Unchanged 表示无变化。监控失败约 30 秒后重试，提示按 Ctrl+C 停止。

## 单次上传模板

```powershell
& {
  $ErrorActionPreference='Stop'
  $src=Get-Item -LiteralPath 'D:\lunwen' -Force
  $url='https://github.com/OWNER/REPO.git'
  $branch='main'
  if (!$src.PSIsContainer -or !$src.Parent -or ($src.Attributes -band 1024) -or $src.Name -notmatch '^[\w][\w .-]*$') { throw 'Invalid folder' }
  function RunGit {
    git @args
    if ($LASTEXITCODE) { throw "Git failed: $($args[0])" }
  }
  function List-Files($dir) {
    foreach ($f in Get-ChildItem -LiteralPath $dir -Force) {
      if (($f.Attributes -band 1030) -or $f.Name -match '^(\.git|\.ssh|\.aws|\.env(\..*)?|\.npmrc|\.netrc|~\$.*|.*\.(pem|key|pfx|p12|tmp)|id_rsa|id_ed25519|desktop\.ini|Thumbs\.db)$') { continue }
      if ($f.PSIsContainer) { List-Files $f.FullName } else { $f }
    }
  }
  function Send-Folder($files) {
    if (!$files) { throw 'No eligible files' }
    $tmp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid())
    RunGit init -q $tmp
    try {
      RunGit check-ref-format --branch $branch | Out-Null
      $heads=RunGit ls-remote --heads $url
      if ($heads) {
        RunGit -C $tmp fetch -q --depth=1 $url "refs/heads/$branch"
        RunGit -C $tmp update-ref HEAD FETCH_HEAD
        RunGit -C $tmp read-tree HEAD
      }
      foreach ($f in $files) {
        if ($f.Length -gt 100MB) { throw "Over 100 MiB: $f" }
        $path=$src.Name+'/'+$f.FullName.Substring($src.FullName.Length+1).Replace('\','/')
        $oid=RunGit -C $tmp hash-object -w --no-filters -- $f.FullName
        RunGit -C $tmp update-index --add --cacheinfo 100644 $oid $path
      }
      git -C $tmp diff --cached --quiet
      if (!$LASTEXITCODE) { 'Unchanged'; return }
      if ($LASTEXITCODE -ne 1) { throw 'Diff failed' }
      RunGit -C $tmp -c user.name=FolderSync -c user.email=foldersync@users.noreply.github.com commit -qm "Update $($src.Name)"
      RunGit -C $tmp push $url "HEAD:refs/heads/$branch"
      'Uploaded'
    } finally { Remove-Item -LiteralPath $tmp -Recurse -Force }
  }
  Send-Folder @(List-Files $src.FullName)
}
```

## 监控模式

生成回复时将上面最后一行调用 `Send-Folder @(List-Files $src.FullName)` 替换为以下循环，保留最外层大括号。直接给出合并后的完整代码，不让用户自行拼接。每 5 秒检查路径、大小和修改时间。

```powershell
  $last=$null
  while ($true) {
    try {
      $files=@(List-Files $src.FullName | Sort-Object FullName)
      $now=($files | ForEach-Object { "$($_.FullName)|$($_.Length)|$($_.LastWriteTimeUtc.Ticks)" }) -join "`n"
      if ($now -cne $last) { Send-Folder $files; $last=$now }
    } catch { Write-Warning "$_"; Start-Sleep 25 }
    Start-Sleep 5
  }
```
