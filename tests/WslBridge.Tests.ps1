# ============================================================================
#  tests/WslBridge.Tests.ps1  -  pure host-layer logic from os/31-wsl-bridge.ps1.
#  The wsl-dependent verbs aren't exercised; the path translation is.
# ============================================================================

BeforeAll {
    $RepoRoot = Split-Path -Parent $PSScriptRoot
    # ConvertTo-WslPath now lives in the Dotfiles module (B7); import it rather than
    # dot-sourcing the wsl-bridge fragment (whose verbs are guarded behind wsl).
    $script:Module = Import-Module (Join-Path $RepoRoot 'powershell/Dotfiles/Dotfiles.psd1') -Force -DisableNameChecking -PassThru
}
AfterAll { if ($script:Module) { Remove-Module $script:Module -Force -ErrorAction SilentlyContinue } }

Describe 'ConvertTo-WslPath' {
    It 'maps a C: path to /mnt/c' {
        ConvertTo-WslPath 'C:\Users\me\src' | Should -Be '/mnt/c/Users/me/src'
    }
    It 'lower-cases the drive letter' {
        ConvertTo-WslPath 'D:\Repo' | Should -Be '/mnt/d/Repo'
    }
    It 'handles a forward-slash drive path' {
        ConvertTo-WslPath 'E:/data/x' | Should -Be '/mnt/e/data/x'
    }
    It 'returns null for a non-drive path (UNC)' {
        ConvertTo-WslPath '\\server\share' | Should -BeNullOrEmpty
    }
    It 'returns null for an already-translated path' {
        ConvertTo-WslPath '/mnt/c/already' | Should -BeNullOrEmpty
    }
}

Describe 'the default WSL distro' {
    BeforeAll {
        $script:Before = $env:DOTFILES_WSL_DISTRO
        # A wsl that says what it was asked for, so the real verbs can be run.
        function global:wsl { "$args" }
        function Test-Cmd { $true }   # the fragment loads only where wsl exists
        . (Join-Path $RepoRoot 'powershell/os/31-wsl-bridge.ps1')
    }
    AfterEach { $env:DOTFILES_WSL_DISTRO = $script:Before }
    AfterAll { Remove-Item Function:\wsl -ErrorAction SilentlyContinue }

    It 'is Kali when nothing is set' {
        foreach ($empty in $null, '', '  ') {
            $env:DOTFILES_WSL_DISTRO = $empty
            Get-DotWslDistro | Should -Be 'kali-linux'
        }
    }
    It 'sends cdwsl, wslip and wslhome to the one in the setting' {
        $env:DOTFILES_WSL_DISTRO = ' Ubuntu-24.04 '
        wslip   | Should -BeLike '-d Ubuntu-24.04*hostname -I'   # a function swallows the --
        wslhome | Should -Be '-d Ubuntu-24.04 --cd ~'
        cdwsl   | Should -BeLike '-d Ubuntu-24.04*'
    }
    It 'leaves a named distro and `kali` alone' {
        $env:DOTFILES_WSL_DISTRO = 'Ubuntu-24.04'
        cdwsl Debian | Should -BeLike '-d Debian*'
        kali         | Should -Be '-d kali-linux'
    }
}

# --- Select-DotHostAddress ----------------------------------------------------
# The bug this exists to stop: on a box with a Hyper-V/WSL virtual switch, the
# naive pick returns a 172.x address on `vEthernet (Default Switch)` that no
# client on the LAN can reach — and it looks perfectly plausible in a printed
# ssh_config, so nothing tells you until the connection times out.
Describe 'Select-DotHostAddress' {
    BeforeAll {
        function script:Addr([string]$Ip, [int]$Index, [bool]$Skip = $false) {
            [pscustomobject]@{ IPAddress = $Ip; InterfaceIndex = $Index; SkipAsSource = $Skip }
        }
        # The real shape measured on a host with the Hyper-V default switch: the
        # virtual switch sorts first, and only the routing table says it is wrong.
        $script:Real = @(
            (Addr '172.26.80.1' 45)   # vEthernet (Default Switch) — no default route
            (Addr '192.168.1.50' 17)  # Ethernet 2 — carries the default route
        )
    }

    It 'prefers the default-route interface over a virtual switch' {
        Select-DotHostAddress -Candidate $script:Real -DefaultRouteInterface @(17) |
            Should -Be '192.168.1.50'
    }
    It 'honours the caller''s ranking when several interfaces have a default route' {
        Select-DotHostAddress -Candidate $script:Real -DefaultRouteInterface @(45, 17) |
            Should -Be '172.26.80.1'
    }
    It 'skips a routed interface that has no address of its own' {
        Select-DotHostAddress -Candidate $script:Real -DefaultRouteInterface @(99, 17) |
            Should -Be '192.168.1.50'
    }
    It 'falls back to the SkipAsSource order on an offline box with no default route' {
        Select-DotHostAddress -Candidate @((Addr '192.168.1.50' 17 $true), (Addr '10.10.0.7' 12)) |
            Should -Be '10.10.0.7'
    }
    It 'never returns a link-local address' {
        Select-DotHostAddress -Candidate @((Addr '169.254.7.7' 3), (Addr '192.168.1.50' 17)) |
            Should -Be '192.168.1.50'
        Select-DotHostAddress -Candidate @((Addr '169.254.7.7' 3)) | Should -BeNullOrEmpty
    }
    It 'returns nothing when there is nothing to pick' {
        Select-DotHostAddress -Candidate @()   | Should -BeNullOrEmpty
        Select-DotHostAddress -Candidate $null | Should -BeNullOrEmpty
    }
}
