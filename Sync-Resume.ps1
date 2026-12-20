param([switch]$Daily, [string]$Source, [string]$Repo, [string]$Branch)
$ErrorActionPreference = 'Stop'
# Keep previously registered ResumeClodeDaily jobs working.
if (!$PSBoundParameters.ContainsKey('Source') -and !$PSBoundParameters.ContainsKey('Repo') -and !$Branch) {
    $Source = 'D:\mydocuments'
    $Repo = 'vn1s3iio/resume_clode'
    $Branch = 'main'
}
if ($Repo -notmatch '^[a-zA-Z0-9-]+/[a-zA-Z0-9_][a-zA-Z0-9_.-]*$' -or $Repo.EndsWith('.git')) {
    throw 'Expected GitHub owner/repo'
}
if (!$Source) { throw "Missing source directory" }
$folder = Get-Item -LiteralPath $Source -Force
if (!$folder.PSIsContainer -or !$folder.Parent -or ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw 'Select a real subfolder, not a drive root or link'
}
$source = $folder.FullName
$name = $folder.Name
if ($name -notmatch '^[\w][\w .-]*$') { throw 'Unsafe destination folder name' }
if ((Join-Path $env:LOCALAPPDATA 'ResumeClode').StartsWith(($source + [IO.Path]::DirectorySeparatorChar), [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Source contains sync working directory'
}
if (!$Daily -and ($PSBoundParameters.ContainsKey('Source') -or $PSBoundParameters.ContainsKey('Repo'))) {
    throw 'Use -Daily for custom uploads without scheduling'
}

$homeDir = Join-Path $env:LOCALAPPDATA 'ResumeClode'
New-Item -ItemType Directory -Force -Path $homeDir | Out-Null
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
            $item.Name -match '^(\.git|\.ssh|\.aws|\.npmrc|\.netrc|\.env(\..*)?|~\$.*|.*\.(pem|key|pfx|p12|tmp)|id_rsa|id_ed25519|desktop\.ini|Thumbs\.db)$') {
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
    $options = @()
    if ($Branch) {
        RunGit check-ref-format --branch $Branch | Out-Null
        $options = @('--branch', $Branch)
    }
    $script:count = 0
    $url = "https://github.com/$Repo.git"
    $heads = RunGit ls-remote --heads $url
    if ($heads) {
        RunGit clone --quiet --no-checkout --depth 1 @options $url $work
    } else {
        if (!$Branch) { $Branch = 'main' }
        RunGit init -q -b $Branch $work
        RunGit -C $work remote add origin $url
    }
    Push-Location $work
    try {
        $Branch = RunGit symbolic-ref --short HEAD
        Write-Host "Sync $source -> $Repo/$Branch/$name"
        if ($heads) { RunGit read-tree HEAD }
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
            RunGit -c user.name=ResumeSync -c user.email=vn1s3iio@users.noreply.github.com commit -m "Update $name"
            RunGit push origin "HEAD:refs/heads/$Branch"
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
