# Changelog

All notable changes to this repo. Format loosely follows
[Keep a Changelog](https://keepachangelog.com/); this is a personal dotfiles repo,
so entries are grouped by theme rather than strict semver releases.

## [Unreleased]

### Added

- **A weekly test that installs everything** (`tests/Full-Install.ps1`,
  `.github/workflows/full-install.yml`). CI used to lint the install scripts and never run them.
  This runs `install.ps1` on a clean Windows PC, Intel/AMD and ARM, then a second time, and
  starts the programs, the profile, psmux and Neovim. It also runs on pull requests that change
  the packages or the install scripts. GitHub's ARM machine has no winget, so the winget apps are
  tested on Intel/AMD only.

### Fixed

- **gum was the wrong program** (`packages/scoopfile.json`). In scoop, `gum` is a wrapper for
  Gradle and Maven. Charm's gum, which the install prompts use, is `charm-gum`. If a PC has the
  wrong one, `scoop uninstall gum` removes it.
- **An app that is already there no longer counts as failed** (`packages/Install-Packages.ps1`).
  winget's list leaves out apps another installer put there, such as Zebar, which comes with
  GlazeWM. The install then tried them on every run and reported a failure every time.

## [v1.9.0] - 2027-01-01

### Changed

- **During ssh, psmux stays in charge** (`powershell/os/30-windows.ps1`, `psmux/psmux.conf`,
  `ssh/config`). Its bar no longer disappears and `C-a` stays its prefix, so new panes and
  windows open on Windows, not on the server. This replaces v1.8.2's hand-over, which hid
  the bar for every ssh login (dotgibson/dotfiles-core#1318). The pwsh `ssh` wrapper now only
  sends `LC_DOTFILES_DEPTH=1`, so a tmux kept on the server uses `C-b`. **F12** still hands
  every key to the server by hand. psmux's own auto-launch skips ssh logins INTO Windows.

- **Windows Terminal shows the font the Mac shows: JetBrainsMono Nerd Font**
  (`windows-terminal/settings.json`), with Ghostty's 12px padding instead of none. The default
  was CaskaydiaCove, copied from the Mac's Ghostty config, but the Mac was never displaying it:
  the quoted name matched no font there and Ghostty fell back to its built-in JetBrains Mono.
  `JetBrainsMono-NF` was already in `packages/scoopfile.json`. Zebar keeps CaskaydiaCove, as
  sketchybar does.

- **psmux bar: even spacing, state glyph first** (`psmux/psmux.conf`). Parity with
  dotgibson/dotfiles-core#1312. The session segment now reads `󰆍 main` (orange `󰠠` with the
  prefix held, yellow `󰆏` in copy mode) instead of a trailing indicator padded to five cells.
  Segments sit flush to the bar's edges with exactly one space between them: the twelve-cell
  cwd→clock and two-cell clock→power gaps are gone. `window-status-style` and
  `window-status-current-style` are pinned to `default` so the active tab's underline stays
  centred. Core #1319's `off`-table mouse bindings are deliberately NOT ported: psmux looks
  mouse keys up in copy-mode and root only, never the session key table, so wheel scrolling
  already works during ssh passthrough. `psmux.conf` now says so beside the F12 binds.

- **`claude-routines.yml` is a short caller of dotfiles-core's reusable workflow.** It
  schedules `/release-readiness` and `/release-notes` as before, but each job now calls
  `claude-routines-call.yml@v7`, which owns the runner, the pinned Claude Code version and
  the checkout. Each run's `--allowedTools` now comes from the routine's own
  `allowed-tools:` frontmatter instead of a copy in the workflow.

- **The three sync bots are one workflow, `vendor-sync.yml`.** `nvim-sync.yml`,
  `starship-sync.yml` and `theme-sync.yml` were ~190 lines each and differed only in the
  script they ran, the paths they judged, the runner and the PR wording. They are now three
  rows of one matrix, about 190 lines in total, with the same branches
  (`automation/{nvim,starship,theme}-sync`), PR titles, App-token handling and red-on-no-token
  step. All three rows run on Tuesdays at 08:00 UTC instead of a day apart. The `.ps1`
  scripts are unchanged apart from comments naming the new file.

### Fixed

- **A new box gets the three-island bar, not Zebar's sample** (`install.ps1`). The widget pack
  was linked, but Zebar opens whatever `~/.glzr/zebar/settings.json` names, and on first start
  it writes one naming its own sample. The installer now seeds that file, replacing only a
  missing one or Zebar's untouched default.

- **starship follows Core again** (`starship/.core-ref`, `vendor-sync.yml`). The vendored
  `starship.toml` carried a sticky `pinned = v7.3.0` from September, so every Tuesday run
  honoured the pin, reported "already in step" and never moved; it was missing Core #1320
  (the Kali dragon's two-space gap). Re-vendored at Core's branch tip with the pin dropped,
  and `vendor-sync` now raises a warning and a summary line on every run while a `.core-ref`
  row records a pin, so a pin is a visible decision instead of a silent freeze.

- **psmux: drag, double-click and triple-click copy work again.** `mouse-selection` and
  `pwsh-mouse-selection` were both `off`, which left no mouse copy inside psmux: psmux drew
  no selection, and Windows Terminal passes every unshifted click to psmux. Both are now `on`:
  a drag copies on release, double-click takes a word, triple-click a line, clipped to the
  pane. nvim, lazygit and htop keep their own mouse, because psmux only selects in panes
  that did not ask for mouse tracking. Shift+drag still gives Windows Terminal's own
  selection, inside nvim too.

- **psmux: `G` in copy mode goes to the bottom.** Every psmux release up to 3.4.0 scrolls
  the view on `history-bottom` but leaves the copy cursor where it was, so `G` did nothing
  and `gg V G y` could not select the whole history. `G` is rebound to a long
  `cursor-down` run until a psmux release ships upstream's fix (psmux/psmux#1124).

- **The three sync bots go red when they cannot mint the fleet App token.** `nvim-sync`,
  `starship-sync` and `theme-sync` already warned (#269) when the mint was skipped or
  failed, but a warning on a green scheduled run reaches nobody: the PR they then open
  with `GITHUB_TOKEN` gets no CI and sits `BLOCKED`, as #265 did. Each bot now ends with a
  step that fails the run in that case, after the PR step, so the PR still opens for a
  manual nudge. The error says whether the org secret/variable is not shared with this
  repo or the App is not installed on it. The same step closes dotfiles-core's and
  dotfiles-nvim's `freshness.yml`.

- **psmux panes see tools that scoop adds to PATH** (`powershell/profile.ps1`,
  `powershell/core/05-lib.ps1`). Panes inherit the PATH of whichever shell first started the
  `__warm__` pool, so an app scoop installs through `env_add_path` instead of a shim was
  missing from every pane. starship has been one since 1.27, and its prompt silently fell back
  to the stock `PS>`. The profile now appends any registry PATH entry the shell lacks before
  the layers load, and never reorders or removes one. The `Dotfiles` module exports the helper
  as `Merge-DotPathList`. Only PATH is healed: any other stale variable still needs a pool
  recycle (`psmux.conf`, under `warm on`).

## [v1.8.1] - 2026-10-14

### Fixed

- **A tool that prints no shell init no longer takes `core/10-tools.ps1` down with it**
  (#294). Every cached init (starship, zoxide, mise, atuin, carapace) carried a live
  fallback for a cache miss: re-spawn the tool and hand the output to `Invoke-Expression`.
  When the tool prints nothing — a scoop shim that resolves on PATH but cannot launch its
  target is the everyday case — that is `Invoke-Expression ''`, which throws, and the
  loader reported the whole fragment as failed: no atuin, no carapace, no sessionizer, no
  Alt+Z for that shell. `Get-InitCache` now owns the fallback. A blank generator is one
  `Write-DotWarn` naming the tool (`run dotfiles-doctor`) and `$null`, so the call site
  simply skips it; a publish that loses to a sibling with nothing current to serve
  sources the output it already generated from a per-process `<name>.<pid>.ps1` (swept
  by `init-cache-clear`) instead of spawning again; and a generator that throws, or an
  unwritable cache dir, warns with the reason. The six call sites drop to
  `if ($cf) { . $cf }` and no longer carry a second copy of each recipe.

- **`core/10-tools.ps1` no longer fails to load on PowerShell 7.6** (#286). The console
  host imports its own PSReadLine before any profile runs; pwsh 7.6 ships 2.4.5 in-box,
  `packages/modules.ps1` pinned 2.3.6 into the local module dir, and that dir is first on
  `PSModulePath`, so the fragment's bare `Import-Module PSReadLine` loaded the stale local
  copy next to the host's and died on "A cmdlet named 'Get-PSReadLineKeyHandler' already
  exists" — taking Vi mode, history, prediction, every key handler, PSFzf and Terminal-Icons
  with it on every fresh 7.6 install. A second copy fails in both directions (older over
  newer too), so the pin never could have raised an old in-box build through the profile.
  The fragment now imports only when nothing is loaded, wraps that import so it can never
  take the configuration down, and configures whichever copy the host loaded. The pin is
  now a floor: `Install-Packages.ps1` reads the in-box manifest and saves nothing when the
  host already ships at or above it, the maintenance runner counts the in-box copy as
  installed, and the pin moves to 2.4.5 (the current gallery release). A stale local
  `PSReadLine\2.3.6` on an existing box is inert after this and can be removed by hand.
  Thanks to the fresh-VM test bed from #285 for surfacing it.

- **A contended init-cache write no longer prints at the prompt or hands back a file it
  never wrote** (#287). Two shells starting together — the psmux `__warm__` pool filling
  plus the session's first pane, right after `init-cache-clear` or a recipe edit — both
  regenerated `mise-shims.ps1`, and `Get-InitCache` (`core/10-tools.ps1`) published it with
  a bare `Set-Content` on the shared path. Under a second writer `Set-Content` retries its
  open with a different access and share mode (PowerShell/PowerShell#27947, #24774): the
  loser surfaced a non-terminating error its `catch` never saw, returned the path anyway,
  and could leak a write-only handle that kept the file locked for the next shell. The
  function now writes a per-process `<name>.<pid>.tmp` beside the target and renames it
  over with `[IO.File]::Move`, so no two writers share a path, a reader never sees a
  half-written file, and every failure is a real exception the `catch` swallows; when the
  rename loses to a sibling mid dot-source it serves that sibling's complete file when it
  passes the same two-key check as a hit (our marker, not older than the binary) instead
  of spawning the tool again, and `init-cache-clear` sweeps stray `*.tmp`. Two riders.
  `mise-shims` is a cache-name-only key with no binary to stat, so it was regenerated on
  every start that missed the pane fast path; `Get-InitCache -Tool mise` now keys it on
  the real `mise.exe` mtime. And `Export-DotCmdCache` (`core/00-aliases.ps1`), which
  flushes `cmd-cache.txt` at the end of every load, had the same bare `Set-Content` on a
  shared path; it now publishes the same way, so a second shell's flush can neither
  interleave with it nor leave a leaked handle behind. New `tests/InitCache.Tests.ps1`
  lifts both functions out of their fragments and pins all of it.

- **`configuration.dsc.yaml` stopped a fresh box at its first assertion** (#285). Every unit
  said `allowPrerequisites: true`, a directive winget's configuration schema does not have;
  the real one is `allowPrerelease`. Nothing noticed since #109 wrote it in July, because
  the 0.2 schema declares `directives` with `additionalProperties: true` — an unknown key is ignored, and
  validating the file against its own `$schema` line passes it. What the typo cost:
  `Microsoft.Windows.Developer`, the module behind `OsVersion` and `DeveloperMode`, has only
  ever been published to the PowerShell Gallery as a prerelease (`0.1.1-alpha` through
  `0.4.0-alpha`), so without the real directive winget cannot resolve it and
  `winget configure` died at `os-version` with "The configuration unit could not be found"
  on every real install. The two `Microsoft.Windows.Developer` units now carry
  `allowPrerelease: true`; the six `WinGetPackage` units drop the directive instead of
  renaming it, since `Microsoft.WinGet.DSC` has stable releases and opting them into
  prereleases would only loosen reproducibility. `tests/Packages.Tests.ps1` gains the gate
  the schema cannot be: an allowlist of the four directive keys the schema defines, and a
  check that every `Microsoft.Windows.Developer` unit allows prerelease.

### Security

- **CI refuses a `pull_request_target` trigger.** That trigger runs a fork's pull request
  with this repo's secrets and a write-capable token. The new `ci-floor.yml` workflow
  checks out `dotfiles-core@v7` and runs its `check-modern.sh --banned-triggers` over this
  repo's workflows, the same rule the OS repos get through Core's `lint-call.yml`
  (dotgibson/dotfiles-core#1215). Nothing here uses the trigger today. The check passes
  with a warning until the Core release that ships the mode moves the `v7` tag.

### Docs

- **Step 0 enables `winget configure` first, and opens a new terminal after
  `winget install`** (#285). `winget configure` ships switched off and the README never said
  so, so the documented command failed with "Configuration is not enabled" before it could
  even reach the directive bug; `winget configure --enable` (elevated, and Store access too
  on winget 1.11) now precedes it in the README and in the recipe `bootstrap.ps1` prints.
  The same recipe ran `git clone` in the session that had just installed git, where it is
  not on PATH yet — the block now says to open a new terminal between the two. Also noted: a
  UAC prompt per machine-scope install, and that Step 0 has to run at the console, not over
  SSH. A new test holds the README and the bootstrap hint to the same order.

## [v1.8.0] - 2026-09-29

### Added

- **The README opens with a rendered terminal hero** (dotgibson/dotfiles-core#948). Every
  other public repo in the fleet got one this week from dotfiles-core's shared tape
  generator, and this repo was the one it could not serve: the host layer is PowerShell and
  nothing under `core/` is vendored, so there is no zsh to drive and no `.zshrc` to source.
  `assets/demo.tape` is therefore hand-authored — the same font, palette, framerate and beat
  rhythm as the nine generated tapes, the same three marquee moments (`ll`, `cat README.md`,
  `glog -8`), then this repo's own two: `up -n`, the fleet's one verb resolving here to
  `scoop status` + `winget upgrade`, and `core-version`. It is filmed from a WSL distro with
  vhs driving the Windows `pwsh.exe` through interop (`assets/README.md` has the recipe and
  the knobs: `PSMUX_NO_AUTOLAUNCH`, `DOTFILES_UPDATE_CHECK`, PSReadLine predictions off),
  and `assets/demo.gif` is gifsicle-optimised under the 2 MiB ceiling Core enforces for its
  own. Re-render after any prompt or tooling change; the gif is committed beside the tape.

- **`task.ps1` — the fleet's `make` verbs, for a host without `make`
  (dotfiles-core#855).** dotfiles-core declares the seven canonical verbs once
  (`help lint check dry-run packages-check core-verify test`, its
  `scripts/make-vocabulary.txt`, dotfiles-core#691) so a contributor moving between
  repos re-learns nothing — and this repo was the one that still answered to none of
  them: no Makefile, no runner, only bare scripts, in the fleet's most-tested repo,
  where "reproduce the CI gate locally" has the most to offer. `make` is not a given on
  a Windows host and `just` would be a new dependency, so the verbs are spelled in the
  language the repo is written in: `.\task.ps1 <verb>`.
  It is a **dispatcher, not a second implementation**: `lint` is
  `tests/Invoke-Validation.ps1` plus `gen-theme.ps1 -Check` (ci.yml's dependency-free
  legs), `test` is `tests/Invoke-Tests.ps1` (the gated suite, exactly as CI runs it),
  `dry-run` is `install.ps1 -DryRun`, `check` is lint plus the links-only bootstrap
  **previewed** (Windows has no throwaway HOME to run it in), `packages-check` is
  `packages/Check-PackageFreshness.ps1` and `core-verify` is the three
  `tests/Assert-*Parity.ps1` gates over the mirrored assets. Each step runs in a child
  `pwsh -File`, so a script's `exit` ends its own process and the first failing step's
  code is the verb's. Anything after a single-step verb passes through
  (`.\task.ps1 test -NoGate`).
  Core's `fleet-vocabulary.sh` register reads the verb table **statically** — the
  quoted keys of `Get-TaskVerbs`, and whether `test` names the suite runner by path —
  so `tests/Task.Tests.ps1` pins that shape, the exact verb set in the contract's order,
  and that every step names a script that exists.

- **`remote-install` runs the host sshd as a service that restarts itself (#266).** The
  box's front door was a bare `sshd.exe` with nothing supervising it (`sc.exe query sshd`
  returned 1060), so every crash and every reboot needed a human. `remote-install` now
  registers sshd as an Automatic service with recovery actions (restart after 5s / 10s /
  30s, failure count reset daily), and `remote-status` reports the same plan while
  changing nothing. Two traps the planner exists for: **registration is not health** —
  scoop's `install-sshd.ps1` registers with "take no action" recovery, so recovery is
  probed separately via `sc.exe qfailure` — and the ImagePath goes through scoop's
  `current` **junction**, never its resolved target, because a version-pinned path dies
  silently on the next `scoop update openssh` (the `Get-DotStablePwshPath` trap). It also
  warns when `openssh` is not held, since a running service keeps the daily `scoop update *`
  from replacing its binaries. This narrows `34-remote.ps1`'s standing rule rather than
  reversing it: ports, keys, firewall rules and `DefaultShell` still belong to the
  runbook; only *supervision* moved into the verbs, which stay explicit and refuse without
  a token. (`powershell/os/34-remote.ps1`, `powershell/Dotfiles/Remote.Helpers.ps1`,
  `tests/Remote.Tests.ps1`, `docs/REMOTE-ACCESS.md`)

- **Alt+C opens PSFzf's directory picker (#246).** `PARITY.md` listed Alt+C as `aligned`
  for years while neither shell bound it. It is not a second key for Alt+Z: Alt+Z is a
  zoxide frecency jump to anywhere, Alt+C is "cd into a subdirectory of here". It follows
  the lazy-load shape of the Ctrl+T and Ctrl+R stubs, so PSFzf's import stays off the
  render path. The loader resolves `Invoke-FzfPsReadlineHandlerSetLocation` with
  `Get-Command` rather than calling it blind, because that name was never verified
  against the pinned PSFzf. If it is missing, the first press is swallowed and the next
  one works, rather than printing an error at the prompt. (`powershell/core/10-tools.ps1`)

### Changed

- **`desktop/PARITY.md`'s generated block takes the canonical marker, and the marker now
  says who writes it** (dotgibson/dotfiles-core#1129). The pair became
  `<!-- core:desktop-parity:gen parity -->` … `<!-- core:desktop-parity:end parity -->`,
  matching the `core:<ns>:gen <id>` grammar every other generated region in the fleet uses.
  **Not a tidy-up.** `core:` is *provenance* — it names the repo whose generator owns the
  region — and this file is precisely where that matters: nothing in this repo writes the
  block, nothing here gates it, and until now its only clue that `dotfiles-core` rewrites it
  was a marker that did not say so. The block id is the other half; the old pair carried
  none, so the file format could hold exactly one generated region, forever.

  **The bytes between the markers did not move.** Core renders whichever marker form the
  target file carries, echoed back verbatim, so this repo and `dotfiles-MacBook` can be
  renamed in separate commits without the weekly `parity-check` sweep reding in between —
  which is the whole reason Core learned to accept both forms first
  (dotgibson/dotfiles-core#1143) rather than changing the string in one place and breaking
  two others. Core drops the legacy arm once both copies carry the new pair. Nothing here
  reads these markers — no Pester test, no workflow, no gate — so this is a two-line change
  in one file.

- **`nvim/` is vendored from `dotfiles-nvim` directly, and its pin is a root-level
  `nvim.lock`** (dotgibson/dotfiles-core#1124). `dotfiles-core`'s
  `NVIM-SPLIT-PROPOSAL.md` extracted the editor into its own repo with its own gate —
  headless startup, `:checkhealth`, luacheck against a real Neovim, none of which
  Core's runners could do — and its own release line. This repo had always consumed
  the editor alone through a bespoke mirror, pinned to a Core ref that had nothing to
  do with when the editor changed; §3.1 called that "the tell". So `nvim-sync.ps1` now
  points at `dotgibson/dotfiles-nvim`, and the side channel becomes the front door: a
  first-class second consumer of a real release line, on the same pin shape Core uses
  for its own copy. The re-point moved **no editor bytes** — the vendored tree at
  `dotfiles-nvim` `v1.0.0` is byte-identical to the Core tree it replaced, which is
  what the extraction promised.
  - A **bare `nvim-sync.ps1` run now pins the newest `vX.Y.Z` release** rather than
    tracking a branch tip. Releases are the unit the upstream gate signs off on, and
    they are what makes the Windows and Core pins comparable. `-FollowBranch` keeps the
    old behaviour, `-Ref` pins an exact revision, and the release picker orders
    numerically (so `v1.10.0` beats `v1.9.0`) while dropping prereleases and the moving
    `v1` major alias — a pin must never name a tag that moves.
  - **The marker moved out of the tree it describes**, from `nvim/.core-ref` to
    `nvim.lock` at the repo root, and that retires three workarounds: the parity gate
    compares `nvim/` with **no exclusion set** (so it is byte-identical to upstream's),
    the sync bot judges drift on a plain `git status -- nvim`, and `auto-tag.yml`'s
    `nvim/**` trigger cannot see a pin-only change, so a re-pin that moves no editor
    bytes cuts no release tag. `nvim.lock` carries `dotfiles-core`'s field names on
    purpose, so `fleet-drift.sh` can compare the two pins directly.
  - The gate's clone target is now an `owner/name` **slug** rather than a URL. The
    allowlist no longer has to enumerate every spelling of the same repo, and the URL
    CI dials is built from a value already matched against it.
  - `dotfiles-doctor`'s `nvim vendor` row leads with the editor release
    (`vendored nvim v1.0.0 (7ba9457)`), because a tag answers "which editor is this?"
    on sight where a bare sha needed a lookup. `starship/` and `theme/` are unchanged:
    they are still vendored from `dotfiles-core` and still record a `.core-ref`.
  - The CI job keeps the name `nvim Core parity` deliberately, though the editor no
    longer comes from Core. It is one of the seven contexts the `main` ruleset
    requires; renaming it without editing branch protection first would leave every PR
    `BLOCKED`. That rename is its own change.

- **`notify-web.yml` passes `client-id`, not the deprecated `app-id`, and reads the new
  `FLEET_APP_CLIENT_ID` org variable (#251, dotfiles-core #831).** The pinned
  `create-github-app-token` (v3.2.0) deprecates `app-id`, and this repo's inline notifier
  — it does not consume Core's reusable — passed it. The variable is a **new** one because
  `FLEET_APP_ID` holds the App ID and the new input wants the Client ID, a different value;
  the `if:` guard and the `::warning::` that is this repo's only signal of a silently
  skipped refresh move in the same commit. Precondition: the org variable must exist before
  this merges, or the mint skips and the showcase stops refreshing with only that warning
  to say so.

### Fixed

- **`remote-status` / `remote-install` guard sshd's `DefaultShell`, which could lock you
  out of the box (#267).** A healthy sshd refuses *every* login when
  `HKLM\SOFTWARE\OpenSSH\DefaultShell` names a shell it cannot launch, and it rejects
  before authentication completes, so the client sees only `Permission denied
  (publickey,keyboard-interactive)` — every symptom points at keys. It happened here when
  the Store pwsh moved 7.6.5.0 → 7.6.6.0 and Windows deleted the old package directory.
  This is the third consumer of a version-pinned pwsh, after scheduled tasks and the sshd
  ImagePath (#266). `Get-DotSshdShellVerdict` grades the value against two independent
  disqualifiers, because the obvious fix for one trips the other:
  - A **version-pinned** Store directory is graded `fragile` while it still exists.
  - The per-user app alias is version-stable, but it is a **reparse point**, which sshd
    (0x105 lineage) reports as "does not exist" exactly like the deleted directory.

  `remote-status` reports the value next to the service. `remote-install` repoints it at
  the first machine-wide real file it finds, preferring the MSI pwsh, and says so plainly
  when it has to fall back to Windows PowerShell 5.1. The docs note that winget's
  `Microsoft.PowerShell` manifest can be msix-only: the MSI has to come from the GitHub
  release, and installing it retires this failure for all three consumers.
  (`powershell/os/34-remote.ps1`, `powershell/Dotfiles/Remote.Helpers.ps1`,
  `tests/Remote.Tests.ps1`, `docs/REMOTE-ACCESS.md`)

- **The daily maintenance run reports a per-app scoop upgrade failure instead of logging
  `ok` (#263).** `scoop update *` exits 0 even when one app fails, so the step's exit-code
  check could not see it. tailscale failed every day from 2026-08-20 to 2026-09-16,
  re-downloading a 36.6 MB MSI each time, while the log said `ok scoop upgrade (apps)`.
  `Get-DotScoopUpgradeOutcome` reads the result per app out of the step's output. It keys
  on the *block*: an app has failed when its `Updating '<app>'` block never reaches "was
  installed successfully!", and an `ERROR` line inside the block is kept as the reason. The
  step sets `$LASTEXITCODE` itself, so the runner's existing "FAIL … — continuing" path
  makes one bad app visible without aborting the run. The root cause is not fixed here:
  tailscale's `pre_uninstall` needs admin and the daily task runs unelevated, so it needs a
  `scoop hold` or the elevated-task route. (`powershell/Dotfiles/Maint.Helpers.ps1`,
  `tests/Maint.Tests.ps1`)

- **A sync bot that loses its App token now says so, instead of quietly reverting to a PR
  nobody can merge (#269).** The mint step added in #268 carries `continue-on-error: true`,
  which is right — a fork, or a repo the App was never installed on, must not go red — and
  was also silent. When the mint *failed* rather than being skipped (the installation
  pulled, so `create-github-app-token` 404s on `/installation`) the token came back empty,
  `${{ steps.app.outputs.token || github.token }}` fell back to `GITHUB_TOKEN`, and the job
  still concluded **success**. That is the #265 failure re-entering through its own
  fallback: the PR opens, `ci.yml` never fires on it, no required context arrives, and it
  sits `BLOCKED` until a human closes and reopens it. It happened the day #268 landed —
  `theme-sync` run 35223874896, all three bots degraded for most of a day — and what
  noticed was a *different* repo's weekly sweep (dotgibson/dotfiles-core#1116), not this
  one's own green run. All three bots now carry an identical step between the mint and the
  checkout, gated on `steps.app.outputs.token == ''`, which is the one test that covers
  **both** branches: a skipped step and a `continue-on-error` failure leave the output
  empty for the same reason, where `steps.app.outcome == 'failure'` would miss the skip and
  `steps.app.conclusion` is `success` in both. It raises a `::warning::` and a
  `$GITHUB_STEP_SUMMARY` note that name the *consequence* rather than the cause — the cause
  is the part a reader can already see — and pass `steps.app.outcome` through, so `skipped`
  (no variable or secret reached the run) reads differently from `failure` (the App could
  not mint for this repo; go look at the installation). Deliberately **still not a
  failure**: a fork must not go red, and a real drift from Core is worth landing behind a
  manual nudge rather than not landing at all. New `tests/SyncWorkflows.Tests.ps1` pins the
  block byte-identical across the three files and ordered *before* the checkout (a bare
  `if:` implicitly ANDs `success()`, so after it a checkout failure would swallow the
  warning) — nothing else read these workflows at all, which is how a fix applied to two of
  three would have shipped green.
  (`.github/workflows/nvim-sync.yml`, `starship-sync.yml`, `theme-sync.yml`,
  `tests/SyncWorkflows.Tests.ps1`)

- **The three sync bots open their PRs as the fleet App, so CI actually runs on them
  (#265).** `nvim-sync`, `starship-sync` and `theme-sync` all pushed the branch and opened
  the PR with `GH_TOKEN: ${{ github.token }}`, and GitHub deliberately starts **no**
  workflow run from an event the default `GITHUB_TOKEN` created. So `ci.yml`'s
  `pull_request` trigger never fired, not one of the six contexts the `main` ruleset
  requires ever arrived, and every sync PR sat `BLOCKED` indefinitely — #260 and #264 were
  each unblocked by a human closing and reopening them, which re-fires `pull_request`, and
  both merged minutes later. That manual step was being paid weekly, and it was not merely
  an annoyance: Core's `fleet-drift.yml` sweeps Mondays while these bots run Tue/Wed/Thu,
  so a sync PR waiting on a human reads as a Core drift red that is nothing of the kind
  (dotgibson/dotfiles-core#1058). Each bot now mints a short-lived, **repo-scoped** token
  from the `dotgibson-fleet-sync` App (`actions/create-github-app-token`, at the same SHA
  pin `notify-web.yml` already carries) and both pushes and opens the PR with it, so the PR
  is App-authored and its CI runs unattended — the same problem, and the same fix, as
  dotfiles-core's `freshness.yml` on its own self-PRs. Narrow on both axes: no
  `owner:`/`repositories:`, which is what scopes the token to *this* repository, and only
  `contents` + `pull-requests: write` — deliberately **not** `workflows: write`, so a bot
  that ever tried to rewrite CI fails loudly instead of having quietly been able to all
  along. It **degrades rather than fails**: with no App configured the mint is skipped and
  the bot falls back to `GITHUB_TOKEN`, so the PR still opens and merely needs the old
  manual nudge. `GH_TOKEN` moves from the job `env:` to the PR step's, because a job-level
  `env:` cannot read the `steps` context. The two App-free options weighed in #265 do not
  actually work — the recursion guard covers a `push` and a bot's own close+reopen exactly
  as it covers `pull_request`, so neither would have produced a single check.
  **Depends on live infrastructure:** the App is installed on this repo today, but Core's
  `GITHUB-APP-AUTH.md` still lists it under "does not need installing" and
  `scripts/fleet-app-scope.sh` reports it as an install nothing writes to; a Core-side
  issue moves it to a justified entry beside `dotfiles-core`'s own.
  (`.github/workflows/nvim-sync.yml`, `starship-sync.yml`, `theme-sync.yml`)

- **The package-freshness check now compares *directionally* — a lock that runs ahead
  of its source is no longer reported as behind (#234, #250).**
  `Check-PackageFreshness.ps1` gated every row on `Test-PackageVersionMatch`, which
  answers "same release?" and says nothing about which side is newer. So winget still
  advertising TranslucentTB 2026.1 under a 2026.2.0.0 lock filed as an update every
  week, and re-pinning (#241, #254) could never clear it. New pure helper
  `Compare-PackageVersion` in `packages/PackageLock.ps1` orders the shapes the lock
  actually carries — dotted numerics, scoop's `8.22.0_1` / `25.0.2-10` / `10.0.0.0p2`
  suffixes, the `20260812` and `2026.08.19` date stamps, and pre-release words — and
  returns `$null` rather than guessing when it cannot. The checker's single verdict
  function (`Get-FreshnessVerdict`) routes each row: **behind** is the only finding;
  **ahead** becomes a one-line "lock ahead of source" note in the report, visible but
  not actionable; **unordered** lands under "Skipped (could not compare)" with both
  versions and *still files a report*, so a shape the comparer does not read surfaces
  instead of vanishing into a green run. The padding tolerance (`2.7.10.0` == `2.7.10`)
  is unchanged. (`packages/PackageLock.ps1`, `packages/Check-PackageFreshness.ps1`,
  `tests/Packages.Tests.ps1`)

## [v1.7.0] - 2026-09-03

### Added

- **`windows-terminal/settings.json`'s colour scheme is generated from
  `theme/palette.toml` (#230).** The twenty hexes in the `Tokyo Night` scheme were the
  largest hand-typed colour block left after #228 — deliberately skipped that round,
  because the file is APP-OWNED: `install.ps1` symlinks it into all three Windows
  Terminal flavours' `LocalState`, the app rewrites *this copy* on every settings
  change, and its JSON writer strips comments, so a `// core:theme:gen` marker would
  not survive the first toggle. `gen-theme.ps1` therefore grew a second emitter
  **kind**. `json-scheme` finds the scheme object by its own `"name"` (the app re-sorts
  the array alphabetically, so an index is not stable), scoped to the `schemes` array
  so a profile sharing that name cannot be hit, and rewrites the hex values on the
  lines they already occupy — indentation, key order and trailing commas preserved
  byte for byte. Deliberately **not** a `ConvertFrom-Json | ConvertTo-Json` round trip,
  which would reformat all 227 lines every run and fight `tests/Format-AppJson.ps1`'s
  no-re-indent rule. It emits UPPERCASE hex because the app does; lowercase would make
  every GUI round-trip a twenty-line colour diff. Registering the file also turns on
  the residual-hex scan over it for free, so a hex the palette does not define can no
  longer be dropped anywhere in that file.
- **The last two night-style hexes are gone.** `background` was `#1A1B26` and
  `selectionBackground` `#28344A` — tokyonight *night* values in a palette pinned to
  *storm*, and the same pair #229 had already replaced twice elsewhere
  (`ListPredictionSelected`, `Get-DotAnsiSgr`'s `Black`). They now resolve to
  `color_bg` `#24283B` and `color_bg_visual` `#2E3C64`, so the terminal's selection
  highlight finally matches PSReadLine's prediction bar and its canvas matches
  psmux's `@tn_bg`. The other eighteen already agreed with Core and did not move.
- **The `core` front door reaches the second family: `core update check` and
  `core maint <install|run|log|status|uninstall>` (dotgibson/dotfiles-core#684).**
  Core's zsh dispatcher grew the same arms in the same change, and its `PARITY.md`
  pins them as `aligned` rows enforced by `parity-check.sh` — so this lands FIRST,
  or Core's gate would assert a pwsh half that did not exist yet. Additive only:
  `up`, `update-check` and the five `maint-*` verbs keep working exactly as before,
  and `core update -y` still belongs to `up` — only the literal word `check` in
  first position is intercepted. A bare `core maint` (or `-h`/`--help`) prints the
  family's usage line rather than erroring, the way a bare `core` is the index; an
  unknown sub-verb gets its own did-you-mean (`core maint stauts` → `status`).
  Every arm is an explicit call, never `& "maint-$v"`, because the load contract
  is derived from literal command names and an indirect call would hide the
  dependency. `Core.Tests.ps1` stubs the six new leaves and asserts routing, arg
  forwarding, the bare-namespace usage, and that a typo dispatches nothing.

- **`Get-DotAccentSpec` — the accent half of theme parity, which this host simply did
  not have.** Core's `zsh/05-ui.zsh` has `_CORE_ACCENT_SPEC` / `_CORE_MUTED_SPEC`, the
  one place `$COLORTERM` is interpreted, with a truecolor tier and a hand-picked
  256-colour fallback. `grep -rnE 'CORE_ACCENT|AccentSpec' powershell/` returned nothing
  here, so PARITY.md's accent row was a genuine gap rather than a drift. The pwsh twin
  lives in `powershell/core/05-lib.ps1` beside `Get-DotAnsiSgr` and is generated from
  the same palette. The two fallback forms deliberately disagree (SGR `111`/`103` vs
  spec `75`/`244`); both are carried verbatim and neither is derived from the other.

- **A `theme vendor` row in `dotfiles-doctor`.** The sibling of the `nvim vendor` and
  `starship vendor` rows, and the one that matters most on a host: the palette is an
  *input*, so a stale copy leaves every generated block perfectly self-consistent and
  quietly a version behind the fleet, with nothing else on screen to say so.

- **A drift gate on the maintenance runner's own step list.** `Maintenance.ps1` states
  its steps in three places — the file header, the `-Help` block, and the actual
  `Step` calls — and nothing kept them honest, so both prose copies had silently lost
  the scoop junction step (the header had also lost `navi`). `tests/Maint.Tests.ps1`
  now discovers the steps from the AST and fails when one is not documented in both,
  with a bidirectional map assertion so a renamed or removed step cannot leave a stale
  entry that passes forever. Both prose blocks are corrected.

- **The scoop junction repair now covers every junction scoop makes, and runs on a
  schedule.** #218 established the mechanism — Redirection Guard refuses a junction
  *created* by a non-admin, trust is stamped at creation, so re-creating it elevated
  is the only lever — and fixed `apps\<app>\current`. Two gaps remained.

  **Scope.** scoop also wires persisted state back out of an app dir with junctions
  into `scoop\persist\<app>\...` (`bat\themes`, `bat\syntaxes`, `btop-lhm\themes`,
  `composer\cache`, `php\cli`, `syncthing\config`, the yt-dlp plugin dirs), and
  `scoop\modules\gsudoModule` points into `apps\gsudo\current` from outside `apps\`
  entirely — 15 further junctions on this host, created by the same non-admin scoop
  process and untrusted for the same reason. Re-stamp only `current` and
  `bat --list-themes` is still broken over ssh. The sweep is now every directory
  reparse point under the scoop root; `-Recurse` does not descend *through* a reparse
  point, so each physical junction is reported exactly once under its canonical path.

  **It never actually ran.** The step is gated on elevation, and `dotfiles-maint` is
  registered `RunLevel = Limited` — which is the open question issue #217 asked to
  resolve first. `maint-install` now also registers `dotfiles-maint-scoop-junctions`,
  running **as SYSTEM** an hour after the daily job. SYSTEM rather than the
  interactive user at `RunLevel Highest`, because an Interactive task only runs while
  someone is logged on and the case this fixes is nobody being; `-ScoopRoot` and
  `-LogPath` are baked into the action since SYSTEM's profile paths are not the
  user's. Sequencing is a time offset rather than an event trigger on the first task
  completing, because `Microsoft-Windows-TaskScheduler/Operational` is disabled by
  default and that subscription would never fire.

  The daily task deliberately stays unelevated — `scoop update *` must not run as
  admin. The sweep moved out of `Maintenance.ps1` into
  `maint/Repair-ScoopJunctions.ps1` so the elevated task has an entry point; the
  policy behind it is `Get-DotScoopJunctionPlan`, pure and unit-tested. Registering
  an elevated task itself needs an elevated shell, so `maint-install` run unelevated
  installs the daily task and says plainly that it skipped the other one.
  `maint-status` reports both tasks with their run level; `maint-uninstall` removes
  both.

- **`wsl-ssh-config` — the client-side ssh_config for the distros behind this host.**
  `docs/REMOTE-ACCESS.md` §4 told you to hand-write the `Host <distro>` block that
  `Format-DotWslSshConfig` could already generate: the renderer, the port allocator
  and the alias slug all shipped as tested module exports with nothing calling them.
  `powershell/os/34-remote.ps1` is that caller.

  Ports are allocated from the **sorted** distro list, because `wsl --list` reorders
  on install / unregister / re-default and a port that moves is worse than no port —
  it is already baked into ssh_config, into firewall rules and into muscle memory.
  `-HostPort` reserves the port the Windows sshd actually answers on instead of
  assuming 22; assume otherwise and a distro is handed the host's port, a collision
  that stays invisible until that distro silently fails to bind. `-JumpHost` emits
  the `ProxyJump` shape — one LAN port, distro ports on the host's loopback — rather
  than a network-facing listener per distro.

  It **prints and never writes**: the file this output belongs in lives on the
  machine you ssh *from*, which by definition is not this one.

  Reading the distro list back out of `wsl.exe` is the one impure step, and it is
  impure in a way that bites — `wsl --list --quiet` emits UTF-16LE, which lands in
  PowerShell as a string with a NUL between every character, so a naive reader finds
  no distros on a box that has several. `WSL_UTF8=1` is set on the **child** only
  (and restored, including the unset case, which must be removed rather than blanked),
  with the NUL strip as the belt for builds that ignore the variable.

  Still deliberately absent, and still a runbook rather than a script: standing sshd
  up. The service, the firewall rules, the `HKLM` DefaultShell key, the boot task and
  the power settings are machine-global state that varies per box.

- **`Get-DotfilesStubContent`** and **`Test-StubIntoRepo`** (`powershell/core/05-lib.ps1`,
  exported from the `Dotfiles` module) — the stub body renderer and the "is this wired?"
  predicate for `Kind='Stub'` rows. `Test-StubIntoRepo` is a *reference* check, not an
  equality check, so a user's own added lines survive a re-install; it compares with
  forward slashes and uses `String.Contains` rather than `-like`, because it gates a
  delete in `uninstall.ps1` and a `[` read as a wildcard would be a false positive.
- **`powershell/Dotfiles/Remote.Helpers.ps1`** (+ `tests/Remote.Tests.ps1`) — pure logic
  for reaching this host and the distros behind it: `Get-DotWslSshPlan` (a stable
  distro->port map, sorted by name so a port never moves when you install or unregister
  a distro), `Format-DotWslSshConfig` (the client-side ssh_config, direct or via
  `ProxyJump`), `ConvertTo-DotSshAlias`, and `Get-DotRemoteWiringResult` — the triage
  that says whether a wired config survives an ssh session.

  `Get-DotWslSshPlan` takes the Windows sshd's port as a **parameter** rather than
  assuming 22. A host that moved sshd off 22 is common, and assuming otherwise produces
  a confident "port collision" diagnosis that is simply wrong.

  Deliberately absent: anything that touches the service, registry, firewall, scheduled
  tasks, or power settings. That is machine-global state which varies per box and is
  better done by hand with eyes on it — the runbook is in `docs/REMOTE-ACCESS.md`.
- **A `Remote (ssh) configs` row in `dotfiles-doctor`** — probes whether Redirection
  Guard is enforced in the current session and reports any stub-kind config still wired
  as a symlink. Only the actionable rows are listed: plain symlinks are also unreadable
  over ssh under enforcement, but that has no fix at this layer, and listing all eleven
  every run would bury the one you can do something about.
- **`docs/REMOTE-ACCESS.md`** — the full diagnosis, the one-command way to confirm
  Redirection Guard in a broken session, the list of fixes that do *not* work, the
  scoop limitation, and a corrected WSL section (banner-grabbing to identify which
  daemon is on which port; `who` rather than `ss` for per-distro attribution, since
  `networkingMode=mirrored` makes `ss` show the host's whole peer list).

### Changed

- **`desktop/PARITY.md`'s shared half is now generated and gated, and the "identical
  copy" claim in `desktop/README.md` is corrected (dotgibson/dotfiles-core#693).** This
  file and `dotfiles-MacBook/sketchybar/PARITY.md` were an admitted verbatim pair held
  together by nothing but the sentence *"Edit both together"* — and they had drifted
  **3.5 KB apart**. Most of that was a one-sided Markdown reformat with no semantic
  content; the real divergence was **947 bytes of Windows-only prose** — the psmux
  battery-scale note — that had never been marked as a deliberate divergence. The shared
  contract now lives between the `<!-- desktop-parity:gen -->` and
  `<!-- desktop-parity:end -->` markers, rendered from
  `dotfiles-core/desktop/PARITY.shared.md` by `make gen-desktop-parity`; Core's
  `scripts/gen-desktop-parity.sh --check` fails the weekly `parity-check` run if either
  copy is edited alone. **The psmux note is unchanged in substance and stays here**, below the
  markers where the generator does not touch it, now labelled `deliberate` — so
  `TERMINAL_WORKFLOW_GUIDE.md`'s pointer at the 40–60 % disagreement still resolves. Edit
  the Core source, not this file's generated block.

- **The module step no longer re-downloads modules it already has**, which is what
  had `module update: PSReadLine` failing on every run. `Save-Module -Force`
  rewrites `<Path>\<Name>\<Version>` **wholesale even when that exact version is
  already on disk**, and for a module whose assemblies are mapped into a running
  PowerShell that overwrite cannot succeed — the files are locked and it fails with
  *"Access to the path … is denied"*. PSReadLine is loaded by **every** PowerShell
  session, so on any box with a shell open it failed every time. Confirmed on this
  host rather than guessed: `Microsoft.PowerShell.PSReadLine.dll` and its Polyfiller
  were held open, with six other `pwsh` processes running.

  The module was not out of date. Neither were the other three — all four already
  matched the gallery exactly, so the step was re-downloading four modules a day to
  achieve nothing, and failing on one of them for the privilege. It now looks up the
  gallery version and saves only when there is something newer.

  This removes the failure rather than hiding it: a genuinely new version installs
  into its **own** version directory and never touches the locked one, so the update
  path that matters is untouched. `Find-Module` failing (offline, gallery down)
  deliberately falls *through* to `Save-Module` rather than skipping — an unknown
  latest version must not read as "up to date", or the step would go quiet on
  exactly the days it cannot check.

  `Test-DotModuleUpToDate` (`powershell/Dotfiles/Modules.Helpers.ps1`) is the pure
  decision, conservative by construction: nothing installed, an unparseable version
  on either side, or an unknown gallery version all return "save anyway".

- **The theme is generated now, and three colours had already drifted.** Core made
  `theme/palette.toml` the one place a colour is authored (dotfiles-core#679) and
  renders it into every consumer with `scripts/gen-theme.sh`. This repo was the last
  in the fleet still typing the numbers — and the hand-copied fzf block in
  `powershell/core/10-tools.ps1` carried a comment claiming it was "kept byte-for-byte
  in step with Core's zsh `fzf.zsh`" while three of its fourteen values were wrong:
  `border` and `scrollbar` on `#27a1b9` against Core's `#29a4bd`, and `gutter` on
  `#16161e` against `#1d202f`. Core's `parity-check.sh` stayed green throughout,
  because it only compares the `query:` colour.

  The palette is now vendored like `nvim/` and `starship/` — `theme-sync.ps1` +
  `theme/.core-ref`, hash-gated against Core by `tests/Assert-ThemeParity.ps1` — and
  `gen-theme.ps1` renders it into nine marked `# core:theme:gen <id>` blocks across
  `powershell/core/` and `psmux/`. `gen-theme.ps1 -Check` gates every PR.

  Four values changed, all of them corrections to Core's: the three fzf colours above,
  plus `ListPredictionSelected` and `Get-DotAnsiSgr`'s `Black`, which were carrying
  `#28344a` and `#1a1b26` — colours from a *different* tokyonight style that appear
  nowhere in the storm palette. Everything else regenerated byte-identical, which is
  the useful part of the diff: it shows the other 50-odd literals were already right.

- **`-Check` also rejects a hex the palette does not define.** `psmux.conf` keeps
  seven colours outside its `@tn_*` table (pane borders, status style, the `@vpn_fg`
  and `@pwr_fg` seeds) that psmux cannot express as `#{@tn_*}` lookups, and wrapping
  each in its own marker pair would be more noise than gate. Instead the checker
  asserts every remaining hex in a registered file is still a value the palette
  defines. That is the check that would have caught `#16161e` and `#27a1b9` years
  earlier, and it is what catches those seven the day Core flips `style`.

- **`install.ps1`** grows `Write-StubItem`, dispatching on the plan row's `Kind`. It
  mirrors `Link-Item`'s contract deliberately — idempotent skip, back up before
  overwrite, honour `-DryRun`, same stats — and the install summary gains a `stubbed`
  line (emitted only when the caller tracks it, so an older stats bag renders unchanged).
- **`uninstall.ps1`** now treats *either* shape as ours (symlink into the repo, or a
  stub that references it), so it can no longer orphan the files `install.ps1` wrote.
- **`dotfiles-doctor`** is `Kind`-aware: a stub row reports `stub -> repo`, and a
  stub-kind row still wired as a symlink is flagged *"will not resolve over ssh"* with
  the re-install fix. A symlinked profile is a warn, not a fail — nothing is broken
  until you ssh in.

- **`auto-tag.yml`'s Core pin moved from v4.12.0 to v5.0.2** — a major and eight minors
  in one step, because nothing advances it automatically. This repo vendors no `core/`,
  so it is absent from `scripts/os-repos.txt`: the fan-out never opens a PR here and
  `make fleet-drift` cannot see it. The pin advances when a human moves it, and between
  2026-08-16 and 2026-08-26 nobody did.

  **Behaviourally this is a no-op, and it is worth being precise about why.**
  `auto-tag-call.yml` and `scripts/auto-tag.sh` are byte-identical at v4.12.0 and v5.0.2
  (`git rev-parse` on both blobs agrees), and the workflow re-checks-out dotfiles-core at
  a moving alias for the scripts it runs — so this host was already executing the same
  code as every "current" repo. What changes is that the recorded pin now matches what
  actually runs, instead of reporting eighteen releases of drift that were not real.

  The genuine defect the audit surfaced is upstream and is being fixed there: the
  reusable workflows fetched their scripts from `v4` while every caller ran at `@v5`
  (dotgibson/dotfiles-core#672). The comment above the pin now records that a SHA pin
  freezes the workflow body but not the scripts it pulls, so the next reader does not
  over-trust it.

### Removed

- **The `navi repo update` maintenance step, which was never a real command.**
  `navi repo` takes only `add` / `browse` / `help`, so the step exited 2 with
  *"unrecognized subcommand 'update'"* on every run it has ever made — invisible
  until the exit-code fix above made it reportable. Nothing is lost: navi has no
  "refresh my repos" verb to re-point it at, and updating imported cheatsheets means
  git-pulling each one under `navi info cheats-path` by hand. On this host that path
  does not exist at all, so there was nothing to refresh either way. Worth adding
  back the day cheat repos are actually imported (`navi repo add`).

  Removed from all four places that named it — the runner, its file header, its
  `-Help` block, and `TERMINAL_WORKFLOW_GUIDE.md` — with the step-documentation gate
  in `tests/Maint.Tests.ps1` keeping those honest.

  Separately, and on the host rather than in the repo: the scoop install of navi was
  broken — `navi.exe` was absent from the app directory, leaving only `config.yaml`,
  `install.json` and `manifest.json`, so the shim reported *"Could not create
  process"*. Not a Redirection Guard problem; the junction traverses fine. A
  reinstall of the same version (2.24.0, matching the bucket, and navi is unpinned)
  restored it with the persisted `config.yaml` intact. Two independent faults were
  stacked behind one silently-passing step.

### Fixed

- **Ctrl+←/→ word movement was never actually bound — it was PSReadLine's default
  showing through.** `10-tools.ps1`'s `# Ctrl+arrow word movement; Tab = menu complete`
  comment sat above a line that bound only `Tab`, so the motion came from the built-in
  key table and no user would ever have noticed. It mattered to the parity contract:
  Core's `PARITY.md` marks the Word nav row `aligned`, but `parity-check.sh` had to give
  the pwsh half a `-` sentinel and report it as a SKIP — the only row in the table
  resting on a framework default rather than on something this repo states, and so the
  only one a future PSReadLine or `-EditMode` change could move without any config
  moving with it. The four new `Set-PSReadLineKeyHandler` lines are behaviour-preserving
  by construction: **`NextWord`, not `ForwardWord`** is both PSReadLine's own default
  under `-EditMode Vi` *and* `Windows`, and the match for zsh's `forward-word` — both
  land the cursor on the **start of the next** word, where `ForwardWord` lands on the
  end of the current one. Both Vi tables are pinned, since a bare `-Key` reaches the
  insert table only and Core's `zsh/40-bindings.zsh` binds viins and vicmd both. They
  are deliberately *not* column-aligned like the `Tab`/arrow lines above them:
  `parity-check.sh` matches its needles with `grep -F`, so padding here would make the
  Word nav row whitespace-brittle from another repo. (`powershell/core/10-tools.ps1`,
  `tests/Repo.Tests.ps1`, `TERMINAL_WORKFLOW_GUIDE.md`; #231 → #238. Follow-up:
  dotgibson/dotfiles-core#849)

- **The nvim maintenance step had never done anything, and the log was built so it
  could not say so.** Found by reading `maint.log` to check whether the nvim wiring
  fix had taken effect, and discovering the log could never have answered that
  question. Three compounding bugs in `maint/Maintenance.ps1`, each hiding the next:

  **1. The arguments were mangled.** `Start-Process -ArgumentList @(...)` JOINS the
  array with spaces and does not quote the elements, so

  ```
  @('--headless', '+Lazy! sync', '+silent! TSUpdateSync', '+silent! MasonUpdate', '+qa!')
  ```

  reached nvim as `--headless +Lazy! sync +silent! TSUpdateSync …`. nvim read
  `sync`, `TSUpdateSync` and `MasonUpdate` as **filenames** rather than as parts of
  the preceding `+command`, opened three empty buffers, hit `+qa!` and exited 0.
  Measured side by side on a real host: `Start-Process` 0.2s / **0 lines**,
  `ProcessStartInfo.ArgumentList` (which quotes each element) 5.9s / **398 lines**.
  `Invoke-WithTimeout` now uses `ProcessStartInfo`, reading both pipes concurrently
  so a child that fills one while the parent blocks on the other cannot deadlock.

  **2. The output was discarded.** `Step` runs its body under `& $Body *>> $Log`,
  which holds the log open; `Invoke-WithTimeout` then appended the child's output to
  that same path with `Add-Content` and Windows refused — *"The process cannot access
  the file … because it is being used by another process"*. Non-terminating, so
  nothing failed. Reading the pipes directly retires the temp-file dance entirely and
  the output is **emitted**, letting `Step`'s existing redirect capture it with one
  handle on the log instead of two.

  **3. Failure was unreportable.** `Step` only ever caught *exceptions*, and a native
  command that exits non-zero does not throw in PowerShell — so every one of them was
  graded `ok`. Live example from the same run: `navi repo update` printed `Shim:
  Could not create process` and was recorded as a success. `Step` now checks
  `$LASTEXITCODE`, and `Invoke-WithTimeout` surfaces its child's code into it
  (neither `Start-Process -PassThru` nor `[Process]::Start` sets it).

  `$LASTEXITCODE` is nulled before each body on purpose: it is session state, not
  step state, so a cmdlet-only step would otherwise inherit the previous step's code
  and be blamed for it. Known limit, stated in the code: a body chaining several
  native commands only reports the last one's code.

  After the fix, on this host: the nvim step runs ~6s and lands **398 lines** of real
  `Lazy! sync` output in the log, and `navi repo update` is correctly reported as
  `FAIL … exited 1` — a genuinely broken scoop shim that had been passing silently.

  The tests lift `Step` and `Invoke-WithTimeout` out of the AST and execute them —
  both are nested inside the runner's lock block and cannot be dot-sourced without
  triggering a real maintenance pass. Verified to be worth having: 6 of them fail
  against the pre-fix runner.

- **psmux, jj and mise were all invisible over ssh too.** The follow-up #225 named:
  every remaining config this repo wired was a symlink into the repo, and under
  Redirection Guard a Windows process cannot read any of them. Measured on this host
  before the change — `jj config get ui.default-command` answered *"Value not found"*
  and `mise config ls` outside a project listed nothing, so both tools had been
  silently running on their own defaults rather than erroring.

  Three different config systems needed three different answers, and finding out which
  was the actual work:

  - **psmux** turned out to already have an include directive. Its syntax is
    tmux-compatible, so `source-file` is the mechanism — the repo's own `psmux.conf`
    opens with one. Both `psmux.conf` and `psmux.reset.conf` become `Kind = 'Stub'`,
    and the repo conf's existing `source-file ~/.config/psmux/psmux.reset.conf` line
    simply resolves to the second stub. No change to the config itself.
  - **`~/.config/psmux/scripts`** is a *directory* of eight pwsh popup helpers, and a
    directory has no include form. New `Kind = 'StubDir'`: a real directory of
    one-line forwarders, one per script, each `&`-invoking the repo copy with `@args`.
    That leaves psmux.conf's eight `display-popup` binds untouched — they still name
    `~/.config/psmux/scripts`, which is real now — and `&` rather than dot-sourcing
    keeps `$PSScriptRoot` pointing at the repo, so a script that resolves a sibling
    still finds it.
  - **jj and mise** are TOML, which has no include directive at all. Neither can be
    stubbed, so they are not wired as files any more: `Get-DotfilesEnvPlan` sets
    `JJ_CONFIG` and `MISE_GLOBAL_CONFIG_FILE` as persistent **User**-scope variables
    pointing into the repo — both verified against the installed versions before being
    committed to. User scope is what reaches an ssh session and a scheduled task, the
    same mechanism `DOTFILES_WIN` already uses.

  A forwarder directory does not track the repo by itself, and the drift runs **both
  ways**. Checking only that every script has a forwarder let the other direction
  survive indefinitely: a script deleted upstream leaves a forwarder pointing at
  nothing, that forwarder is not *missing*, so install returned "already wired" and
  its own stale-sweep never ran — leaving a psmux bind that opens a popup and
  immediately errors. `Test-StubDirIntoRepo` now fails on both directions, which is
  what makes the sweep reachable.

  Two honesty problems came with the env-var mechanism, both handled rather than
  documented away. Nothing exists at `~/.config/mise/config.toml` any more, so the
  wiring is invisible at the conventional path — hence explicit `env:` rows in
  `dotfiles-doctor`, because a variable that goes missing looks exactly like a tool
  with no config. And a shell already open when `install.ps1` runs keeps the old
  environment block, so the doctor checks the **process** value as well as the
  registry and reports *"set for new sessions, but missing from THIS one"* instead of
  grading it `ok` — the same false-`ok` shape the nvim row taught us to look for.

  `install.ps1` retires the superseded jj/mise symlinks (identified by
  `Test-SymlinkCurrent` against the plan's Target, so a link belonging to another
  checkout is left alone), and `uninstall.ps1` clears the two variables — but only
  while they still point into this repo, and never `DOTFILES_WIN`, which is how
  `bootstrap.ps1` finds an existing checkout.

  Still a symlink, and correctly so: `.gitignore_global` (global ignores reach ssh via
  the `.gitconfig` stub's `core.excludesfile` override) and the interactive-only
  desktop configs — Windows Terminal, GlazeWM, Zebar.

- **nvim started bare over ssh — netrw and a black background.** `%LOCALAPPDATA%\nvim`
  was a directory symlink onto the repo's `nvim/` tree, which is exactly the shape
  Redirection Guard refuses, so the editor never read its own `init.lua`. #215 fixed
  the three configs it named and wrote the rest off as "a documented limitation with
  no fix at this layer" — but nvim *does* have an include mechanism, and this is it:
  `%LOCALAPPDATA%\nvim` is now a real directory holding a real `init.lua` that
  prepends `<repo>/nvim` to `runtimepath` and `dofile()`s it. Same single source of
  truth, no reparse point, no elevation. Confirmed on this host, where the reading
  was `rtp=5 netrw=nil theme=nil` and `cat` on the symlinked path returned
  *Permission denied*.

  This row is the one where the reparse point sits on the **parent** of the wired
  path, which has two consequences the rest of the change is about. `dotfiles-doctor`
  asked whether the wired path itself was a link, which for nvim resolved straight
  *through* the old symlink and graded a broken box `ok`; it now walks the whole path
  (`Test-DotPathViaReparsePoint`). And `install.ps1` had to learn to retire such a
  parent *before* writing anything (`Clear-StubParent`) — otherwise every `Test-Path`
  and `Move-Item` in `Write-StubItem` resolves through the old link, the "existing
  file" backed up is the repo's own `init.lua`, and the shim lands inside the tree
  `nvim-sync.ps1` mirrors byte-for-byte from Core. `tests/Integration.Tests.ps1` drives
  the real `Write-StubItem` over a real symlink and asserts the repo comes out
  byte-identical.

  That retirement is gated on the plan row naming the directory as its `LegacyLink`,
  and the gate is the whole safety story: applied to whatever directory a stub happens
  to live in, the staleness test matched `$HOME` for `~/.gitconfig` (which contains
  `.gitignore_global`, a real sibling of that row's target in the repo) and a `-DryRun`
  offered to retire the user's home directory. Caught before anything ran for real; a
  test now pins it.

  Prepending `runtimepath` turned out not to be enough, which is the part worth
  knowing before editing the shim: lazy.nvim's `performance.rtp.reset` defaults to
  **true**, so `lazy.setup()` replaces `runtimepath` wholesale from `stdpath('config')`
  — the shim directory — and the prepend is gone before an eagerly-loaded spec runs.
  It surfaced as a config that clearly loaded (`netrw=1`) and then died with
  `Failed to run 'config' for tokyonight.nvim … module 'gerrrt.utils.ui-highlights'
  not found`. `performance.rtp.paths` is the supported answer and is set in `nvim/`,
  which is Core-owned, so the shim survives the reset on its own: an **appended**
  `package.loaders` searcher for `<repo>/nvim/lua` (setting `package.path` does
  nothing — Neovim replaces the stock path searcher, and `vim.loader` inserts its
  cached loaders at 2 and 3, so it is never consulted), plus a re-prepend of
  `runtimepath` after the config returns, since a searcher only answers `require()`
  and runtime *file* lookups still need the path.

  Two knock-ons, both stated in `docs/REMOTE-ACCESS.md`: `stdpath('config')` is the
  shim directory now, so the shim seeds lazy.nvim's lockfile from the repo itself
  (Core's `lazy.lua` seeds from `stdpath('config')`, which no longer holds one) and
  `<leader>rc` opens the shim rather than the repo's `init.lua` — unfixable here,
  since `nvim/` is Core-owned. And the daily `dotfiles-maint` task runs under the same
  enforcement, so `nvim --headless +Lazy! sync` had been doing nothing at all.

  `uninstall.ps1` retires the legacy symlink and drops the shim's directory when the
  stub was its only occupant, so a box that changes shape is not left with a husk
  nothing owns. Re-wire with `install.ps1 -SkipPackages`.

- **The maintenance tasks were pointing at a pwsh that Windows deletes.**
  `maint-install` baked `(Get-Command pwsh).Source` into both scheduled tasks, and a
  Store-installed pwsh resolves to a *version-pinned* package directory
  (`…\WindowsApps\Microsoft.PowerShell_<ver>_…\pwsh.exe`). When Windows cleans up a
  superseded package the task fails with `0x80070002` — **silently**, because a task
  that never launches writes nothing to `maint.log`. Measured on this host:
  `dotfiles-maint` sat at `0x80070002` with no completed run between 2026-08-26 and
  2026-08-29, which also meant the scoop junction sweep from #217/#221 was not
  happening. The feature was correct and simply never got to run.

  `maint-install` now prefers a version-stable path — MSI install, machine-wide app
  alias, per-user app alias, scoop shim — and only falls back to the resolved
  version-pinned path, warning when it does. The daily task runs as you and takes the
  per-user alias; **the SYSTEM task cannot**, since SYSTEM's `%LOCALAPPDATA%` is under
  `config\systemprofile`, so with a Store-only pwsh it stays pinned and says so.
  Installing the MSI build gives both a stable path. `Get-DotStablePwshPath` is the
  pure, unit-tested policy; the probing stays in the fragment.

  Detection, so this cannot rot silently again: `maint-status` now shows each task's
  `Execute` and attaches a verdict — a missing executable or a `0x80070002` last
  result is a `fail`, and the informational `SCHED_S_*` codes are not. `dotfiles-doctor`
  carries a **Maint tasks** row. Both are careful about what they can actually see:
  Task Scheduler ACLs a SYSTEM-principal registration to SYSTEM and
  `BUILTIN\Administrators`, so an unelevated shell cannot distinguish a broken
  junction task from a healthy one and reports `not visible` rather than guessing
  `not installed`. (A self-check inside the daily run was tried and removed for
  exactly this reason: it would have reported a confident false failure every day.)

- **`hostip` returned an address no other machine could reach.** It took the first
  non-link-local IPv4 Windows reported, and on any box with a Hyper-V or WSL virtual
  switch that is `vEthernet (Default Switch)` — a `Manual` 172.x address that exists
  only inside the host. Measured here: `hostip` answered `172.26.80.1` while the LAN
  address was `10.0.50.90`. Nothing about the address itself says which is which, so
  it read as correct right up until the connection timed out.

  What separates them is the **routing table**: the LAN interface carries a default
  route and a virtual switch has none. `hostip` now reads the default routes and the
  addresses and hands both to `Select-DotHostAddress`, a new pure module export that
  makes the choice — preferring a default-route interface in the caller's metric
  order, and falling back to the old `SkipAsSource` ordering on an offline box with
  no default route at all, rather than returning nothing.

  Surfaced by `wsl-ssh-config` above, which prints this address into a config you
  paste on another machine — the one place the wrong answer is guaranteed to bite.

- **Configs are unreadable over ssh, and it was never an execution-policy problem.**
  On a host running OpenSSH Server, the PowerShell profile failed to load in an ssh
  session with *"untrusted source"* while loading fine in Windows Terminal. The cause
  is **Redirection Guard** (`ProcessRedirectionTrustPolicy`), which Windows enforces
  across the whole service / session-0 lineage: a process with it enforced refuses to
  traverse a reparse point whose target sits under a non-admin-owned directory — i.e.
  every symlink this repo wired into a repo under `C:\Users\<you>`. The error is
  `ERROR_UNTRUSTED_MOUNT_POINT`.

  Measured, not theorised: `explorer` / `WindowsTerminal` / `glazewm` report `0x100`
  (not enforced), while `services.exe` / `wslservice` / Task Scheduler's `svchost` /
  `sshd` all report `0x105`. sshd inherits it, and every ssh session inherits it from
  sshd. That split is the whole symptom.

  **It cannot be configured away.** `fsutil ... R2L:1`, deleting the `sshd.exe` IFEO
  `MitigationOptions`, setting that value to `REDIRECTION_TRUST_ALWAYS_OFF`, and
  changing the symlink's owner were each tried on a real host and each did nothing —
  the policy is inherited and non-relaxable. Running sshd as a real Windows service
  would not help either (`services.exe` is `0x105` too). `docs/REMOTE-ACCESS.md`
  records all of it so nobody re-runs the experiment.

  The fix is to stop using reparse points for the configs that have to work over ssh.
  `Get-DotfilesLinkPlan` rows now carry a **`Kind`** (`'Symlink'` | `'Stub'`), and the
  three that matter are wired as real files that pull in the repo copy through the
  config format's own include mechanism — same single source of truth, no reparse
  point:

  | Config | Mechanism |
  | --- | --- |
  | `$PROFILE` | a real `.ps1` that dot-sources `powershell/profile.ps1` |
  | `~/.gitconfig` | `[include] path = <repo>/git/.gitconfig` |
  | `~/.ssh/config` | `Include <repo>\ssh\config`, first line |

  `~/.gitignore_global` deliberately stays a symlink — a `.gitignore` has nothing to
  include — so the `.gitconfig` stub overrides `core.excludesfile` to the repo copy
  instead, *after* the include, because last value wins for a single-valued key.

  `~/.ssh/config` bit twice: as a symlink it also stalled the ssh **client** on the
  host, because `ssh.exe` reads it at startup and inherits the same enforcement. A
  plain `ssh` hung while `ssh -F NUL` returned instantly.

  Re-wire an existing box with `.\install.ps1 -SkipPackages`.

  Not fixed, and called out honestly in the doc: **scoop**. Its `current` junctions
  have the same problem (77 of 78 apps unreachable over ssh on the host this was found
  on), and there is no include trick for a junction — only taking ownership of the app
  directories, which scoop undoes on every update.

- **`.core-ref` recorded `tag = v4-19-g10ad221` — the moving major alias, not the release
  it describes.** (#202) Every Core cut writes the specific `vX.Y.Z` and _then_ force-repoints
  the major alias `v4` onto the same commit (`tag-release.sh`, `git tag -fa`, alias second).
  Both tags are annotated and both sit on the release commit, so `git describe` breaks the tie
  by **tagger time** and picks the alias. That is a provenance field naming a target that is
  deliberately moved on the next release: the recorded string silently reinterprets itself, and
  re-running the same command against the same commit today returns `v4.15.1-19-g10ad221`.
  `commit` was always authoritative — only `tag` lied, and it lied in the direction that looks
  fine until you check.

  Both sync scripts now filter describe to the `vX.Y.Z` shape
  (`--match 'v[0-9]*.[0-9]*.[0-9]*'`), which excludes bare-major aliases by construction —
  the identical fix Core shipped for `core.lock` in dotgibson/dotfiles-core#515, so the
  Windows row and the Unix repos' `core_tag` agree on what a release name means. When only an
  alias exists, describe finds nothing and the `tag` line is **omitted**: an absent tag is
  honest where `v4` was not, and the SHA stays the source of truth either way. `nvim/.core-ref`
  is corrected in place; `starship/.core-ref` already read `v4.9.0` because its last sync was a
  pinned `-Ref` landing exactly on a release commit — the same latent bug, just not yet visible.
  The filter also immunizes `-CoreLocal` runs against a **locally stale** alias, since a plain
  `git fetch` never force-updates an existing tag (this box's own Core clone has `v4` frozen at
  v4.7.0's commit).

  The describe call also moved **above** each script's `*_LIBONLY` hook as `Get-CoreDescribeTag`,
  which is the part that keeps it fixed: the old inline call sat below the hook and was
  structurally unreachable from Pester, which is exactly why a wrong value shipped unnoticed.
  The new fixture (`New-DotCoreTagFixture` in `tests/_TestHelpers.ps1`) tags one commit
  `v9.9.9` then `v9` in release order, and a companion assertion proves a bare `describe --tags`
  still gets that fixture *wrong* — so if the reproduction ever stops reproducing, the suite says
  so instead of going quietly green.
  (`nvim-sync.ps1`, `starship-sync.ps1`, `nvim/.core-ref`, `tests/_TestHelpers.ps1`,
  `tests/NvimSync.Tests.ps1`, `tests/StarshipSync.Tests.ps1`)

### Docs

- **Why Mason can't install `ruby-lsp` on this host, written down where package
  decisions live.** The winget package the box runs, `RubyInstallerTeam.Ruby.4.0`,
  ships no MSYS2 DevKit, so every gem with a C extension fails to build — `ruby-lsp`
  and `rubocop` both die on `prism`. The error names neither ruby nor the DevKit
  (`No rule to make target '/C/Ruby40-x64/include/ruby-4.0.0/ruby.h'`): with no
  `msys64`, `gem` falls back to scoop's `mingw` make, which has no `rm` and mangles
  the drive-letter path into an MSYS-style one. `docs/PACKAGE-OWNERSHIP.md` now
  carries the symptom, the mechanism, and the one-line elevated fix
  (`ridk install 1 3`), next to the existing ruby-ownership reasoning.

  Confirmed fixed on the reference host on 2026-08-24: `ridk install 1 3` (elevated)
  populated `C:\Ruby40-x64\msys64`, and `gem install ruby-lsp` now builds both native
  extensions clean. That is host state, not repo state — a rebuilt box gets plain
  `Ruby.4.0` again and needs the same command.

  It also records why ruby stays **out** of `winget.json` rather than being declared
  like node was: the lock-drift gate only accepts ids `Update-PackageLock.ps1` can
  resolve to an installed version, so declaring `RubyWithDevKit.4.0` on a box running
  plain `Ruby.4.0` would sit permanently unlockable and red. (`docs/PACKAGE-OWNERSHIP.md`)

## [v1.6.0] - 2026-08-05

### Added

- **psmux power pill — the battery segment the macOS tmux bar has.** New
  `psmux/scripts/psmux-power.ps1`, rendered **right-most** in `status-right`, which is where
  Core puts it too (its last slot is `#{@status_right_os}`, the hook each OS repo fills). It is
  the Windows port of Core's `tmux/scripts/tmux-battery.sh` and uses that scale, so the two
  _terminal_ bars agree: green ≥60 / yellow ≥20 / red <20, with the level glyph swapped for a
  charging bolt on AC and the colour still tracking the level. **One deliberate divergence** —
  Core prints nothing when there's no battery, so its segment vanishes on a desktop; here it
  falls back to Zebar's AC placeholder, a lone green `md-power-plug` 󰚥, since an empty segment
  reads as a broken pill on a desktop-first host. Power state comes from
  `SystemInformation.PowerStatus` (one in-process `GetSystemPowerStatus` read), not
  `Win32_Battery` — a desktop returns nothing from the latter, so "no battery" and "the query
  failed" would be indistinguishable. Refreshed by the existing in-session timer alongside the
  VPN pill, so nothing new touches psmux's synchronous render path. `psmux.conf` seeds
  `@pwr_pill` with `set -og` (only-if-unset) so the desktop plug is right before the first
  tick, while a `prefix + r` reload can't clobber a live laptop reading.
  (`psmux/`, `powershell/os/33-psmux-pill.ps1`)

  Note this means the psmux bar and Zebar disagree between 40 and 60 % — deliberately. The
  bars are matched terminal-to-terminal (psmux ↔ Core tmux) and desktop-to-desktop
  (Zebar ↔ sketchybar), and those two references use different scales.

- **Test coverage for the power pill's every state.** The dev box is a desktop, so the laptop
  branches would otherwise ship unexecuted. `psmux-power.ps1` takes a `-SimulateState` testing
  seam (no host read, no poke) and `tests/Repo.Tests.ps1` asserts each colour and glyph
  threshold — including that a charging 15 % battery stays **red**, which is the case a naive
  "on AC → blue" reading would silently hide.
- **The package-freshness check now validates its own inputs — a wedged scoop bucket is a
  finding, not a silent green.** A bucket is a git clone, and a stuck clone keeps serving
  manifests from whatever commit it froze at. Those stale versions still parse and still
  compare as _matching_, so the check reported "everything's current" on data months old —
  wrong in the **reassuring** direction, the worst way for a check to fail. That is not
  hypothetical: on 2026-08-04 the local `extras` clone had been stuck mid-merge on an upstream
  rename (`UD bucket/pycharm.json`) since mid-July, so `scoop status` called lazygit and
  tailscale "latest version" while the CI bot correctly had them behind. The box contradicted
  CI and the box was wrong.

  `Check-PackageFreshness.ps1` now checks every bucket it reads manifests from — present, a
  real clone, not stuck on a merge/rebase/cherry-pick, clean tree — and **writes a report even
  when nothing looks outdated**, since that silent-green case is the entire point. The warning
  leads the issue body, because it invalidates every row under it. Also catches a bucket the
  `scoop bucket add` loop failed to create (its catch is empty), which today degrades quietly
  into a "no manifest version" skip for every app in it. Unit-tested via a new
  `DOTFILES_PKGFRESH_LIBONLY` hook, matching the `*_LIBONLY` idiom the sync scripts use.
  (`packages/Check-PackageFreshness.ps1`, `tests/Packages.Tests.ps1`)

- **`dotfiles-doctor` now checks scoop bucket health too, because CI structurally can't.** The
  guard above lives in a script whose CI runs on a fresh runner, where buckets are added
  moments earlier and are always clean — so it protects the local-run path but can never
  observe the box this actually happened on. The wedge was a **local** condition that made the
  machine disagree with the bot for three weeks, and the doctor is where "is this box healthy"
  belongs. New `Scoop buckets` row under _Health & toolchain_: `6 bucket(s) clean and pullable`
  when fine, and on a fault it names the bucket, says why (`stuck mid-merge (MERGE_HEAD)`,
  dirty tree, missing directory, not a clone) and hints the exact unwedge.

  `warn`, not `fail` — nothing is broken and no tool is missing; the box just can't be trusted
  to tell you what's current. The detector is **reused** from
  `packages/Check-PackageFreshness.ps1` through its `DOTFILES_PKGFRESH_LIBONLY` hook rather
  than reimplemented, so there's one definition of "this bucket can't be trusted"; the
  dependency deliberately only points this way, since the freshness bot must stay
  self-contained for CI, where the Dotfiles module isn't installed. The whole probe is wrapped
  so a bucket check can never take down a doctor run.
  (`powershell/Dotfiles/Doctor.Helpers.ps1`, `powershell/os/45-doctor.ps1`, `tests/Doctor.Tests.ps1`)

### Fixed

- **The load-budget perf test was measuring the runner, not the code.** `Perf.Tests.ps1`'s
  "dot-sources the tool-independent fragments quickly" timed a single **cold** dot-source, so it
  also charged the fragments for PowerShell's one-time parse/compile and module autoload — work
  they don't do. On a shared GitHub runner that noise is unbounded, and on 2026-08-05 it landed a
  CI run at 3012 ms against the 3000 ms budget: a 0.4 % overshoot on a body whose real cost is
  roughly **100× under** the gate. A re-run passed untouched, which is the tell. A red CI that
  actually means "the runner was busy" is worse than no gate at all, because it teaches you to
  re-run instead of read. Now: one untimed warm-up, then the **fastest of three** timed runs.
  Noise only ever adds time, so the minimum is the closest estimate of true load cost — while the
  regression this exists to catch (a network or subprocess call added to a load path) is slow on
  every run and still trips it. The 3000 ms budget is deliberately unchanged; raising it would
  have hidden the flake instead of removing it. (`tests/Perf.Tests.ps1`)
- **The VPN/IP pill never rendered — a PowerShell splatting bug.** `psmux-netinfo.ps1` poked the
  bar with `psmux set -g @vpn_pill $text`. In argument position a bare `@name` is PowerShell's
  **splatting operator**, so the undefined `$vpn_pill` expanded to nothing and the option name
  was dropped from the command line entirely; psmux received a single positional and silently
  discarded the whole command — exit 0, nothing on stderr, option never set. Every other layer
  (detection, cache file, timer, `psmux.conf`) was working, which is why it survived so long.
  Fixed by quoting `'@vpn_pill'` / `'@vpn_fg'`. (`psmux/scripts/psmux-netinfo.ps1`)
- **A config reload repainted a live pill in the wrong colour.** `@vpn_fg` was defaulted with a
  plain `set -g`, so every `prefix + r` overwrote whatever the refresher last poked. Because the
  pill's _text_ is never defaulted, the two halves then disagreed until the next tick — up to a
  full refresh interval — and these pills encode their state in the colour: an active tunnel kept
  showing its address in the no-tunnel green, losing the orange that is the entire signal. Both
  colour options now use `set -og` (only-if-unset), which still guarantees a non-empty colour on
  first paint. Caught on review of the same mistake in `@pwr_fg`, where it would paint a 15 %
  battery healthy-green.
  `psmux set -g @vpn_pill ''`, but an empty-string argument is dropped on the way to the exe and
  the set no-ops exactly like the splat above. Clearing now uses `set -gu` (unset).
  `psmux-pill-disable` clears the segment too, instead of only stopping the timer.
- **Holding the prefix key shoved the IP pill two columns right.** The prefix/mode indicator sits
  between `#S` and the pill with each branch padded to the same width — but the idle branch was
  three literal spaces, which psmux's parser collapsed to one (see the next entry), against a
  prefix branch of `space + glyph + space` that survived as three. The branches are now spaced
  with `#{p<n>:}` and are five rendered cells each, verified in both directions on a real
  terminal. A test asserts the three branches stay equal width, since eyeballing this is
  exactly what failed before.
- **Multi-space gaps in the status bar were rendering as a single space.** psmux parses option
  values as `split_whitespace()` + `join(" ")`, so every run of spaces collapses to one, quoted
  or not — which means the twelve-space cwd→clock gap added in
  [#163](https://github.com/dotgibson/dotfiles-Windows/pull/163) had never actually widened
  anything. Bar gaps now use **`#{p<n>:}`**, which pads an empty body at _render_ time — after
  the parser has had its way — and is the same idiom Core's `tmux.conf` already uses
  (`#{p19:}`), so the two configs now read the same. The session→IP gap is wider as a result,
  and a test forbids multi-space runs in `status-left`/`status-right` so this can't silently
  regress. Note `#{p<n>:}` only works written directly in the config: a format arriving via a
  user option is not re-expanded, which is the same rule that keeps a `#[…]` style run from
  working inside `@vpn_pill`.
- **Two stale psmux config tests.** They asserted the pill was read via
  `#(cmd /c type %LOCALAPPDATA%…)` and passed only because that string still appeared in the
  _comment block_ describing the retired transport — they had stopped testing anything real.
  Repointed at the live `@vpn_pill` / `@pwr_pill` segments, plus a static guard that every
  `psmux set` in the repo quotes its `@option` name, since the splatting bug above is invisible
  at runtime. (`tests/Repo.Tests.ps1`)

## [v1.5.0] - 2026-08-02

_**Core → Windows parity pass (2026-07).** A focused sweep to close the drift that had
built up between recent `dotfiles-core` / `dotfiles-MacBook` work and the Windows host,
kicked off by a host `:checkhealth` dump. In short: the stale `nvim/` mirror was
re-vendored from Core (bringing the `regex` Tree-sitter parser and the new
`:checkhealth gerrrt` LSP/formatter/linter readiness sections); the native-Windows
clipboard false-warning was fixed upstream in Core and pulled in; the psmux
`:checkhealth` tmux noise was documented as the cosmetic wart it is; and the two
mid-2026 Core CLI tools the
host still lacked were wired up — `jnv` (interactive JSON explorer) and a `web`
terminal-browser verb (via `lynx`, since `w3m` has no scoop manifest)._

_**Status-bar redesign (2026-07/08).** The parity pass then widened into a full bar
rework across both surfaces the host draws — psmux (terminal) and Zebar (desktop) — with
macOS sketchybar as the reference. Both converged on the same **chip-less items on a
transparent bar** language, and `PARITY.md` was rewritten to describe the three-island
layout the macOS bar had already drifted to (adopt, not revert), so the shared contract
is true for both hosts again. Several entries below are live-testing fixes from actually
running it. Per-change detail below._

### Added

- **`jnv` — interactive JSON explorer (fleet parity with Core's `HAVE_JNV`).** Added to
  `packages/scoopfile.json` (scoop Main). A jq-filter editor with a collapsible viewer that
  fills the "explore an unfamiliar JSON response" gap between `jq` (transform) and `gron`
  (grep). Its own command with no alias — `jnv file.json` or pipe into it — like `jq`/`yq`/
  `gron`. This also retires the old `jless`-was-left-out caveat in `docs/TOOLS.md`: `jnv` is
  the packaged interactive explorer now.
- **`web` — terminal web browser verb (parity with Core's `web`).** Added a guarded `web`
  function in `core/00-aliases.ps1` that resolves `w3m`→`lynx`→`links`→`elinks` and runs the
  first present (skipped entirely when none is installed, matching Core). **`w3m` has no scoop
  manifest, so the host packages `lynx`** (Core's own next fallback; scoop Main) in
  `scoopfile.json`. Unlike Core's headless path, `$BROWSER` is never exported — the Windows
  host is GUI-first, so `web` stays an explicit opt-in verb.
- **Command-block separators (parity with Core's `_cmd_block_*`).** A thin full-width rule
  is drawn above each prompt that followed a command, colored by exit status — dim
  (`#414868`) on success, red (`#f7768e`) on failure — turning scrollback into scannable
  blocks. Ported as precmd/preexec (**not** a key handler, so it can't collide with
  PSReadLine vi-mode): the `AddToHistoryHandler` sets `$global:DotCmdBlockRan` (a bare Enter
  never accepts a line, so no rule is drawn on an empty prompt), and
  `Invoke-Starship-PreCommand` draws the rule via `[Console]::Write`. Colour tracks
  `$LASTEXITCODE` (the status reliable at that point); pure-cmdlet failures still surface in
  starship's `[status]`. (`powershell/core/10-tools.ps1`)
- **Zebar caffeine / keep-awake indicator.** A placeholder matching sketchybar's
  `caffeinate.sh` — grey asleep, yellow awake — in the left island. **Visual only for now**:
  it renders state but doesn't yet drive a keep-awake mechanism on the host (see the Caffeine
  component comment in the HTML). (`desktop/zebar/vanilla-clear/`)
- **Zebar battery shows an AC-power placeholder on desktops.** A machine with no battery
  rendered nothing at all, leaving a gap in the right island; it now shows a green plug glyph.
  (`desktop/zebar/vanilla-clear/`)

### Changed

- **Re-vendored `nvim/` from Core** (was `v4.4.0-3`, now current). Brings the Core
  changes that had not yet reached the host: the `regex` Tree-sitter parser (silences
  `:checkhealth noice`'s "regex parser is not installed" cmdline-highlighting warning),
  the new `:checkhealth gerrrt` **LSP / formatter / linter** readiness sections, and the
  `servers/init.lua` read-only `status()` export those sections consume. `nvim/.core-ref`
  updated to the synced commit. (`nvim/`, via `nvim-sync.ps1`)
- **Re-synced `nvim/` to Core `main` `a53ac4f`** — a follow-up mirror picking up the
  `lazy-lock.json` plugin-pin refresh (4 SHAs); `nvim/.core-ref` re-pointed from the
  pre-merge branch tip to `main`. `starship.toml` verified byte-identical to Core (no
  sync needed). (`nvim/lazy-lock.json`, `nvim/.core-ref`)
- **Windows Terminal cursor → `bar`** — `cursorShape` `filledBox` → `bar` to match
  MacBook's ghostty `cursor-style = bar` for cross-terminal parity.
  (`windows-terminal/settings.json`)
- **psmux status bar → Core's centered floating-island look.** Ported Core `tmux.conf`'s
  island redesign to `psmux/psmux.conf`: a 2-line, **centered**, **transparent** bar
  (`status 2` + blank `status-format[1]`, `status-justify centre` — later `absolute-centre`,
  see Fixed — `status-style bg=default`, `bg=default` pill caps + pane borders) with flat **underlined** window tabs
  and `monitor-activity` **•** dots for unseen output (psmux has no `monitor-bell`) — replacing the
  old left-justified opaque-pill bar. All five psmux features were probed as supported
  (psmux 3.3.7) before porting. Stays within psmux's no-shell-out / no-process-table rules:
  the cwd pill keeps `#{b:pane_path}` (OSC 7) and Core's nvim-gated `pane_current_path`
  segment is intentionally **not** ported. (`psmux/psmux.conf`)
- **Zebar adopts sketchybar's floating-islands design, and `PARITY.md` now describes it.**
  The macOS bar had drifted to a 3-island look (transparent bar + bordered panels) without
  the shared contract being updated, so `PARITY.md` was false for one host. Resolved by
  **adopting, not reverting**: the bar goes transparent and `.left`/`.center`/`.right` each
  become a rounded island (`rgba(29,32,47,0.93)` fill, 2px rim, r=9) accented blue/magenta/
  green. Weather moves into the left island (stable-width, non-urgent); two grey `│`
  separators chunk the right island into I/O · load · power, each gated on its own group so
  a provider-startup transient can't leave a stray separator leading the island. `PARITY.md`
  (identical copy in `dotfiles-MacBook`) rewritten to match: three islands, weather left,
  transparent bar geometry, blur off, purple un-reserved and orange added to the palette.
  **Not render-verified on a Windows host** — reload Zebar and eyeball.
  (`desktop/zebar/vanilla-clear/`, `desktop/PARITY.md`)
- **psmux bar is chip-less.** Dropped the rounded pill caps (`@cap_l`/`@cap_r`) from the
  session / cwd / clock / IP segments in favour of plain coloured icon+text on the
  transparent bar — matching sketchybar, Zebar, and `PARITY.md`'s "items are chip-less"
  spec. Also fixes the prefix and copy-mode glyphs being clipped by the cap they sat
  against. (`psmux/psmux.conf`, `psmux/scripts/psmux-netinfo.ps1`)
- **Default psmux session renamed `main` → `Gerrrt`** — both the `30-windows.ps1` auto-launch
  and the `mux` verb default in `32-psmux.ps1`, with the docs/comments that still said `main`
  updated to match. (`psmux/`, `docs/TOOLS.md`, `TERMINAL_WORKFLOW_GUIDE.md`)
- **Zebar weather reads °F** instead of °C (`fahrenheitTemp`).
  (`desktop/zebar/vanilla-clear/vanilla-clear.html`)
- **Zebar workspace pills match sketchybar's `aerospace.sh`.** Only the _focused_ workspace
  is highlighted (blue background, dark text); every other one is a plain grey number with no
  chip — GlazeWM's `.displayed` distinction is deliberately dropped for macOS parity, since
  aerospace shows only the single focused workspace. (`desktop/zebar/vanilla-clear/styles.css`)
- **Zebar spacing and font tuning from live use on a large external monitor.** `--item-gap`
  20px → 8px to match sketchybar's per-item padding (`padding_left` 4 + `padding_right` 4);
  left-island items dropped from a 16px to an 8px margin so both islands read at the same
  density; `--bar-font-size` 16px → 18px, since sketchybar's ~17pt suits a laptop panel but
  reads too small on a large panel (still fits the 28px island; 20px is the next comfortable
  step). (`desktop/zebar/vanilla-clear/styles.css`)

### Fixed

- **psmux tabs no longer drift off-center — `status-justify absolute-centre`.** Plain
  `centre` (Core's value) centers the window list in the gap _between_ `status-left` and
  `status-right`, so the host's variable-width session pill (wider while prefix is active)
  and the `#{b:pane_path}` cwd in `status-right` pushed the tabs off the true middle —
  most visibly as a jump when a pane running nvim widened the right float. Switched to
  `absolute-centre`, which anchors the tabs to the bar's absolute center regardless of
  either float's width. Deliberate divergence from Core's `centre` (see `docs/PORTING-NOTES.md`);
  probed on psmux 3.3.7. This is the real fix for the tab-shifting the equal-width prefix
  cell below was working around. (`psmux/psmux.conf`)
- **psmux IP / VPN pill rendered blank.** Two distinct causes, found in that order. First,
  `psmux.conf` ran `set -gq @vpn_pill ""`, which clobbered the refresher's poked value on
  every `source-file` reload — removed, so `#{@vpn_pill}` persists what the refresher sets.
  The segment still rendered empty, because the option was poked as a single **pre-styled**
  string (`'#[fg=#9ece6a,bold]<glyph> <ip>'`) and an option _value_ embedding a `#[…]` style
  run is not re-interpreted when the format expands it. That's why `psmux-pill-status` showed
  a populated cache (a plain file write, a separate code path) while the bar stayed empty.
  Split the transport to mirror the proven `@tn_*` colour pattern: `@vpn_pill` carries plain
  text only, `@vpn_fg` carries the accent hex, applied in `status-left` as
  `#[fg=#{@vpn_fg}]#{@vpn_pill}`. Only the colour is defaulted in the conf (so it's never
  empty on first paint); defaulting the _text_ is what caused the original clobber.
  (`psmux/psmux.conf`, `psmux/scripts/psmux-netinfo.ps1`)
- **psmux prefix indicator style leaked into the window tabs.** A `#[default]` reset after
  `#{@vpn_pill}` stops the pill's bold/fg bleeding into the tabs. The indicator was also
  widened to an equal-width padded cell (` 󰠠 ` / idle `   `) so its branches couldn't shift
  the tabs — kept for stable width, though `absolute-centre` above is what actually holds
  the tabs still. (`psmux/psmux.conf`)
- **psmux nvim cwd jammed against the clock.** Two passes: the `status-right` cwd↔clock gap
  sat inside a `#{?}` branch and psmux trims in-branch trailing spaces, so it was moved
  outside the branch — then widened (6 → 12 spaces) once the branch fix made the gap
  actually render and it was still too tight to read. (`psmux/psmux.conf`)
- **psmux config warning: `unknown option 'monitor-bell'`.** psmux 3.3.7 doesn't implement
  `monitor-bell` at all — its CLI `setw`/`set` returns exit 0 (so the capability probe was a
  false positive) but the config parser rejects it on load. Removed the setting;
  `monitor-activity` (which psmux does support) stays, so activity dots still work — only the
  bell dot is inert. (`psmux/psmux.conf`)
- **Zebar network readout rendered white instead of blue.** The `.network` module had no
  color class, so only its glyph got the global blue while the ↓↑ throughput values fell
  back to `fg` (white). Added `.network { color: var(--tn-blue) }` so icon **and** values
  are blue, matching sketchybar's `network.sh` (icon + label accent).
  (`desktop/zebar/vanilla-clear/styles.css`)
- **`:checkhealth gerrrt` no longer false-warns about the clipboard on the host.** It read
  "Core's cross-OS clipboard scripts are not on PATH (clip: found, clip-paste: missing)" —
  misleading, since `clip` only resolved to Windows' built-in `clip.exe` and the Unix/WSL
  `clip`/`clip-paste` ladder does not apply on the host: `config/clipboard.lua` wires the
  `clip-windows` provider (`clip.exe` copy + PowerShell paste) instead. Fixed upstream in Core
  (`health.lua` now detects native Windows via `has("win32")` and defers to `:checkhealth
vim.provider` for the live backend) and pulled in with the nvim re-vendor above.

### Docs

- **Documented the psmux `:checkhealth` tmux cosmetic wart** in `docs/PORTING-NOTES.md`:
  psmux has no `show-option` verb, so Neovim's built-in `vim.health` tmux probe shows ❌
  ERRORs and a false "true color could not be detected" ⚠️ — cosmetic only (psmux renders
  24-bit colour natively; nothing functional is affected), and not shimmed on purpose.
- Refreshed the stale "re-vendor `nvim/`" manual step (the full tree is now vendored via
  `nvim-sync.ps1`, and the old `<leader>rc` keymap wart is fixed upstream), and dropped the
  now-inaccurate "Known Windows wart" banner `nvim-sync.ps1` printed after each sync.

## [v1.4.0] - 2026-07-23

### Changed

- **`Dotfiles.psd1` `Author` is now `dotgibson`, not the `Gerrrt` personal account.** The
  repos moved to the org, but the module manifest still presented the personal account as
  the owner — the last spot in the fleet doing so. Metadata only: nothing resolves this
  field, so it's a naming/identity fix rather than a functional one. The remaining
  `Gerrrt` references are all correct and deliberately untouched — the `nvim/lua/gerrrt/`
  namespace and `Gerrrt*` highlight groups (internal identifiers, not paths), historical
  `CHANGELOG` entries recording the migration itself, and attribution to
  `Gerrrt/make-windows-pretty` / `Gerrrt/yasb-glazewm-config`, which are genuinely
  external upstreams still living on that account.

### Fixed

- **`Check-PackageFreshness.ps1` no longer reports padded version strings as updates.**
  The lock is captured from `winget export`, which pads versions to four components,
  while `winget show` reports the source's own form — so `2.7.10.0` in the lock and
  `2.7.10` upstream are one build written two ways. The check compared them as raw
  strings, so three of the four packages in its 2026-07-21 report (`Microsoft.WSL`,
  `QL-Win.QuickLook`, `CharlesMilette.TranslucentTB`) were flagged as behind when they
  were current — and would have been flagged again every week, since re-pinning cannot
  fix a difference that isn't real. New pure helper `Test-PackageVersionMatch` in
  `PackageLock.ps1` compares component-wise with absent trailing components read as `0`,
  and falls back to exact string equality when either side isn't purely numeric-dotted
  (prereleases, scoop's date+hash strings, `nightly`), where there's no safe numeric
  reading. Applied to both the scoop and winget comparison sites. Unit-tested offline in
  `tests/Packages.Tests.ps1`.

## [v1.3.0] - 2026-07-16

### Added

- **The `awesome-windows` sweep's heavier picks** — added in their proper homes rather
  than the always-on CLI core: `syncthing` (P2P sync) to `scoopfile.json` (`main`),
  `tailscale` (mesh VPN; pairs with the WSL bridge) to `scoopfile.json` (`extras`), and
  the GUI screenshot/capture tool **ShareX** (`ShareX.ShareX`) to the opt-out **`gui`
  winget group** in `winget.json` (alongside QuickLook/1Password). All install as plain
  binaries — no service auto-starts. `packages.lock.json` reconciled from the
  Main/Extras + winget manifests (`syncthing 2.1.2`, `tailscale 1.98.9`,
  `ShareX.ShareX 21.0.0`) so the scoop **and** winget drift gates pass; re-run
  `packages/Update-PackageLock.ps1` on a Windows host to confirm installed versions.
- **Three more host CLI tools from the `awesome-windows` sweep** in `scoopfile.json`:
  `yt-dlp` (feature-rich media downloader), `restic` (encrypted incremental backup —
  the stack had no backup tool at all), and `mpv` (scriptable keyboard-driven media
  player; extras bucket). Documented in `docs/TOOLS.md`. `packages.lock.json` reconciled
  from the Main/Extras bucket manifests (`restic 0.19.1`, `yt-dlp 2026.07.04`,
  `mpv 0.41.0`) so the drift gate stays green; re-run `packages/Update-PackageLock.ps1` on a
  Windows host to confirm against installed versions.
- **Five host CLI tools filling genuine gaps** in `scoopfile.json` (all scoop `main`):
  `lsd` (the `eza`-fallback `docs/TOOLS.md` already documented but wasn't installed),
  `gsudo` (in-session `sudo` for Windows — cached elevation, covers Win10), `watchexec`
  (run-on-file-change, the change-driven complement to `viddy`), `trippy` (`trip` —
  mtr/traceroute TUI), and `ast-grep` (`sg` — structural AST search/replace alongside
  `rg`/`sd`). Documented in `docs/TOOLS.md`. `packages.lock.json` was reconciled with
  their Main-bucket versions so the drift gate passes; re-run `packages/Update-PackageLock.ps1`
  on a Windows host to confirm against installed versions. (`jless` was dropped — not in
  the scoop buckets and weak on Windows; `gron`/`jq` cover it.)

### Fixed

- **`psmux/scripts/psmux-cheat.ps1` — `prefix ?` cheatsheet rendered as 3 columns of
  ~1 character each.** The `$rows` array was built from newline-separated `@(...)`
  literals, so PowerShell emitted each inner array as a separate pipeline statement and
  the collecting `@()` flattened them into one string array; `$_[0..2]` then indexed
  single characters (`'psmux'[0]='p'`). Added the leading-comma idiom (`,@(...)`) to each
  row so unrolling preserves the row, plus a comment documenting why it must stay.

## [v1.2.0] - 2026-07-14

### Added

- **QuickLook (`QL-Win.QuickLook`) — macOS-style spacebar file preview** added to the
  optional `gui` winget group (`winget.json` + `packages.lock.json`). Opt-in like the
  rest of the group; deliberately kept out of the core set. Flow Launcher was considered
  and left out — it overlaps PowerToys Run, which the `desktop` group already installs.
- **Everything (voidtools) instant file search + its `es` CLI.** `everything` (the
  MFT-indexed search service, extras bucket) and `everything-cli` (the `es` command,
  main bucket) added to `scoopfile.json` + `packages.lock.json`. `es` pairs with the
  shell — `es foo | fzf`, or as an `FZF_DEFAULT_COMMAND` source — and needs the
  Everything service running, which is why both are installed together.
- **`windows/defaults.ps1` — Windows preferences as code** (the pwsh twin of the sibling
  **dotfiles-MacBook** repo's `macos/defaults.sh`). A handful of privacy/telemetry + Explorer tweaks (disable the
  advertising ID, Start-menu suggestions, Bing-in-Start; show file extensions; open to
  This PC) codified as idempotent **HKCU** registry writes — no admin, nothing
  machine-wide. `-DryRun` previews, `-RestartExplorer` applies shell changes now. The
  point: the tweaks live in git (diffable, reproducible) instead of a one-shot debloat
  GUI. Standalone/opt-in — it is not wired into `install.ps1`.
- **jujutsu (`jj`) config on the host.** New `jj/config.toml` — the host-side twin of
  Core's `core/jujutsu/config.toml` — is symlinked to `%APPDATA%\jj\config.toml` (jj's
  native Windows config location) via `Get-DotfilesLinkPlan`, so the `jjs`/`jjl`/`jjd`
  aliases land on the same log-first, colocated-git setup as the Unix fleet. Windows-safe
  deviation: the pager is jj's built-in (`:builtin`) since Core's `less -FRX` isn't on the
  host. Identity stays unset (set once per machine with `jj config set --user …`).
- **Windows↔Mac terminal parity pass — the PowerShell/psmux/Windows Terminal stack
  now matches the Core (zsh) baseline the Mac inherits, wherever it's reproducible.**
  - _Git shorthands:_ the **full curated `git.zsh` set** (~55 `g*` verbs) is now on the
    host — `gap`, the `gca`/`gcam`/`gc!`/`gcn!` commit family, `gb*` branch, `gcb`/`gcom`/
    `gsw`/`gswc`/`gswm` checkout/switch, `gds`/`gdw`, `gloga`/`glol`/`glola`, `gf`/`gfa`/
    `gpr`/`gpu`, **`gpf` = `push --force-with-lease`** (the safe force), the `gsta*` stash
    and `grb*` rebase families, `grh`/`grhh`/`grs`/`grss`, `gr`/`grv`/`gm`/`gma`, plus
    `gdft` (difftastic) and `jjs`/`jjl`/`jjd` (jujutsu). The built-in PowerShell aliases
    that shadow a git shorthand (`gc`→Get-Content, `gcm`→Get-Command, `gp`→Get-ItemProperty,
    `gl`→Get-Location, `gm`→Get-Member, `gcb`→Get-Clipboard) are removed at load so the
    functions win — which also **fixes `gl`/`gc`/`gcm`/`gp`, previously shadowed** and
    silently not doing their git thing. `gbD` (force-delete) is dropped: PowerShell is
    case-insensitive, so it can't coexist with `gbd` (use `gbd -D`).
  - _Modern-CLI aliases:_ `df`→duf, `fm`/`y`→yazi, `top`/`htop`→btop, `tree`→eza,
    `ping`→gping, `cdi`→zoxide interactive, and `notes`.
  - _Functions:_ `ports` (listening sockets + process), `cdup`, `fcd`, `genpw`
    (crypto RNG), `please` (elevated re-run of the last command), and `pullall`
    (parallel fast-forward of every repo under a dir).
  - _Tools:_ `gping`, `difftastic`, and `jj` (jujutsu) added to `scoopfile.json`
    (+ `packages.lock.json`); the difftastic difftool + `dft` alias added to `git/.gitconfig`.
  - _psmux keys:_ full-span splits (`\`/`_`), zoom (`m`), kill/swap (`x`/`X`), toggle
    titles (`P`), synchronize-panes (`*`), a floating popup (`F`), window cycling
    (`Alt+Shift+H`/`L`), rename/kill window (`,`/`&`), enriched vi copy-mode
    (`Enter`/`v`/`C-v`/`Escape`), `R`/`S`/`d` QoL, double-tap-prefix → last-window, and a
    new **`prefix + u` URL picker** (`psmux-url.ps1`, host port of tmux-fzf-url). The
    cheatsheet moved from `prefix + D` to **`prefix + ?`** to match Core's tmux.
  - _`Ctrl+\`_ now toggles PSReadLine predictions, mirroring zsh's `autosuggest-toggle`.
- **A real `winget import`-compatible manifest and a `winget configure` baseline.**
  `winget.json` is this repo's own shape (`{ packages: [ id | { id, group } ] }`) so
  the installer can carry optional-group tags — which means it is _not_ consumable by
  `winget import`. New `packages/Export-WingetImport.ps1` projects it down to the
  official export schema at `packages/winget-import.json`, so a fresh box restores the
  whole set in one command (`winget import -i packages/winget-import.json …`);
  `-Frozen` pins versions from `packages.lock.json`. New root `configuration.dsc.yaml`
  goes further — an idempotent `winget configure` baseline that also enables Developer
  Mode (symlinks without an admin prompt).
- **Windows Terminal "PowerShell (JetBrains Mono)" profile.** `JetBrainsMono-NF` was
  installed by `scoopfile.json` but unused; it now has a home as a second pwsh profile,
  alongside the CaskaydiaCove default.
- **PSReadLine `F2` toggles the prediction view** (inline ghost ⇄ multi-row ListView)
  on demand, and the prediction UI is now tinted to the Tokyo Night palette instead of
  PSReadLine's default grey. The low-churn InlineView stays the default.
- **Tab-completion of local branch names for bare `git`** after a ref-consuming verb
  (`checkout`/`switch`/`merge`/`rebase`/`branch`) — filling the gap left by running no
  posh-git.

### Changed

- **Windows Terminal now matches Ghostty's look:** default font size **13 → 16** and
  **`useAcrylic: true`** (opacity stays 90) so the background is frosted glass like
  Ghostty's `background-blur`, rather than flat 90% opacity. The JetBrains Mono profile
  is bumped to 16 too.
- **PSReadLine history depth raised 50000 → 200000**, matching Core's zsh
  `HISTSIZE`/`SAVEHIST`.
- **delta already followed the Tokyo Night `ansi` theme here; Core adopts `ansi` too**
  (was `TwoDark`) so `git diff` renders identically on both OSes.
- **Windows Terminal opts into the AtlasEngine renderer explicitly**
  (`useAtlasEngine: true` in `profiles.defaults`) — it's the modern default, but the
  setting documents intent and guards an older WT build.
- **`dotfiles-doctor` and `core version` spawn one fewer `git` per run.** The "Repo
  version" detail collapsed two of its three `git` invocations into a single
  `git log -1 --format='%h%n%cs'`.

- **GlazeWM keymap reconciled with the Mac's AeroSpace into one shared cross-OS keymap.**
  The tiled desktop now has identical muscle memory on Windows and macOS: `desktop/glazewm/config.yaml`
  is kept keystroke-for-keystroke in step with `dotfiles-MacBook/aerospace/aerospace.toml`.
  Workspaces trimmed from 9 to **5** (matching AeroSpace's persistent 1–5); resize mode is now
  HJKL-only (arrow duplicates removed). Bindings with no identical AeroSpace equivalent were dropped
  for strict parity: minimize (`Alt+M`), toggle-tiling (`Alt+T`), pause mode (`Alt+Shift+P`), redraw
  (`Alt+Shift+W`), exit-WM (`Alt+Shift+E`), and directional move-workspace-to-monitor
  (`Alt+Shift+A/S/D/F`). Quit GlazeWM from its system-tray icon now that `wm-exit` has no bind.
  `desktop/README.md` updated to match.

### Removed

- **Dropped Visual Studio Code, Obsidian, and Firefox from the winget manifest.** VS Code
  was a core (always-installed) package; Obsidian and Firefox sat in the optional `gui`
  group. All three are editor/browser/app preferences rather than part of the host
  toolchain, so they're no longer installed by `bootstrap`/`install.ps1`. Removed from
  `winget.json` and `packages.lock.json` (the `gui` group is now just 1Password — the app
  and its CLI). Existing
  installs are untouched — this only stops future auto-installs; add any back by hand
  (`winget install …`) if you want it.

### Fixed

- **The multi-flavor Windows Terminal settings link no longer prints a "target folder
  not found — skipping" warning per flavor you don't have.** After the three-flavor
  support landed (Store / unpackaged / Preview), `install.ps1` warned once for each
  absent flavor and `dotfiles-doctor` showed three link rows (two forever "skipped") —
  noise, since you normally have exactly one WT install. Both now treat the flavors as
  a group: link whichever is present, stay silent about the rest, and warn/skip once
  only when **no** Windows Terminal is installed at all.
- **Windows Terminal settings now link for a scoop/unpackaged or Preview WT, not just
  the Store build.** `Get-DotfilesLinkPlan` (`powershell/core/05-lib.ps1`) hardcoded the
  packaged `…WindowsTerminal_8wekyb3d8bbwe\LocalState` path, and the row self-skips when
  that parent is absent — so an unpackaged WT silently never got its `settings.json`.
  Two more plan rows cover `%LOCALAPPDATA%\Microsoft\Windows Terminal\` (unpackaged) and
  the `…WindowsTerminalPreview…` package; only the installed flavor's row links.
- **`packages.lock.json` pinned 1Password to a range (`> 8.12.24.34`), not an exact
  version** — defeating `-Frozen` reproducibility for that one package. Pinned to an
  exact version (regenerate on a real box with `Update-PackageLock.ps1`).
- **GlazeWM and Zebar failed to install (`winget … NO_APPLICATIONS_FOUND`).** The
  `desktop` group used the CamelCase winget IDs `glzr-io.GlazeWM` / `glzr-io.Zebar`,
  but the community manifests publish them **lowercase** (`glzr-io.glazewm` /
  `glzr-io.zebar`) and `winget install -e` is case-sensitive — so both were skipped
  while PowerToys/TranslucentTB installed fine. Corrected the IDs in `winget.json`,
  `packages.lock.json`, and the docs.
- **`bootstrap.ps1` handoff to `install.ps1` failed with "A positional parameter
  cannot be found that accepts argument '$null'".** When no `DOTFILES_BOOTSTRAP_ARGS`
  were set (the common case), `Get-BootstrapInstallArgs` returned `@()`, which
  PowerShell unrolls to `$null`on assignment; splatting`$null` into the
  switch-only `install.ps1` passed a literal `$null`positional argument. The call
site now wraps the result in`@()`and guards the splat, so a fresh`.\bootstrap.ps1`(or the`irm | iex` one-liner) runs the installer cleanly.

### Added - v1.2.0

- **Zebar bar gains pomodoro, media controls, and a power menu.** Cherry-picked from
  [`Gerrrt/yasb-glazewm-config`](https://github.com/Gerrrt/yasb-glazewm-config) into the
  `vanilla-clear` widget: a 25/5 pomodoro (click to start/pause, right-click to reset),
  now-playing title/artist with prev/play-pause/next (Zebar `media` provider), and a
  lock/sleep/restart/shutdown power menu (via `shellExec`, with `shutdown`/`rundll32`
  whitelisted in `zpack.json`'s `privileges.shellCommands`). The `zebar` client import is
  bumped to the `@3` major to match the pinned app so those providers/APIs are present.
- **Opt-in tiling-desktop layer (`desktop/`).** A new optional layer that rices the
  _desktop_ on top of the shell host, adapted from `Gerrrt/make-windows-pretty` and
  retuned to the fleet's Tokyo Night Storm palette. Ships **GlazeWM** (i3-style tiling
  WM), a **Zebar** top bar (the buildless-React `vanilla-clear` widget as a native
  Zebar **v3 widget pack** (`zpack.json`), wired to GlazeWM for live, clickable
  workspaces), and adds **PowerToys** + **TranslucentTB**.
  All four install via the new `desktop` **optional package group** in `winget.json`
  (opt out at the picker or with `DOTFILES_PKG_GROUPS`), pinned in `packages.lock.json`.
  `desktop/glazewm/config.yaml` and the Zebar widget are symlinked into `~/.glzr` by the
  shared link plan, so `dotfiles-doctor` verifies them and `uninstall.ps1` removes them.
  The GlazeWM keymap is deliberately re-bound off `Alt+<arrow>` (which Windows Terminal
  uses for pane focus) to **vim keys** (`Alt+H/J/K/L`), and `Alt+Enter` launches `wt`.
  Setup + full keymap in `desktop/README.md`.
- **`duf` added to the scoop manifest.** The one modern-CLI tool `core-doctor`
  probes for that was missing from the Windows package set (macOS's Brewfile and
  the Linux lists lacked it too) — now installed from scoop `main` and pinned in
  `packages.lock.json`, closing the last doctor-tool gap on Windows.
- **`/release-readiness` + `/release-notes` routines** (`.claude/commands/` +
  `.github/workflows/claude-routines.yml`). The Windows twin of Core's release
  routines: `release-readiness` reads the Conventional Commits + CHANGELOG since the
  last **deliberate** release and files a **go/no-go verdict with the recommended next
  version** — purpose-built for Windows' quirk that `auto-tag` patch-bumps on
  nvim/starship mirror-syncs, so meaningful `feat`/`perf` work drifts under patch tags
  (the tag line has run ahead of the CHANGELOG headings); `release-notes` drafts the
  CHANGELOG entry from those commits. Both report-first (file a deduped issue, change
  nothing). `release-notes` is dispatch-only; `release-readiness` also runs a monthly
  nudge. **Inert by default** — dormant until a `CLAUDE_CODE_OAUTH_TOKEN` repo secret
  is added. Run via **Actions → claude-routines → Run workflow → routine**.

### Documentation

- **README second-pass polish.** The `dotgibson` shield now tracks the
  `dotfiles-core` release version (the system's version); dropped the showcase
  and LinkedIn shields for a one-line header (LinkedIn moved to Contact);
  "Explore the docs »" and the `[docs]` link now point at the documentation hub
  root (`/docs`); and About gained `Languages` (PowerShell) + `Tools` (Windows
  Terminal, Scoop, WinGet, psmux) subsections. The machine-checked Layout box and
  bootstrap SHA marker are unchanged.
- **README rebuilt as a lean showcase landing page.** Brought the README up to
  the `dotfiles-core` exemplar bar — a reference-style shields header, the org
  logo, a collapsible TOC, then a lean body (lead, three-layer at-a-glance, real
  Getting Started, a host-specific contribution contract, License/Contact). The
  lead states plainly that this host **replicates** Core in PowerShell rather than
  vendoring it. Deep detail (the fragment loader, coverage gate, and WSL bridge)
  now defers to the documentation hub and the migrated architecture audit. Added
  a `.markdownlint.jsonc` (mirrored from Core) scoping the showcase HTML via MD033
  `allowed_elements`.
- **`aliases.md` was missing three whole sections.** `os/33-psmux-pill.ps1`
  (`psmux-pill-now`/`-enable`/`-disable`/`-status`), `os/40-maint.ps1`
  (`maint-install`/`-run`/`-log`/`-status`/`-uninstall`), and `os/45-doctor.ps1`
  (`dotfiles-doctor`) had zero cheat-sheet coverage. Added sections for all
  three, and filled in the corresponding `CLAUDE.md` "Where things are" gaps
  (`git/`, `maint/`, `ssh/`, `docs/`, `tests/`).

### Fixed - v1.2.0

- **`fix(module)`: the `Dotfiles` module surface runs under `Set-StrictMode -Version Latest`.**
  The non-interactive helper surface (`Dotfiles.psm1` → `core/05-lib.ps1` + the
  `*.Helpers.ps1`) had no strict-mode guard, so a typo'd variable, a missing property, or a
  bad array index silently returned `$null` instead of erroring. StrictMode is now set inside
  the module — **scoped to the module**, so even under `Import-Module -Global` the interactive
  session stays lenient (a blanket StrictMode on the dot-sourced interactive layer would change
  everyday shell behaviour, which is why it stays off there). The `Serve`/`Doctor`/`Help`/`WslBridge`
  suites already exercise the surface via `Import-Module`, and `Lib.Tests.ps1` now sets StrictMode
  too, so CI validates the helpers under strict mode.
- **`fix(profile)`: the local-modules `PSModulePath` dedup guard compares literally.**
  `profile.ps1` used `-notlike "*$LocalModules*"`, which treats the path as a **wildcard**
  pattern — a `%LOCALAPPDATA%` containing `[` or `]` (e.g. a `user[1]` name or a redirected
  profile) could mis-fire the guard and re-prepend `PSModulePath` on every shell start. It now
  splits on the path separator and uses `-notcontains` (a literal, case-insensitive compare).
- **Runaway `git.exe` processes that blocked updating git.** git gets spawned all
  the time without you asking — starship's `git_*` prompt modules on every render,
  the background `scoop update` bucket pulls in `core/15-update.ps1`, the daily
  maint job. Any of those can wedge on an INTERACTIVE credential prompt (git's own
  terminal prompt, or a Git Credential Manager dialog) in a context with nobody to
  answer, so the `git.exe` waits forever and the next spawn stacks another —
  hundreds of orphans that hold the git binary busy so `scoop update git` /
  `winget upgrade Git.Git` can't replace it. Fix: a new early fragment
  `core/08-git-safety.ps1` exports `GIT_TERMINAL_PROMPT=0` + `GCM_INTERACTIVE=Never`
  (before `15-update` and the prompt tools load) so shell-spawned git FAILS FAST
  instead of blocking on auth; escape hatch `DOTFILES_GIT_ALLOW_PROMPT=1`, and an
  already-set value is honoured. Adds a `git-reap` (`Reset-StuckGit`) verb to kill
  a pile that already formed. Paired with Core pinning starship `command_timeout`
  (reaps read-only prompt-git that wedges on a slow FS), synced into
  `starship/starship.toml` here (`.core-ref` bumped).

- **Large multi-line pastes no longer switch modes / reorder text / run vim
  commands.** Root cause: `core/10-tools.ps1` sets `EditMode Vi`, and PSReadLine
  versions before 2.2.0 have no bracketed-paste support, so a pasted block is
  replayed keystroke-by-keystroke and `:`/`d`/`i`/`a`/`o`/`Esc` are taken as Vi
  commands. Fix: bumped the `PSReadLine` pin in `packages/modules.ps1` from
  `2.2.0` to `2.3.6` (the current gallery release; first paste-safe release is
  2.2.0), kept Vi mode (deliberate parity with Core's zsh-vi-mode), and added a
  cheap `(Get-Module PSReadLine).Version` guard that emits a one-line
  `Write-DotWarn` with the upgrade command if a stale in-box PSReadLine (< 2.2.0)
  is loaded, so a stale box self-diagnoses. `tests/Repo.Tests.ps1` now asserts the
  `>= 2.2.0` floor.
- **Windows nvim plugins are now pinned to Core's `lazy-lock.json` like the rest
  of the fleet.** `nvim-sync.ps1` previously excluded `lazy-lock.json` from the
  `robocopy /MIR` (`/XF`) as "env-specific" — but it pins plugin commit SHAs,
  which are cross-platform, so Windows nvim floated on plugin HEAD while every
  Unix repo (and Core's weekly nvim-lock bot) stayed pinned. The sync now mirrors
  it; the file is removed from `.gitignore`, committed (from Core v2.4.1), and the
  nvim parity gate (`tests/Assert-NvimParity.ps1`) now includes it so the pin
  can't drift. Also bumped stale `nvim/.core-ref` provenance from v2.3.0 (6e923f9)
  to v2.4.1 (75195df) so fleet-drift stops falsely reporting Windows behind.

## [v1.1.0] - 2026-06-29 — DX/UX overhaul

A structural + terminal-UX pass focused on a world-class bootstrap and shell
experience, grouped by theme.

### Security / robustness (install)

- **`install.ps1` now uses `-LiteralPath` for every existence/copy/move/remove**
  in `Link-Item` and the seed/ppm steps. Bare `Test-Path`/`Copy-Item`/`Move-Item`
  treat `[`/`]` as wildcards, so a profile path containing brackets could read an
  existing real config as absent — skipping the back-up branch and clobbering it
  with no `.bak`. Brackets are now matched literally.
- **`DOTFILES_PPM_REF` is rejected when it begins with `-`**, closing the
  argument-injection seam (e.g. `--upload-pack=…`) that `bootstrap.ps1` already
  guards for `DOTFILES_REF`. The ppm `git checkout` also gained a `--`
  ref/pathspec separator to match (disambiguation, not the injection guard).
- **Dependency probes scoped to real executables** — `Get-Command gum/git/scoop/winget`
  now pass `-CommandType Application`, so a user-defined function/alias of the same
  name can no longer satisfy a presence check (the repo's profile encourages such
  wrappers, which previously could flip `Test-DotGum` true with no real `gum`).

### CI / structure (backend)

- **`nvim-sync` bot** (`.github/workflows/nvim-sync.yml`) — runs `nvim-sync.ps1`
  weekly (and on demand) and opens a PR when Core's `nvim/` tree has actually
  moved ahead, so the host editor config can't silently fall behind. Judges drift
  on the Lua tree only (ignores `.core-ref`'s per-run timestamp). First-party
  (`GITHUB_TOKEN` + `gh`), no third-party action.
- **`.core-ref` records the Core release tag** — `nvim-sync.ps1` now stamps a
  `tag` field (`git describe --tags` of the vendored commit) alongside `commit`,
  so dotfiles-core's `fleet-drift.sh` can label the Windows row by release name
  (e.g. `v2.0.0`) like the Unix repos' `core.lock` `core_tag`, instead of a bare
  SHA. Best-effort and backward compatible: the line is omitted when Core carries
  no tag (the `commit` SHA stays the source of truth and the drift verdict). Read
  path covered by a new `Get-CoreRefField` test case.
- **`package-freshness` bot** (`.github/workflows/package-freshness.yml` +
  `packages/Check-PackageFreshness.ps1`) — weekly on `windows-latest`, resolves the
  live scoop/winget version of each managed app and files a deduplicated findings
  issue when any is ahead of `packages.lock.json`. Findings only: re-pinning still
  runs locally via `Update-PackageLock.ps1` (it needs the apps installed).
- **Hermetic, incremental CI** — GitHub Actions pinned to commit SHAs; Pester and
  PSScriptAnalyzer pinned to exact versions; PSGallery modules cached; a
  `detect-changes` gate skips the Windows jobs for docs-only changes.
- **PSScriptAnalyzer signature gate** — after the pinned install, CI asserts the
  module manifest is Authenticode `Valid` and Microsoft-signed before running the
  analyzer, failing the build otherwise. Closes the last supply-chain gap in the
  fleet-wide CI-tool-download hardening (the Windows analogue of the SHA-256
  verification the Linux gate tools get via dotfiles-core's `setup-core-tools`).
- **Coverage gate** — Pester enforces ≥85% coverage on the pure-helper library.
- **`uninstall.ps1`** — reverse the bootstrap; removes only symlinks that point
  back into the repo, with `-DryRun` / `-RestoreBackups`.
- **Pre-commit hook** — `.githooks/pre-commit` runs the dependency-free validator;
  `install.ps1` wires `core.hooksPath`.
- **Fragment-load health gate** — the profile records any fragment that fails to
  load; `dotfiles-doctor` reports it.
- **More host-layer tests** — extracted pure helpers (`ConvertTo-WslPath`,
  `Get-FragmentHealthResult`, the uninstall link map) with behavioral tests.
- **Pinned module floors** — `packages/modules.ps1` carries `-MinimumVersion`
  floors for a reproducible baseline without freezing maintenance updates.
- **Dependabot** for the pinned actions.
- **Install transcript log** under `%LOCALAPPDATA%\dotfiles\logs`.
- **editorconfig enforcement** (final newline / trailing whitespace / LF) in the
  validator and Pester suite.
- **Manifest provenance** — winget ids must be `Publisher.Package`; scoop apps
  must name a declared bucket.
- This changelog.

### Terminal UX

- **`install.ps1 -DryRun`** previews every change and mutates nothing; `-Help`
  prints usage; `-NonInteractive` / `-Yes` for unattended runs.
- **Graceful interrupts** — `install.ps1` and the package installer print where
  they stopped (and close the log) on Ctrl-C or error.
- **Unified error/warning layout** — `Write-DotErr` / `Write-DotWarn` used across
  the entry points.
- **`NO_COLOR` + `DOTFILES_ASCII`** fallbacks across every renderer.
- **Install progress** — per-package `[n/total]` with elapsed time.
- **Interactive overwrite** — confirm before backing up a real user file; stale
  links are rewired silently.
- **Tab-completion** for `dothelp` filters, derived from the catalog.
- **Zero-config onboarding** — prompt for git name/email at install time.
- **`dotfiles-doctor -Fix`** opt-in remediation for the common issues.
- **`dothelp -i`** fuzzy command picker (fzf) that copies the pick.
- **`serve -Local`** — opt-in localhost-only bind (`127.0.0.1`) for the quick
  CWD HTTP server; LAN exposure stays the default.

### Fixes

- **Retired the `debian` WSL-jump helper** — `dotfiles-Debian` is no longer part of
  the fleet and Debian isn't a target distro, so the `debian` shortcut is removed
  from `os/31-wsl-bridge.ps1` (function + `provides:` line), the `dothelp` WSL-bridge
  catalog (`Help.Helpers.ps1`), and the module header comment (`Wsl.Helpers.ps1`).
  `kali` and the generic `cdwsl [distro]` remain for jumping into any WSL distro.
- **`md` no longer shadows `mkdir`** — the glow markdown-render alias was bound to
  `md`, clobbering PowerShell's built-in `md` (mkdir). It's now `gmd`; `md` is
  mkdir again. README, `docs/TOOLS.md`, and the `dothelp` catalog updated.
- **`tools` command implemented** — the cheatsheet advertised `tools` ("open the
  host tool docs") but nothing defined it. It now renders `docs/TOOLS.md` (glow →
  bat → nvim → plain), and is listed in `dothelp`.
- **Dead-shim guards for `fif` / `fbr`** — a tool that _resolves_ on PATH but
  won't _launch_ (a stale Chocolatey shim, or a scoop shim whose app was removed,
  shadowing the real binary) produced raw `Program rg.exe failed to run` /
  `cannot find file ...fzf.exe` errors. A new `Test-CmdRuns` helper probes
  executability so `fif`/`fbr` (and the same class of `Ctrl+t`/`Ctrl+r` breakage)
  fail with an actionable fix hint instead.
- **`dotfiles-doctor` now checks executability** — a new _Core toolchain runs_
  probe flags tools that resolve but won't launch, which the resolve-only check
  could not see.
- **`tools` / `gmd` no longer abort when `less` is absent** — glow (and bat) page
  through `$PAGER`, defaulting to `less`, which isn't on a stock Windows box, so
  `glow --pager` died with `exec: "less" not found`. Both now pass paging flags
  only when a pager actually exists and render inline otherwise.

_Per-finding backlog IDs and their status live in
[`docs/ARCHITECTURE-AUDIT.md`](docs/ARCHITECTURE-AUDIT.md) — the single ID
registry, so this log stays prose with no competing `B#`/`U#` scheme._
