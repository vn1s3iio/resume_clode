$ErrorActionPreference = 'Stop'
$source = 'D:\mydocuments'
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
    Write-Host "Watching $source -> vn1s3iio/resume_clode/main/mydocuments (Ctrl+C to stop)"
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
            & powershell.exe -NoProfile -File $script -Daily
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
