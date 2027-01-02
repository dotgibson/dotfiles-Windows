# ============================================================================
#  tests/Install.Tests.ps1  -  install.ps1 helpers (dot-sourced library-only).
# ============================================================================

BeforeAll {
    $RepoRoot = Split-Path -Parent $PSScriptRoot
    $env:DOTFILES_INSTALL_LIBONLY = '1'
    . (Join-Path $RepoRoot 'install.ps1')
    . (Join-Path $PSScriptRoot '_TestHelpers.ps1')
    $script:Tmp = New-DotTestTempDir -Prefix 'lnktest'
}
AfterAll {
    if ($script:Tmp -and (Test-Path $script:Tmp)) { Remove-Item $script:Tmp -Recurse -Force -ErrorAction SilentlyContinue }
    Remove-Item Env:DOTFILES_INSTALL_LIBONLY -ErrorAction SilentlyContinue
}

Describe 'Test-SymlinkCurrent' {
    BeforeAll {
        $script:Target = Join-Path $script:Tmp 'target.txt'; 'hi' | Set-Content $script:Target
        $script:Other  = Join-Path $script:Tmp 'other.txt';  'no' | Set-Content $script:Other
        $script:Link   = Join-Path $script:Tmp 'link.txt'
    }
    It 'is false when the link does not exist' {
        Test-SymlinkCurrent -Link $script:Link -Target $script:Target | Should -BeFalse
    }
    It 'is true for a symlink pointing at the target' {
        New-Item -ItemType SymbolicLink -Path $script:Link -Target $script:Target -Force | Out-Null
        Test-SymlinkCurrent -Link $script:Link -Target $script:Target | Should -BeTrue
    }
    It 'is false when the symlink points elsewhere' {
        Test-SymlinkCurrent -Link $script:Link -Target $script:Other | Should -BeFalse
    }
    It 'is false for a real (non-link) file' {
        Test-SymlinkCurrent -Link $script:Target -Target $script:Target | Should -BeFalse
    }
}

Describe 'Get-DotWindowsNotice' {
    It 'says nothing on Windows 11 (build <_>)' -ForEach @(22000, 26200) {
        Get-DotWindowsNotice -Build $_ | Should -BeNullOrEmpty
    }
    It 'names the build and the supported version on an older Windows' {
        Get-DotWindowsNotice -Build 19045 | Should -Match '19045.*Windows 11'
    }
    It 'uses the same floor as configuration.dsc.yaml' {
        $dsc = Get-Content (Join-Path (Split-Path -Parent $PSScriptRoot) 'configuration.dsc.yaml') -Raw
        $floor = [int][regex]::Match($dsc, "MinVersion: '10\.0\.(\d+)'").Groups[1].Value
        $floor | Should -BeGreaterThan 0
        Get-DotWindowsNotice -Build $floor       | Should -BeNullOrEmpty
        Get-DotWindowsNotice -Build ($floor - 1) | Should -Not -BeNullOrEmpty
    }
}

