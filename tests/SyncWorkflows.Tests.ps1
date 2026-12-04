# ============================================================================
#  tests/SyncWorkflows.Tests.ps1  -  the vendor-sync bot's App-auth block, pinned.
#
#  vendor-sync.yml runs the nvim, starship and theme syncs as three rows of one
#  matrix (it replaced nvim-sync.yml, starship-sync.yml and theme-sync.yml, which
#  carried three hand-maintained copies of this block). Its auth preamble mints a
#  repo-scoped fleet-App token (#268), then says so out loud when the mint came
#  back empty (#269). Until this file existed nothing read it: the silent degrade
#  this block exists to announce ran for most of a day and was caught by a
#  DIFFERENT repo's weekly sweep, not by this one.
#
#  Text assertions, like RunnerContract.Tests.ps1's over ci.yml — the point is the
#  literal YAML, not a parsed model of it (this suite runs where no YAML parser is
#  a given).
# ============================================================================

BeforeAll {
    $RepoRoot = Split-Path -Parent $PSScriptRoot
    $script:Wf = Get-Content (Join-Path $RepoRoot '.github/workflows/vendor-sync.yml') -Raw

    # The warn block, lifted verbatim: from its leading comment through to the line
    # before the next step at the same indent.
    function Get-WarnBlock {
        param([Parameter(Mandatory)][string]$Yaml)
        $lines = $Yaml -split "`n"
        $hit = $lines | Select-String -SimpleMatch '# Gate on the TOKEN, not on steps.app.outcome' | Select-Object -First 1
        if (-not $hit) { return $null }
        $first = $hit.LineNumber - 1                  # LineNumber is 1-based; $first is the 0-based comment line
        $last = -1
        for ($i = $first + 1; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '^      - uses: ') { $last = $i - 1; break }
        }
        if ($last -lt $first) { return $null }
        ($lines[$first..$last]) -join "`n"
    }
}

Describe 'the fleet-App mint is still the thing being guarded' {
    It 'mints a scoped token that is allowed to fail' {
        # The precondition for #269: continue-on-error is what turns a failed mint into
        # a green run, and is therefore what makes the warning below necessary. It is
        # also what keeps the warn step REACHABLE on the failure path — a failed step
        # without it fails the job, and a bare `if:` implicitly ANDs success() — so the
        # two have to move together.
        $script:Wf | Should -Match 'id: app'
        $script:Wf | Should -Match 'continue-on-error: true'
        $script:Wf | Should -Match 'create-github-app-token@'
    }
    It 'falls back to github.token for both the checkout and the PR' {
        # The two consumers the warning is ABOUT. `|| github.token` is also the standing
        # proof that an unset output is falsy in both branches — the same evaluation the
        # warn step's `if:` relies on.
        ([regex]::Matches($script:Wf, [regex]::Escape('steps.app.outputs.token || github.token'))).Count |
            Should -Be 2
    }
}

Describe 'a degraded run announces itself (#269)' {
    It 'gates on the TOKEN being empty' {
        # The one test that covers BOTH branches: a skipped step and a
        # continue-on-error failure leave outputs empty for the same reason.
        $script:Wf | Should -Match ([regex]::Escape("if: steps.app.outputs.token == ''"))
    }
    It 'does not gate on outcome or conclusion' {
        # `outcome == 'failure'` misses the SKIP; `conclusion` is 'success' in both,
        # which is the useless signal. Either substituted for the token test would
        # restore exactly the blind spot #269 closed. (`outcome` may still be READ — the
        # step passes it through env: to name which branch it was — just not gated on.)
        $script:Wf | Should -Not -Match 'if: steps\.app\.(outcome|conclusion)'
    }
    It 'warns AND writes a step summary, naming the consequence' {
        $block = Get-WarnBlock -Yaml $script:Wf
        $block | Should -Not -BeNullOrEmpty
        $block | Should -Match '::warning::'          # the annotation
        $block | Should -Match 'GITHUB_STEP_SUMMARY'  # and the run's front page
        $block | Should -Match 'BLOCKED'              # the consequence, not just the cause
        $block | Should -Match 'steps\.app\.outcome'  # skipped vs failure, told apart
    }
    # No backticks in a `<_>` name: Pester 5 expands the placeholder by re-parsing the
    # name as an EXPANDABLE string, where a backtick is the escape character — "the `if:`
    # gate" dies with "the string is missing the terminator" before the body ever runs.
    # Pester 6 does not, so this only shows up against the 5.6.1 CI pins.
    It 'never lets the token itself out of the if: gate' {
        # The minted token is masked in logs, but $GITHUB_STEP_SUMMARY is rendered
        # markdown and leaning on the masker there is not a bet worth taking. One
        # mention in the whole block, and it is the gate.
        $block = Get-WarnBlock -Yaml $script:Wf
        ([regex]::Matches($block, 'outputs\.token')).Count | Should -Be 1
    }
    It 'warns BEFORE the checkout' {
        # Load-bearing ordering: a bare `if:` implicitly ANDs success(), so placed after
        # checkout a checkout failure would SKIP the warning in the run that most needs
        # the diagnosis. Before it, nothing can have failed yet.
        $lines = $script:Wf -split "`n"
        $warn = ($lines | Select-String -SimpleMatch '- name: Warn if no App token was minted' |
            Select-Object -First 1).LineNumber
        $checkout = ($lines | Select-String -SimpleMatch '- uses: actions/checkout@' |
            Select-Object -First 1).LineNumber
        $warn | Should -Not -BeNullOrEmpty
        $warn | Should -BeLessThan $checkout
    }
}

Describe 'one workflow carries all three syncs' {
    It 'has a matrix row for <_>' -ForEach 'nvim', 'starship', 'theme' {
        $script:Wf | Should -Match ("(?m)^\s+- asset: " + $_ + "\s*$")
    }
    It 'has exactly one warn block, so there is no copy to drift' {
        ([regex]::Matches($script:Wf, [regex]::Escape('- name: Warn if no App token was minted'))).Count |
            Should -Be 1
    }
}
