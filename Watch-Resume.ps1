param([string]$Source, [string]$Repo, [string]$Branch)
$ErrorActionPreference = 'Stop'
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

$script = Join-Path $PSScriptRoot 'Sync-Resume.ps1'
$watcher = [IO.FileSystemWatcher]::new($source)
$watcher.IncludeSubdirectories = $true
$ids = @()
try {
    foreach ($eventName in 'Created','Changed','Renamed','Deleted','Error') {
        $id = "Resume-$([guid]::NewGuid())"
        Register-ObjectEvent -InputObject $watcher -EventName $eventName -SourceIdentifier $id
        $ids += $id
    }
    $watcher.EnableRaisingEvents = $true
    $options = @()
    if ($Branch) { $options = @('-Branch', $Branch) }
    Write-Host "Watching $source -> $Repo (Ctrl+C to stop)"
    $pending = $true
    while ($true) {
        Start-Sleep -Seconds 2
        $events = @(Get-Event | Where-Object { $_.SourceIdentifier -in $ids })
        if ($events.Count) {
            $events | Remove-Event
            $pending = $true
            continue
        }
        if ($pending) {
            # A separate process isolates Daily's non-interactive Git settings.
            & powershell.exe -NoProfile -File $script -Daily -Source $source -Repo $Repo @options
            if ($LASTEXITCODE -eq 0) {
                $pending = $false
            } else {
                Write-Warning 'Upload failed. Retrying in 30 seconds.'
                Start-Sleep -Seconds 30
            }
        }
    }
} finally {
    $watcher.Dispose()
    foreach ($id in $ids) {
        Unregister-Event -SourceIdentifier $id
        Remove-Event -SourceIdentifier $id -ErrorAction SilentlyContinue
    }
}
