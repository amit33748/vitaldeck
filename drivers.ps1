# Finds, downloads and installs driver updates from Windows Update, which matches them to this
# computer's hardware ids and delivers only signed packages. Progress goes to -Out, one fact a line:
#   percent|N    phase|text    done|0 or 1    item|state|driver name
param(
    [ValidateSet('check', 'install')][string]$Mode = 'check',
    [Parameter(Mandatory)][string]$Out,
    # Limits the work to one device; empty means every device.
    [string]$HardwareId = ''
)

$ErrorActionPreference = 'Stop'
$script:items = New-Object System.Collections.ArrayList

function Write-Progress-File([int]$Percent, [string]$Phase, [int]$Done = 0) {
    $lines = @("percent|$Percent", "phase|$Phase", "done|$Done")
    foreach ($item in $script:items) { $lines += "item|$($item.state)|$($item.name)" }
    $temp = "$Out.tmp"
    [IO.File]::WriteAllText($temp, ($lines -join "`n"), (New-Object Text.UTF8Encoding $false))
    Move-Item -LiteralPath $temp -Destination $Out -Force
}

function Get-CacheSize {
    $cache = Join-Path $env:SystemRoot 'SoftwareDistribution\Download'
    $sum = (Get-ChildItem -LiteralPath $cache -Recurse -File -ErrorAction SilentlyContinue |
        Measure-Object -Property Length -Sum).Sum
    if ($sum) { [long]$sum } else { [long]0 }
}

# Runs a blocking Windows Update call on another thread so progress keeps being reported.
function Invoke-WithProgress($Worker, [scriptblock]$Call, [scriptblock]$Report) {
    $shell = [PowerShell]::Create().AddScript($Call).AddArgument($Worker)
    try {
        $handle = $shell.BeginInvoke()
        while (-not $handle.IsCompleted) {
            & $Report
            Start-Sleep -Seconds 1
        }
        $shell.EndInvoke($handle) | Select-Object -Last 1
    } finally {
        $shell.Dispose()
    }
}

try {
    Write-Progress-File 0 'Searching Windows Update for drivers...'
    $session = New-Object -ComObject Microsoft.Update.Session
    $searcher = $session.CreateUpdateSearcher()
    $found = $searcher.Search("IsInstalled=0 and Type='Driver' and IsHidden=0").Updates

    $wanted = @()
    foreach ($update in $found) {
        if ($HardwareId) {
            $id = [string]$update.DriverHardwareID
            if (-not $id -or -not $HardwareId.StartsWith($id, [StringComparison]::OrdinalIgnoreCase)) { continue }
        }
        $wanted += $update
        [void]$script:items.Add(@{ state = 'Found'; name = [string]$update.Title })
    }

    $count = $wanted.Count
    if ($count -eq 0) {
        Write-Progress-File 100 'Windows Update has no newer driver.' 1
        return
    }
    if ($Mode -eq 'check') {
        Write-Progress-File 100 "$count driver update(s) available." 1
        return
    }

    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $admin = (New-Object Security.Principal.WindowsPrincipal $identity).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $admin) {
        Write-Progress-File 0 'Installing drivers needs administrator rights.' 1
        return
    }

    Write-Progress-File 0 'Creating a restore point...'
    $restore = $true
    try {
        Checkpoint-Computer -Description 'Before driver updates' -RestorePointType DEVICE_DRIVER_INSTALL `
            -WarningAction SilentlyContinue
    } catch {
        $restore = $false
    }

    $failed = 0
    $reboot = $false
    for ($i = 0; $i -lt $count; $i++) {
        $update = $wanted[$i]
        $name = $script:items[$i].name
        $base = 100.0 * $i / $count
        $span = 100.0 / $count
        if (-not $update.EulaAccepted) { $update.AcceptEula() }
        $one = New-Object -ComObject Microsoft.Update.UpdateColl
        [void]$one.Add($update)

        try {
            $script:items[$i].state = 'Downloading'
            $downloader = $session.CreateUpdateDownloader()
            $downloader.Updates = $one
            $start = Get-CacheSize
            $size = [double]$update.MaxDownloadSize
            $code = Invoke-WithProgress $downloader { param($d) $d.Download().ResultCode } {
                $part = 0.0
                if ($size -gt 0) { $part = [Math]::Min(0.99, [Math]::Max(0.0, ((Get-CacheSize) - $start) / $size)) }
                Write-Progress-File ([int]($base + $span * 0.7 * $part)) "Downloading $name"
            }
            if ($code -ne 2) { throw "download result $code" }

            $script:items[$i].state = 'Installing'
            $installer = $session.CreateUpdateInstaller()
            $installer.Updates = $one
            $result = Invoke-WithProgress $installer { param($n) $r = $n.Install(); "$($r.ResultCode)|$($r.RebootRequired)" } {
                Write-Progress-File ([int]($base + $span * 0.75)) "Installing $name"
            }
            $parts = "$result".Split('|')
            if ($parts[0] -ne '2') { throw "install result $($parts[0])" }
            if ($parts[1] -eq 'True') { $reboot = $true }
            $script:items[$i].state = 'Installed'
        } catch {
            $script:items[$i].state = 'Failed'
            $failed++
        }
        Write-Progress-File ([int]($base + $span)) "Finished $name"
    }

    $summary = "Installed $($count - $failed) of $count driver update(s)."
    if ($reboot) { $summary += ' Restart the computer to finish.' }
    if (-not $restore) { $summary += ' No restore point could be made.' }
    Write-Progress-File 100 $summary 1
} catch {
    $reason = ($_.Exception.Message -replace '[\r\n|]', ' ')
    Write-Progress-File 0 "Driver update failed: $reason" 1
}
