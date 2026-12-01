<#
.SYNOPSIS
    Deletes old build folders on the Windows runner when free disk gets low.
    Windows twin of ansible/roles/platform/files/runner-cleanup.sh.
    Register as a scheduled task that runs every hour:

    $a = New-ScheduledTaskAction -Execute 'pwsh.exe' -Argument '-File C:\GitLab-Runner\Invoke-BuildCleanup.ps1'
    $t = New-ScheduledTaskTrigger -Once -At 00:15 -RepetitionInterval (New-TimeSpan -Hours 1)
    Register-ScheduledTask -TaskName 'RunnerBuildCleanup' -Action $a -Trigger $t -User 'SYSTEM'
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string] $BuildsDir = 'C:\GitLab-Runner\builds',
    [int] $MinFreePercent = 20,
    [int] $OlderThanDays = 3
)

$ErrorActionPreference = 'Stop'

function Get-FreePercent {
    $drive = Get-PSDrive -Name ($BuildsDir.Substring(0, 1))
    [math]::Round(100 * $drive.Free / ($drive.Used + $drive.Free), 1)
}

$before = Get-FreePercent
if ($before -ge $MinFreePercent) {
    Write-Information "$before% free, nothing to do" -InformationAction Continue
    return
}

Write-Information "Only $before% free, removing builds older than $OlderThanDays days" -InformationAction Continue
$cutoff = (Get-Date).AddDays(-$OlderThanDays)
Get-ChildItem -Path $BuildsDir -Directory -Recurse -Depth 2 |
    Where-Object { $_.LastWriteTime -lt $cutoff -and $_.Name -eq 'build' } |
    ForEach-Object {
        if ($PSCmdlet.ShouldProcess($_.FullName, 'Remove')) {
            Remove-Item -LiteralPath $_.FullName -Recurse -Force
        }
    }

Write-Information "Now $(Get-FreePercent)% free" -InformationAction Continue
