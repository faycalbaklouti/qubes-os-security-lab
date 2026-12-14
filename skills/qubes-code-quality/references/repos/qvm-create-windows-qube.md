# qvm-create-windows-qube

| | |
|---|---|
| Family | `windows` ([family guide](../families/windows.md)) |
| Languages | Shell, PowerShell |
| Test | create a Windows qube end to end with the changed script |
| Lint | `bash -c 'shopt -s globstar nullglob; shellcheck --external-sources --source-path=SCRIPTDIR **/*.sh'` |
| Reuse | the existing helper functions in the scripts |
| Fixtures | none |

## 1. What it is

Dom0 shell automation tool (`qvm-create-windows-qube`) and companion `windows-mgmt` scripts (`install.sh`, `windows/create-media.sh`, `windows/isos/mido.sh`), Windows answer files (`windows/answer-files/*.xml`), and post-install guest scripts (`post/`, `tools/auto-qwt/`) that create air-gapped Windows qubes with Qubes Windows Tools. Originally written by Elliot Killick under the MIT license and now maintained under `QubesOS` by `marmarek` and `fepitre`.

## 2. Code style

- Languages and layout: Bash for `qvm-create-windows-qube`, `install.sh`, `windows/create-media.sh`, `windows/clean-timestamps.sh`, `tools/pack-auto-qwt.sh`, `tools/unpack-qwt-installer.sh`; strict POSIX `sh` (with `exec dash` if available, `windows/isos/mido.sh:1-11`) for `mido.sh`; Windows `.bat` (10), `.ps1` (1), `.vbs` (1), and unattended `.xml` answer files (13).
- Line endings: **LF** across all `.sh`, `qvm-create-windows-qube`, `.xml`, `.bat`, `.ps1`, and `maintainers.asc`; only the 3 `.cer` files use CRLF. Keep LF in all scripts and XML.
- Formatting: 4-space indentation everywhere (0 tabs in `.sh`, `.xml`, `.bat`, `.ps1`). Line length is not enforced (`.sh` p50=25, p90=91, max=498; `.xml` p90=79).
- Shell idioms: MIT license header, lowercase `snake_case` variables and functions (`wait_for_shutdown_or_qwt`, `clean_exit`), double-quoted expansions, `getopt` for CLI options (`qvm-create-windows-qube:100-180`), `trap error ERR` (`qvm-create-windows-qube:25`) or `trap clean_exit EXIT` (`windows/create-media.sh:91`). Log via `echo_ok`/`echo_info`/`echo_err` using `printf "%b%s%b" ... >&2` to avoid terminal escape-sequence injection (`qvm-create-windows-qube:15-17`, `mido.sh:24-26`).
- Untrusted input and security boundaries: dom0 MUST NOT parse stdout or variables from untrusted `windows-mgmt` or the Windows guest; pass only exit codes via `qvm-run -q` (`README.md:104-106`, `qvm-create-windows-qube:263,276,287`). Copy files into dom0 with `qvm-run -p --filter-escape-chars --no-color-output` (`install.sh:115`). Validate CLI inputs in dom0 upfront (`is_dom0`, `/etc/qubes-release`, `qvm-check`, numeric checks, `qvm-create-windows-qube:164-291`). In `airgap()`/`break_airgap()`, always add the new `qvm-firewall` rule before deleting the old one so the rule list is never empty (`qvm-create-windows-qube:45-55`, commit `ce2aa58`). `mido.sh` downloads over HTTPS to `.UNVERIFIED` and verifies SHA-256 before renaming. `clean-timestamps.sh` zeroes ISO/file mtimes via `datefudge --static @0` and `touch --no-dereference --date @0`.
- Comments: explain why (race workarounds, Windows quirks, links to upstream docs/issues) using `#` in shell/PS1, `::` in `.bat`, `'` in `.vbs`.

## 3. Tests and CI

- Automated lint (`.travis.yml`, legacy Travis config; no `.gitlab-ci.yml`):
  - `bash -c 'shopt -s globstar nullglob; shellcheck --external-sources --source-path=SCRIPTDIR **/*.sh'` (passes with 0 warnings on `master`).
  - Also run `shellcheck --external-sources qvm-create-windows-qube` (not covered by `**/*.sh`; `master` has 2 `SC2317` info notes at lines 286 and 290; add no new warnings).
  - Keep `mido.sh` clean under `shellcheck -s sh` and executable under `dash`.
- Functional verification: no automated unit tests. Test end-to-end on Qubes OS 4.3 (Fedora and Debian templates for `install.sh`, full Windows 10 and/or Windows 11 creation, and `mido.sh` downloads if touching Mido).

## 4. Packaging

- No RPM, Debian, Arch, or `.qubesbuilder` packaging. Users install via `install.sh`, which clones the repo into `windows-mgmt`, imports `maintainers.asc`, runs `git verify-commit`, and copies `qvm-create-windows-qube` to `/usr/bin/qvm-create-windows-qube`.
- `maintainers.asc` holds authorized maintainer PGP keys (updated only by maintainers, e.g. `3fbedc6`, `3da35c5`). No `version` file or changelog to bump.

## 5. Commits

