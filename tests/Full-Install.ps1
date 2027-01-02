# ============================================================================
#  tests/Full-Install.ps1  -  install everything on a throwaway Windows, check it
#
#  Run by .github/workflows/full-install.yml. It installs every package and wires
#  the profile of whoever runs it, so it refuses anywhere but a GitHub runner.
#  The Pester suite installs nothing; this is the only run that does.
# ============================================================================
[CmdletBinding()]
param()

if ($env:GITHUB_ACTIONS -ne 'true') { throw 'throwaway machines only (not a GitHub runner)' }
$ErrorActionPreference = 'Continue'
$repo = Split-Path -Parent $PSScriptRoot
$log  = Join-Path $env:RUNNER_TEMP 'full-install'
New-Item -ItemType Directory -Force -Path $log | Out-Null
$script:Failures = 0

function Write-Section { param([string]$Title) Write-Host "`n== $Title" }
function Write-Ok      { param([string]$Text)  Write-Host "  ok   $Text" }
function Write-Bad     { param([string]$Text)  Write-Host "  FAIL $Text"; $script:Failures++ }

# The runner handed this process its environment before anything was installed. Read it
# again from the registry, which is what a new window does.
function Update-SessionEnvironment {
    foreach ($scope in 'Machine', 'User') {
        foreach ($var in [Environment]::GetEnvironmentVariables($scope).GetEnumerator()) {
            if ($var.Key -ne 'Path') { Set-Item -LiteralPath "Env:$($var.Key)" -Value $var.Value }
        }
    }
    $env:Path = (@([Environment]::GetEnvironmentVariable('Path', 'User'), [Environment]::GetEnvironmentVariable('Path', 'Machine')) |
        Where-Object { $_ }) -join ';'
}

Write-Section "this machine"
$os = Get-CimInstance Win32_OperatingSystem
Write-Host "  $($os.Caption), build $($os.BuildNumber), $env:PROCESSOR_ARCHITECTURE"

Write-Section 'install.ps1'
pwsh -NoProfile -File (Join-Path $repo 'install.ps1') -NonInteractive *>&1 | Tee-Object -FilePath (Join-Path $log 'first.log')
if ($LASTEXITCODE -eq 0) { Write-Ok 'install.ps1' } else { Write-Bad "install.ps1 exited $LASTEXITCODE" }
# install.ps1 carries on past a package that fails, so read its own summary.
if (Select-String -Path (Join-Path $log 'first.log') -Pattern 'Package install complete - no failures' -Quiet) { Write-Ok 'every package installed' }
else { Write-Bad 'some packages did not install (listed under "item(s) skipped" above)' }
Update-SessionEnvironment

Write-Section 'install.ps1 again changes nothing'
pwsh -NoProfile -File (Join-Path $repo 'install.ps1') -NonInteractive *> (Join-Path $log 'second.log')
$second = Get-Content (Join-Path $log 'second.log')
if ($LASTEXITCODE -eq 0) { Write-Ok 'second run' } else { Write-Bad "second run exited $LASTEXITCODE" }
$again = @($second | Where-Object { $_ -match '^\s*done in \d+s' }).Count
if ($again) { Write-Bad "the second run installed $again package(s) again (second.log)" } else { Write-Ok 'no package was missing' }

Write-Section 'scoop apps, and the kind of build each one is'
$apps = foreach ($json in Get-ChildItem (Join-Path $HOME 'scoop/apps/*/*/install.json') -Force) {
    if ($json.Directory.Name -ne 'current') {
        [pscustomobject]@{ App = $json.Directory.Parent.Name; Build = (Get-Content -LiteralPath $json.FullName -Raw | ConvertFrom-Json).architecture }
    }
}
if (-not $apps) { Write-Bad 'scoop has no record of any app' }
$apps | Group-Object Build | ForEach-Object { Write-Host "  $($_.Name) ($($_.Count)): $($_.Group.App -join ' ')" }

Write-Section 'the tools start'
foreach ($cmd in @(
    'git', 'gh', 'starship', 'zoxide', 'fzf', 'rg', 'fd', 'bat', 'eza', 'delta', 'btm', 'lazygit', 'hyperfine', 'jq', 'yq',
    'fastfetch', 'yazi', 'nvim', 'xh', 'doggo', 'sd', 'glow', 'gum', 'psmux', 'atuin', 'carapace', 'tv', 'mise', 'dust',
    'duf', 'procs', 'ouch', 'viddy', 'navi', 'tokei', 'age', 'croc', 'hexyl', 'gping', 'difft', 'jj', 'lsd', 'watchexec',
    'ast-grep', 'yt-dlp', 'restic', 'tree-sitter', 'php', 'julia', 'java'
)) {
    $found = Get-Command $cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $found) { Write-Bad "$cmd is not on PATH"; continue }
    $ask = if ($cmd -eq 'restic') { 'version' } else { '--version' }
    $out = & $found.Source $ask 2>&1
    if ($LASTEXITCODE -ne 0) { Write-Bad "$cmd $ask exited ${LASTEXITCODE}: $(@($out)[0])" }
}
Write-Ok 'done'

Write-Section 'the profile'
$complaint = pwsh -NoLogo -Command '$global:DotfilesLoadErrors | ForEach-Object { "$_" }' 2>&1
if ($complaint) { Write-Bad "pwsh says: $($complaint -join '; ')" } else { Write-Ok 'pwsh starts without a complaint' }
pwsh -NoLogo -Command 'dotfiles-doctor'
$report = pwsh -NoLogo -Command 'dotfiles-doctor -Json' | Out-String | ConvertFrom-Json
if (-not $report.results) { Write-Bad 'dotfiles-doctor reported nothing' }
foreach ($row in @($report.results | Where-Object Status -eq 'fail')) { Write-Bad "dotfiles-doctor: $($row.Name): $($row.Detail)" }

Write-Section 'Neovim'
nvim --headless '+Lazy! restore' +qa *> (Join-Path $log 'nvim.log')
if ($LASTEXITCODE -ne 0) { Write-Bad "plugin install: $(Get-Content (Join-Path $log 'nvim.log') -Tail 20 | Out-String)" }
$start = nvim --headless (Join-Path $repo 'README.md') +qa 2>&1 | Out-String
if ($start -match 'E\d+:|Error') { Write-Bad "Neovim starts with errors: $start" } else { Write-Ok 'Neovim starts' }

Write-Host "`n$script:Failures failure(s)"
exit [int]($script:Failures -gt 0)