Describe 'Test-CopyCurrent' {
    BeforeEach {
        $script:Cc = Join-Path $script:Tmp ('cc-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force -Path $script:Cc | Out-Null
    }
    AfterEach { Remove-Item $script:Cc -Recurse -Force -ErrorAction SilentlyContinue }

    It 'is false when the link does not exist' {
        $t = Join-Path $script:Cc 't.txt'; 'hi' | Set-Content $t
        Test-CopyCurrent -Link (Join-Path $script:Cc 'missing.txt') -Target $t | Should -BeFalse
    }
    It 'is true when a file copy matches the target byte-for-byte' {
        $t = Join-Path $script:Cc 't.txt'; 'same content' | Set-Content $t
        $l = Join-Path $script:Cc 'l.txt'; Copy-Item $t $l
        Test-CopyCurrent -Link $l -Target $t | Should -BeTrue
    }
    It 'is false when the file copy differs from the target' {
        $t = Join-Path $script:Cc 't.txt'; 'original' | Set-Content $t
        $l = Join-Path $script:Cc 'l.txt'; 'edited'   | Set-Content $l
        Test-CopyCurrent -Link $l -Target $t | Should -BeFalse
    }
    It 'is false when one side is a file and the other a directory' {
        $t = Join-Path $script:Cc 't.txt'; 'x' | Set-Content $t
        $d = Join-Path $script:Cc 'dir'; New-Item -ItemType Directory -Force -Path $d | Out-Null
        Test-CopyCurrent -Link $d -Target $t | Should -BeFalse
    }
    It 'is true for two directory trees with identical content' {
        $src = Join-Path $script:Cc 'src'; $dst = Join-Path $script:Cc 'dst'
        New-Item -ItemType Directory -Force -Path (Join-Path $src 'sub') | Out-Null
        'a' | Set-Content (Join-Path $src 'a.txt'); 'b' | Set-Content (Join-Path $src 'sub/b.txt')
        Copy-Item $src $dst -Recurse
        Test-CopyCurrent -Link $dst -Target $src | Should -BeTrue
    }
    It 'is false when a nested file differs' {
        $src = Join-Path $script:Cc 'src'; $dst = Join-Path $script:Cc 'dst'
        New-Item -ItemType Directory -Force -Path (Join-Path $src 'sub') | Out-Null
        'a' | Set-Content (Join-Path $src 'a.txt'); 'b' | Set-Content (Join-Path $src 'sub/b.txt')
        Copy-Item $src $dst -Recurse
        'changed' | Set-Content (Join-Path $dst 'sub/b.txt')
        Test-CopyCurrent -Link $dst -Target $src | Should -BeFalse
    }
    It 'is false when the destination tree has an extra file' {
        $src = Join-Path $script:Cc 'src'; $dst = Join-Path $script:Cc 'dst'
        New-Item -ItemType Directory -Force -Path $src | Out-Null
        'a' | Set-Content (Join-Path $src 'a.txt')
        Copy-Item $src $dst -Recurse
        'extra' | Set-Content (Join-Path $dst 'extra.txt')
        Test-CopyCurrent -Link $dst -Target $src | Should -BeFalse
    }
    It 'is false when only an EMPTY subdirectory is added (no file changes)' {
        $src = Join-Path $script:Cc 'src'; $dst = Join-Path $script:Cc 'dst'
        New-Item -ItemType Directory -Force -Path $src | Out-Null
        'a' | Set-Content (Join-Path $src 'a.txt')
        Copy-Item $src $dst -Recurse
        New-Item -ItemType Directory -Force -Path (Join-Path $dst 'emptydir') | Out-Null
        Test-CopyCurrent -Link $dst -Target $src | Should -BeFalse
    }
}

Describe 'Get-InstallSummaryLines' {
    It 'renders all four tally categories' {
        $lines = Get-InstallSummaryLines -Stats ([ordered]@{ linked = 3; copied = 0; skipped = 2; backedup = 1 })
        # Exact, ordered output — covers the previously-unchecked 'copied' line and
        # the 'skipped' "(already correct)" suffix, not just three loose substrings.
        $lines | Should -Be @(
            'linked   : 3'
            'copied   : 0'
            'skipped  : 2  (already correct)'
            'backed up: 1'
        )
    }
}

Describe 'Get-DotLogsToPrune' {
    BeforeAll {
        # 13 fake logs with increasing timestamps; newest should be kept.
        $script:Logs = 1..13 | ForEach-Object {
            [pscustomobject]@{ Name = "install-$_.log"; FullName = "C:\logs\install-$_.log"; LastWriteTime = (Get-Date).AddMinutes($_) }
        }
    }
    It 'returns nothing when at or under the keep count' {
        Get-DotLogsToPrune ($script:Logs | Select-Object -First 5) -Keep 10 | Should -BeNullOrEmpty
    }
    It 'prunes everything except the newest Keep' {
        $pruned = Get-DotLogsToPrune $script:Logs -Keep 10
        @($pruned).Count | Should -Be 3
        # the three OLDEST (smallest minute offsets) are the ones pruned
        ($pruned.Name | Sort-Object) | Should -Be @('install-1.log', 'install-2.log', 'install-3.log')
    }
    It 'handles an empty/null input' {
        Get-DotLogsToPrune @()   -Keep 10 | Should -BeNullOrEmpty
        Get-DotLogsToPrune $null -Keep 10 | Should -BeNullOrEmpty
    }
}

Describe 'Get-DotRedactedTranscript' {
    It 'redacts a line carrying a secret and keeps ordinary lines' {
        $out = Get-DotRedactedTranscript @('cd C:\src', 'export GH_TOKEN=ghp_secret', 'll -a')
        ($out -join "`n") | Should -Match 'cd C:\\src'
        ($out -join "`n") | Should -Match 'll -a'
        ($out -join "`n") | Should -Match '<redacted'
        ($out -join "`n") | Should -Not -Match 'ghp_secret'
    }
    It 'returns empty for empty input' {
        Get-DotRedactedTranscript @() | Should -BeNullOrEmpty
    }
}

Describe 'Get-InstallUsage' {
    It 'documents every public switch' {
        $u = (Get-InstallUsage) -join "`n"
        foreach ($flag in '-SkipPackages', '-DryRun', '-NonInteractive', '-Yes', '-Help') {
            $u | Should -Match ([regex]::Escape($flag))
        }
    }
}

Describe 'Test-CanSymlink' {
    # The capability matrix. The bug this guards: Developer Mode alone used to
    # return $true on Windows PowerShell 5.1, whose New-Item does NOT pass
    # SYMBOLIC_LINK_FLAG_ALLOW_UNPRIVILEGED_CREATE — so every link threw AFTER
    # Link-Item had already moved the user's real config to a .bak.
    It 'is true for an administrator regardless of edition or Developer Mode' {
        Test-CanSymlink -Edition 'Desktop' -IsAdminOverride $true -DevModeOverride 0 | Should -BeTrue
        Test-CanSymlink -Edition 'Core'    -IsAdminOverride $true -DevModeOverride 0 | Should -BeTrue
    }
    It 'is true for Developer Mode on pwsh 7 (Core) without admin' {
        Test-CanSymlink -Edition 'Core' -IsAdminOverride $false -DevModeOverride 1 | Should -BeTrue
    }
    It 'is FALSE for Developer Mode on Windows PowerShell 5.1 without admin' {
        Test-CanSymlink -Edition 'Desktop' -IsAdminOverride $false -DevModeOverride 1 | Should -BeFalse
    }
    It 'is false with neither admin nor Developer Mode' {
        Test-CanSymlink -Edition 'Core'    -IsAdminOverride $false -DevModeOverride 0 | Should -BeFalse
        Test-CanSymlink -Edition 'Desktop' -IsAdminOverride $false -DevModeOverride 0 | Should -BeFalse
    }
}

Describe 'dangling symlink handling' {
    It 'Test-Path SEES a dangling symlink, so the backup gate is not fooled' {
        # Pins the platform behaviour Link-Item's backup gate relies on. Contrary to
        # the POSIX intuition (where -e follows the link and a broken one is false),
        # Windows Test-Path reports the reparse point itself, so a dead link is
        # backed up and replaced like any other file. If a future PowerShell ever
        # changes this, the backup gate silently stops firing — hence the guard.
        $gone = Join-Path $script:Tmp 'vanished.txt'; 'bye' | Set-Content $gone
        $dangling = Join-Path $script:Tmp 'dangling.txt'
        New-Item -ItemType SymbolicLink -Path $dangling -Target $gone -Force | Out-Null
        Remove-Item -LiteralPath $gone -Force

        Test-Path -LiteralPath $dangling | Should -BeTrue
        Test-SymlinkCurrent -Link $dangling -Target (Join-Path $script:Tmp 'target.txt') | Should -BeFalse
        Remove-Item -LiteralPath $dangling -Force -ErrorAction SilentlyContinue
    }
}

Describe 'Link-Item failure handling' {
    # Regression guard for the ordering bug: the catch block used to restore the
    # backup FIRST, then attempt the copy fallback — which deleted the just-restored
    # original to make room. If that copy also failed, the user was left with neither
    # the original nor the .bak, while the error claimed it "has been restored".
    It 'attempts the copy fallback before consuming the backup' {
        $RepoRoot = Split-Path -Parent $PSScriptRoot
        $src = Get-Content (Join-Path $RepoRoot 'install.ps1') -Raw

        # Isolate Link-Item's catch block and assert the fallback precedes the restore.
        $catch = [regex]::Match($src, '(?s)\}\s*catch\s*\{\s*\$failure = \$_.*?\n\}').Value
        $catch | Should -Not -BeNullOrEmpty -Because 'Link-Item should have a catch that captures $failure'

        $fallbackAt = $catch.IndexOf('falling back to copy')
        $restoreAt  = $catch.IndexOf('restored $Link from backup')
        $fallbackAt | Should -BeGreaterThan -1
        $restoreAt  | Should -BeGreaterThan -1
        $fallbackAt | Should -BeLessThan $restoreAt -Because 'the backup is the last resort and must survive the fallback attempt'
    }
    It 'only restores when nothing was wired' {
        $RepoRoot = Split-Path -Parent $PSScriptRoot
        $src = Get-Content (Join-Path $RepoRoot 'install.ps1') -Raw
        $src | Should -Match '\$wired\s*=\s*\$false'
        $src | Should -Match 'if \(-not \$wired\)'
    }
    It 'does not claim a restore it cannot verify' {
        # The old message was unconditional. It must now depend on what is on disk.
        $RepoRoot = Split-Path -Parent $PSScriptRoot
        $src = Get-Content (Join-Path $RepoRoot 'install.ps1') -Raw
        $src | Should -Not -Match "Your original file \(if any\) has been restored"
        $src | Should -Match 'restore it by hand'
    }
}

Describe 'Set-ZebarStartup' {
    BeforeEach {
        $script:DryRun = $false
        $script:Zb = Join-Path $script:Tmp ('zb-' + [guid]::NewGuid().ToString('N') + '/zebar/settings.json')
    }
    It 'points a box with no settings at the pack, widget and preset the repo ships' {
        Set-ZebarStartup -Path $script:Zb
        $cfg = @((Get-Content $script:Zb -Raw | ConvertFrom-Json).startupConfigs)
        $cfg.Count | Should -Be 1
        $repo = Split-Path -Parent $PSScriptRoot
        $pack = Get-Content (Join-Path $repo 'desktop/zebar/vanilla-clear/zpack.json') -Raw | ConvertFrom-Json
        $cfg[0].pack   | Should -Be $pack.name
        $cfg[0].widget | Should -BeIn $pack.widgets.name
        $cfg[0].preset | Should -BeIn $pack.widgets[0].presets.name
        [System.IO.File]::ReadAllBytes($script:Zb)[0] | Should -Be ([byte][char]'{') -Because 'Zebar rejects a BOM'
    }
    It "replaces Zebar's own first-run default" {
        New-Item -ItemType Directory -Force -Path (Split-Path $script:Zb) | Out-Null
        '{"startupConfigs":[{"pack":"glzr-io.starter","widget":"with-glazewm","preset":"default"}]}' | Set-Content $script:Zb
        Set-ZebarStartup -Path $script:Zb
        (Get-Content $script:Zb -Raw | ConvertFrom-Json).startupConfigs[0].pack | Should -Be 'vanilla-clear'
    }
    It 'leaves <Case> alone' -ForEach @(
        @{ Case = 'another widget';        Json = '{"startupConfigs":[{"pack":"mine","widget":"a","preset":"b"}]}' }
        @{ Case = 'a deliberately empty list'; Json = '{"startupConfigs":[]}' }
        @{ Case = 'the sample beside another'; Json = '{"startupConfigs":[{"pack":"glzr-io.starter"},{"pack":"mine"}]}' }
        @{ Case = 'a file it cannot parse'; Json = '{ not json' }
    ) {
        New-Item -ItemType Directory -Force -Path (Split-Path $script:Zb) | Out-Null
        Set-Content $script:Zb $Json -NoNewline
        Set-ZebarStartup -Path $script:Zb
        Get-Content $script:Zb -Raw | Should -BeExactly $Json
    }
    It 'writes nothing in a dry run' {
        $script:DryRun = $true
        Set-ZebarStartup -Path $script:Zb
        Test-Path $script:Zb | Should -BeFalse
    }
}

Describe 'install.ps1 step counter' {
    It 'declares a StepTotal matching the number of Write-Step calls' {
        # Guards the "[6/5]" off-by-one: StepTotal was 5 while Write-Step was called
        # six times, so the final section rendered as [6/5] — the last thing a user
        # sees before the summary. AST-derived so adding a step can't silently drift.
        $RepoRoot = Split-Path -Parent $PSScriptRoot
        $path = Join-Path $RepoRoot 'install.ps1'
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)

        $calls = $ast.FindAll({
            param($n)
            $n -is [System.Management.Automation.Language.CommandAst] -and
            $n.GetCommandName() -eq 'Write-Step'
        }, $true)

        $assign = $ast.FindAll({
            param($n)
            $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
            $n.Left.Extent.Text -eq '$script:StepTotal'
        }, $true)

        $assign.Count | Should -Be 1 -Because 'StepTotal should be declared exactly once'
        [int]$assign[0].Right.Extent.Text | Should -Be $calls.Count
    }
}