- Sample (`git log --since=2024-12-14 --no-merges`, default branch `master`): 15 human commits (1 merge; 0 excluded). Authors: Marek Marczykowski-Górecki (14), Frédéric Pierret (1).
- Subject length: median 37, p90 56, max 57 chars (last 200: median 30, p90 48, mostly Elliot Killick).
- Prefixes: 1/15 (`Win11:`; last 200: 25.0%, e.g. `Mido:`, `optimize.bat:`, `install.sh:`, capitalized after colon). Unprefixed subjects are capitalized imperative sentences (14/14). Zero trailing periods.
- Bodies and trailers: 10/15 (66.7%) carry prose bodies (1–11 lines explaining failure modes and workarounds); 0 `Signed-off-by:` trailers; 3/15 reference `QubesOS/qubes-issues#N`. No `Co-authored-by:` trailers.
- Signing and granularity: **100% OpenPGP-signed** (15/15 and 200/200; `README.md:116`: `"Should signing ever cease, assume compromise"`). Median 1 file changed (p90 3).

## 6. PR descriptions

- Dataset (the PR export, 25 PRs: 14 human merged, 6 human closed, 5 open): human merged PRs have median 15.0 visible words, p75 24.5, max 307 (values: 0–307; 1/14 headings, 2/14 bullets, 2/14 code blocks, 1/14 folds, 2/14 issue refs).
- Merged examples:
  - [PR #86](https://github.com/QubesOS/qvm-create-windows-qube/pull/86) (17w, marmarek): states test scope directly (`"This is lightly tested on Win10 pro, more tests are coming."`).
  - [PR #58](https://github.com/QubesOS/qvm-create-windows-qube/pull/58) (13w, marmarek): one sentence (`"It's the same as R4.1 as far as this script is concerned."`).
  - [PR #22](https://github.com/QubesOS/qvm-create-windows-qube/pull/22) (46w, windgmbh): short prose plus collapsed `<details>` helper script.
- Closed unmerged (6): [PR #40](https://github.com/QubesOS/qvm-create-windows-qube/pull/40) (too many changes bundled; split into #42/#43), [PR #41](https://github.com/QubesOS/qvm-create-windows-qube/pull/41) (mangled branch), [PR #51](https://github.com/QubesOS/qvm-create-windows-qube/pull/51) (temporary workaround in README), [PR #62](https://github.com/QubesOS/qvm-create-windows-qube/pull/62) and [PR #77](https://github.com/QubesOS/qvm-create-windows-qube/pull/77) (replaced by simpler maintainer fixes), [PR #88](https://github.com/QubesOS/qvm-create-windows-qube/pull/88) (redundant README edit).
- For our PRs: concise plain prose, `[kind:priority]` title suffix, full test traces in `<details>`, end with `Written with AI assistance.`.

## 7. What reviewers ask for

Current reviewers are `marmarek` and `fepitre` (historically `ElliotKillick`).
- Clean history: drop broken commits by force-pushing instead of adding a revert commit: [PR #101](https://github.com/QubesOS/qvm-create-windows-qube/pull/101) (`"Can you force-push to remove the not working stripping NUL commit, instead of just reverting it?"`).
- OpenPGP-signed commits: [PR #98](https://github.com/QubesOS/qvm-create-windows-qube/pull/98) (`"signed my commit now and force pushed to pass the check"`), [PR #87](https://github.com/QubesOS/qvm-create-windows-qube/pull/87).
- One focused change per PR and simpler shell checks: [PR #40](https://github.com/QubesOS/qvm-create-windows-qube/pull/40), [PR #48](https://github.com/QubesOS/qvm-create-windows-qube/pull/48) (`"a check works better here"`), [PR #43](https://github.com/QubesOS/qvm-create-windows-qube/pull/43).
- Real live testing on Qubes/Windows: [PR #101](https://github.com/QubesOS/qvm-create-windows-qube/pull/101) (marmarek tested `win11x64` download and caught NUL-byte grep failure), [PR #86](https://github.com/QubesOS/qvm-create-windows-qube/pull/86).
- No temporary workarounds in `README.md`: [PR #51](https://github.com/QubesOS/qvm-create-windows-qube/pull/51) (`"rather not have to maintain temporary workarounds in the README"`).
- Accurate titles matching the diff: [PR #12](https://github.com/QubesOS/qvm-create-windows-qube/pull/12).

## 8. Avoid

- Parsing stdout from `windows-mgmt` or Windows in dom0 `qvm-create-windows-qube`, or removing `--filter-escape-chars` on dom0 copies.
- Pushing unsigned commits, leaving revert-of-broken-commit pairs in PR history (PR #101), or bundling unrelated changes in one PR (PR #40).
- Using bashisms in `windows/isos/mido.sh` (it runs under `dash`/`/bin/sh`).
- Deleting the last `qvm-firewall` rule before adding its replacement (`ce2aa58`), or adding temporary workarounds to `README.md` (PR #51).

## 9. Sources

- Repository: https://github.com/QubesOS/qvm-create-windows-qube (read `master` at `3da35c5dba`, 2026-12-14).
- PR dataset:  (25 PRs, collected 2026-12-14); computed stats in `data/code_style.json`, `data/git_commits.json`, .
- Referenced PRs: #5, #12, #22, #40, #41, #42, #43, #48, #51, #58, #62, #77, #86, #87, #88, #98, #101.
