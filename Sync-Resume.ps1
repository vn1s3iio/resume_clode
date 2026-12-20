param([switch]$Daily)
$ErrorActionPreference = 'Stop'
$homeDir = Join-Path $env:LOCALAPPDATA 'ResumeClode'
New-Item -ItemType Directory -Force -Path $homeDir | Out-Null
$source = 'D:\mydocuments'
$scriptFile = Join-Path $homeDir 'Sync-Resume.ps1'
$git = (Get-Command git.exe).Source
function RunGit {
    & $git @args
    if ($LASTEXITCODE -ne 0) { throw "Git failed ($LASTEXITCODE): $($args[0])" }
}
if ($Daily) {
    $env:GIT_TERMINAL_PROMPT = '0'
    $env:GCM_INTERACTIVE = 'never'
}
function Copy-PublicFolder($from, $to) {
    $dir = Get-Item -LiteralPath $from -Force
    if (!$dir.PSIsContainer -or ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Invalid source directory: $from"
    }
    [IO.Directory]::CreateDirectory($to) | Out-Null
    foreach ($item in Get-ChildItem -LiteralPath $from -Force) {
        if (($item.Attributes -band [IO.FileAttributes]'Hidden,System,ReparsePoint') -or
            $item.Name -match '^(\.git|\.ssh|\.aws|\.env(\..*)?|~\$.*|.*\.(pem|key|pfx|p12|tmp)|id_rsa|id_ed25519|desktop\.ini|Thumbs\.db)$') {
            Write-Host "Skipped: $($item.FullName)"
            continue
        }
        $target = Join-Path $to $item.Name
        if ($item.PSIsContainer) {
            Copy-PublicFolder $item.FullName $target
        } else {
            if ($item.Length -gt 100MB) { throw "Over GitHub size limit: $($item.FullName)" }
            [IO.File]::Copy($item.FullName, $target)
            if (!$Daily) { Write-Host $item.FullName }
            $script:count++
        }
    }
}
$work = Join-Path $homeDir ([guid]::NewGuid().ToString())
try {
    $script:count = 0
    $name = 'mydocuments'
    RunGit clone --quiet --no-checkout --depth 1 --branch main https://github.com/vn1s3iio/resume_clode.git $work
    Push-Location $work
    try {
        RunGit read-tree HEAD
        Copy-PublicFolder $source (Join-Path $work $name)
        if (!$script:count) { throw 'No eligible files. Nothing uploaded.' }
        RunGit -c core.autocrlf=false add --ignore-removal --force -- $name
        if (!$Daily) {
            RunGit -c core.quotePath=false diff --cached --name-status
            Write-Host "PUBLIC: $script:count files from $source and future additions daily at 20:00 to vn1s3iio/resume_clode/mydocuments."
            Write-Host 'This includes Git-ignored files. Check for private data before continuing.'
            if ((Read-Host 'Type YES to publish and schedule') -cne 'YES') { $result = 'Cancelled'; return }
        }
        & $git diff --cached --quiet -- $name
        if ($LASTEXITCODE -eq 1) {
            RunGit -c user.name=ResumeSync -c user.email=vn1s3iio@users.noreply.github.com commit -m 'Update mydocuments'
            RunGit push origin HEAD:main
            $result = 'Uploaded'
        } elseif ($LASTEXITCODE -eq 0) { $result = 'Unchanged' }
        else { throw 'Git diff failed' }
    } finally { Pop-Location }
    if (!$Daily) {
        if ($PSCommandPath -ne $scriptFile) { Copy-Item -LiteralPath $PSCommandPath -Destination $scriptFile -Force }
        $action = New-ScheduledTaskAction -Execute "$PSHOME\powershell.exe" -Argument ('-NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "' + $scriptFile + '" -Daily')
        $trigger = New-ScheduledTaskTrigger -Daily -At '20:00'
        $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
        Register-ScheduledTask -TaskName 'ResumeClodeDaily' -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
        Write-Host 'Installed ResumeClodeDaily'
    }
    Write-Host $result
} catch {
    $result = "Failed: $_"
    throw
} finally {
    Add-Content -LiteralPath (Join-Path $homeDir 'sync.log') -Value "$(Get-Date -Format s) $result" -Encoding UTF8
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
}
