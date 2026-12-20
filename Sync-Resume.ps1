param([switch]$Daily)
$ErrorActionPreference = 'Stop'
$homeDir = Join-Path $env:LOCALAPPDATA 'ResumeClode'
New-Item -ItemType Directory -Force -Path $homeDir | Out-Null
$config = Join-Path $homeDir 'source.txt'
$scriptFile = Join-Path $homeDir 'Sync-Resume.ps1'
$git = (Get-Command git.exe).Source
function RunGit {
    & $git @args
    if ($LASTEXITCODE -ne 0) { throw "Git failed ($LASTEXITCODE): $($args[0])" }
}
if ($Daily) {
    $source = Get-Content -LiteralPath $config -Encoding UTF8 -First 1
    $env:GIT_TERMINAL_PROMPT = '0'
    $env:GCM_INTERACTIVE = 'never'
} else {
    Add-Type -AssemblyName System.Windows.Forms
    $picker = New-Object System.Windows.Forms.OpenFileDialog
    $picker.InitialDirectory = 'D:\mydocuments'
    $picker.Filter = 'Resume|*.pdf;*.docx;*.doc;*.md;*.tex'
    $picker.Title = 'Select ONE resume for daily PUBLIC upload to vn1s3iio/resume_clode'
    if ($picker.ShowDialog() -ne 'OK') { return }
    $source = $picker.FileName
    Write-Host "Public upload now and daily at 20:00 from $source"
    if ((Read-Host 'Type YES to publish this file and its future versions') -cne 'YES') { return }
}
$work = Join-Path $homeDir ([guid]::NewGuid().ToString())
try {
    $file = Get-Item -LiteralPath $source
    if ($file.Length -eq 0 -or $file.Extension -notin '.pdf','.docx','.doc','.md','.tex' -or $file.Name.StartsWith('~$')) { throw 'Invalid resume' }
    $name = 'resume' + $file.Extension.ToLowerInvariant()
    RunGit clone --quiet --depth 1 --branch main https://github.com/vn1s3iio/resume_clode.git $work
    Push-Location $work
    try {
        Copy-Item -LiteralPath $source -Destination $name -Force
        RunGit add -- $name
        & $git diff --cached --quiet -- $name
        if ($LASTEXITCODE -eq 1) {
            RunGit -c user.name=ResumeSync -c user.email=vn1s3iio@users.noreply.github.com commit -m 'Update resume' -- $name
            RunGit push origin HEAD:main
            $result = 'Uploaded'
        } elseif ($LASTEXITCODE -eq 0) { $result = 'Unchanged' }
        else { throw 'Git diff failed' }
    } finally { Pop-Location }
    if (!$Daily) {
        if ($PSCommandPath -ne $scriptFile) { Copy-Item -LiteralPath $PSCommandPath -Destination $scriptFile -Force }
        Set-Content -LiteralPath $config -Value $source -Encoding UTF8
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
