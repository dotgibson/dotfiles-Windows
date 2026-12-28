# ============================================================================
#  tests/SshNest.Tests.ps1  -  Test-SshInteractive (os/30-windows.ps1).
#  The pwsh `ssh` wrapper marks only an INTERACTIVE login as nested. A wrong
#  "no" makes a tmux kept on the far side compete for C-a and show a second bar.
#  Same cases as Core's zsh classifier (dotgibson/dotfiles-core#1318).
#  The fragment auto-launches psmux at load, so the function is lifted out of
#  its AST instead of dot-sourcing the whole file.
# ============================================================================

BeforeAll {
    $RepoRoot = Split-Path -Parent $PSScriptRoot
    $path = Join-Path $RepoRoot 'powershell/os/30-windows.ps1'
    $tok = $null; $err = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tok, [ref]$err)
    $fn = $ast.FindAll({
            param($n)
            $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Test-SshInteractive'
        }, $true) | Select-Object -First 1
    . ([scriptblock]::Create($fn.Extent.Text))
    $ssh = $ast.FindAll({
            param($n)
            $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'ssh'
        }, $true) | Select-Object -First 1
    $script:SshBody = $ssh.Extent.Text
    $script:PsmuxConf = Get-Content -Raw (Join-Path $RepoRoot 'psmux/psmux.conf')
}

Describe 'psmux stays in charge during ssh' {
    It 'never hides the bar or takes the prefix from the ssh wrapper' {
        $SshBody | Should -Not -BeNullOrEmpty
        $SshBody | Should -Not -Match "'status'|'prefix'|'key-table'"
    }
    It 'keeps the bar up when F12 hands the keys over' {
        $f12 = @($PsmuxConf -split "`n" | Where-Object { $_ -match '^bind -T \S+\s+F12' })
        $f12.Count | Should -Be 2
        $f12 -join "`n" | Should -Not -Match 'status'
    }
}

Describe 'Test-SshInteractive' {
    It 'treats <Line> as an interactive login' -ForEach @(
        @{ Line = 'host' }, @{ Line = 'user@host' }, @{ Line = '-p 22 host' }, @{ Line = '-p22 host' },
        @{ Line = '-A -i k host' }, @{ Line = '-J jump host' }, @{ Line = '-t host tmux a' },
        @{ Line = '-- host' }, @{ Line = '-o Port=2 host' }, @{ Line = '-L 8080:localhost:80 host' }
    ) {
        Test-SshInteractive ([string[]]($Line -split ' ')) | Should -BeTrue
    }

    It 'leaves <Line> alone' -ForEach @(
        @{ Line = 'host uptime' }, @{ Line = '-N -L 1:a:2 host' }, @{ Line = '-T host' }, @{ Line = '-f host' },
        @{ Line = '-W h:22 jump' }, @{ Line = '-O check host' }, @{ Line = '-G host' }, @{ Line = '-V' },
        @{ Line = '-p 22' }
    ) {
        Test-SshInteractive ([string[]]($Line -split ' ')) | Should -BeFalse
    }

    It 'leaves a bare `ssh` alone' {
        Test-SshInteractive @() | Should -BeFalse
    }
}
