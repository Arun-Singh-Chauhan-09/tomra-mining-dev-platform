<#
.SYNOPSIS
    Turns a Windows Server 2022 VM into a GitLab runner that builds the C++
    code with MSVC, so every merge request is checked on Windows too.

.DESCRIPTION
    - Installs Visual Studio 2022 Build Tools (C++ workload) and CMake via winget
    - Downloads gitlab-runner.exe, registers it with tag "windows"
    - Installs it as a Windows service running under a local service account
    Run in an elevated PowerShell 7 session. Idempotent: safe to run again.

.EXAMPLE
    .\Setup-WindowsRunner.ps1 -GitLabUrl http://gitlab.local:8080 -RunnerToken glrt-xxxx
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $GitLabUrl,
    [Parameter(Mandatory)] [string] $RunnerToken,
    [string] $InstallDir = 'C:\GitLab-Runner',
    [string] $RunnerVersion = 'v17.5.0'
)

$ErrorActionPreference = 'Stop'

function Install-WingetPackage {
    param([string] $Id, [string] $Override = '')
    $installed = winget list --id $Id --exact --accept-source-agreements | Select-String $Id
    if ($installed) {
        Write-Information "$Id already installed" -InformationAction Continue
        return
    }
    $wingetArgs = @('install', '--id', $Id, '--exact', '--silent',
        '--accept-package-agreements', '--accept-source-agreements')
    if ($Override) { $wingetArgs += @('--override', $Override) }
    winget @wingetArgs
    if ($LASTEXITCODE -ne 0) { throw "winget install $Id failed ($LASTEXITCODE)" }
}

# 1. Toolchain (winget must already be installed; Server 2022 does not ship it)
Install-WingetPackage -Id 'Microsoft.PowerShell'   # the runner's job shell
Install-WingetPackage -Id 'Kitware.CMake'
Install-WingetPackage -Id 'Git.Git'
Install-WingetPackage -Id 'Microsoft.VisualStudio.2022.BuildTools' `
    -Override '--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'

# 2. Runner binary
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
$exe = Join-Path $InstallDir 'gitlab-runner.exe'
if (-not (Test-Path $exe)) {
    $url = "https://gitlab-runner-downloads.s3.amazonaws.com/$RunnerVersion/binaries/gitlab-runner-windows-amd64.exe"
    Invoke-WebRequest -Uri $url -OutFile $exe -UseBasicParsing
}

# 3. Register (skip if already registered)
$config = Join-Path $InstallDir 'config.toml'
if (-not ((Test-Path $config) -and (Select-String -Path $config -Pattern 'url' -Quiet))) {
    & $exe register --non-interactive `
        --url $GitLabUrl `
        --token $RunnerToken `
        --executor shell `
        --shell pwsh `
        --description "windows-msvc-$env:COMPUTERNAME" `
        --config $config
    if ($LASTEXITCODE -ne 0) { throw 'runner registration failed' }
}

# 4. Service
if (-not (Get-Service -Name 'gitlab-runner' -ErrorAction SilentlyContinue)) {
    & $exe install --working-directory $InstallDir --config $config
    & $exe start
}

Write-Information "Runner ready. Check: Get-Service gitlab-runner" -InformationAction Continue
