# qubes-core-agent-linux

| | |
|---|---|
| Family | `agent-dom0` ([family guide](../families/agent-dom0.md)) |
| Languages | Shell, Python, C |
| Test | `./run-tests` (builds `qubes-rpc`, then `python3 -m coverage run -m unittest discover -p 'test_*.py' -v`) |
| Lint | `shellcheck -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))` |
| Reuse | libqubes-pure `qubes_pure_*` validators and libqubes-rpc-filecopy (`qfile_pack_init`, `set_size_limit`, `do_unpack_ext`) in C; the bounded-read, strict-ASCII, full-match pattern of `qubes-sync-clock` for data from other qubes |
| Fixtures | `unittest.TestCase` classes in `qubesagent/test_*.py` with `unittest.mock.patch`; a new test file is also listed in `rpm_spec/core-agent.spec.in`; cross-qube behaviour goes in qubes-core-admin `qubes/tests/integ/` |

## 1. What it is

Everything Qubes installs inside Linux qubes (Fedora, Debian, Arch, Ubuntu and derived templates such as Whonix): qrexec services (`qubes-rpc/`, file copy, `qubes.StartApp`, `qubes.GetImageRGBA`, logging), the firewall and networking scripts of net qubes (`network/`, `qubesagent/firewall.py`), systemd units and drop-ins (`vm-systemd/`), package-manager hooks and the dom0-update download path that runs in the UpdateVM (`package-managers/`). Services here receive data from other qubes, and the firewall code enforces dom0's rules for downstream qubes, so both are security relevant. It never runs in dom0 ([#625](https://github.com/QubesOS/qubes-core-agent-linux/pull/625)).

## 2. Code style

Read at `573c5c0` (main, 29 Nov 2026). The tree mixes eras; copy the file you are in, not a global style.

- **Shell** is most of the code: 62 `#!/bin/sh` scripts and 39 `#!/bin/bash`. marmarek prefers `/bin/sh` "in scripts that don't absolutely need bash", so shellcheck catches bashisms ([#541](https://github.com/QubesOS/qubes-core-agent-linux/pull/541)); `[[` and `==` are bashisms that reviewers ask to replace with `[`/`test` and `=` ([#613](https://github.com/QubesOS/qubes-core-agent-linux/pull/613), [#636](https://github.com/QubesOS/qubes-core-agent-linux/pull/636)). `set -e` appears in 39 of 113 scripts: keep what the file does. Use `read -r` rather than `echo` for values that could start with `-` ([#646](https://github.com/QubesOS/qubes-core-agent-linux/pull/646)), send errors to stderr and keep stdout for data ([#647](https://github.com/QubesOS/qubes-core-agent-linux/pull/647)). Sourced files get a `# shellcheck source=` directive, not a disable ([#678](https://github.com/QubesOS/qubes-core-agent-linux/pull/678)).
- **Python** (`qubesagent/`, `package-managers/`, file-manager extensions) predates black and no formatter runs in CI: single quotes dominate (`qubesagent/firewall.py`: 524 single, 104 double), `str.format`, few type hints, `logging.getLogger('qubes.firewall')` (`firewall.py:50`), module exceptions `RuleParseError`/`RuleApplyError` (`firewall.py:38-43`). Don't reformat or re-quote untouched lines. Imports go at the top of the file ([#690](https://github.com/QubesOS/qubes-core-agent-linux/pull/690)).
- **C** (`qubes-rpc/*.c`): 4-space indent (`tar2qfile.c` is imported tar code with tabs), function braces follow the file, built with `-Wall -Wextra -Werror` while keeping the distribution's `CFLAGS` (`qubes-rpc/Makefile:14`; [#613](https://github.com/QubesOS/qubes-core-agent-linux/pull/613)). Fatal errors go through `gui_fatal()` (`gui-fatal.c:54`) or `errx()`; file transfer uses libqubes-rpc-filecopy (`qfile_pack_init()`, `qfile-agent.c:79`); string checks use libqubes-pure, for example `qubes_pure_sanitize_string_safe_for_display()` (`vm-log.c:237`), and QubesDB access uses the qubesdb library ([#634](https://github.com/QubesOS/qubes-core-agent-linux/pull/634)).
- **Input from other qubes** keeps an `untrusted_` name until checked: `untrusted_namebuf` (`tar2qfile.c:171`), `simple_strvis(const char *untrusted_str)` (`qubes-fs-tree-check.c:22-25`), `untrusted_paths` printed only through `tr -c '[:print:]' '_'` (`qubes-rpc/qubes.RestoreById:39-41`). `qubes-rpc/qubes-sync-clock:28-55` is the pattern for Python: read a bounded number of bytes, decode as strict ASCII, match a full `\A...\Z` regex, then copy into a trusted name. Keep size limits next to the parser ("missing the max size enforcement", [#646](https://github.com/QubesOS/qubes-core-agent-linux/pull/646)) and reject NUL bytes in strings from the other side ([#613](https://github.com/QubesOS/qubes-core-agent-linux/pull/613)).
- **Check runtime state the Qubes way**: `/run/qubes/persistent-full` (covers standalone qubes too) instead of guessing from the qube type ([#619](https://github.com/QubesOS/qubes-core-agent-linux/pull/619)), `qubesdb-read`, and Admin API tools such as `qvm-prefs` only where that qube is allowed to call them, as a GUI domain is ([#625](https://github.com/QubesOS/qubes-core-agent-linux/pull/625)).
- **Words**: `dispvm`, not `dvm` ([#665](https://github.com/QubesOS/qubes-core-agent-linux/pull/665)); service names say what they are about, for example "network" ([#603](https://github.com/QubesOS/qubes-core-agent-linux/pull/603)).

## 3. Tests and CI

CI uses the `devel/` templates (`.gitlab-ci.yml`), so it builds packages for Fedora, Debian, Arch and Ubuntu VMs; `devel:repro:vm-bookworm` may fail. The test job:

    sudo dnf install -y python3-pip python3-gobject-base ShellCheck 'pkgconfig(icu-uc)' sequoia-sqv GraphicsMagick librsvg2-tools
    pip3 install --quiet -r ci/requirements.txt
    git clone https://github.com/QubesOS/qubes-linux-utils ~/qubes-linux-utils
    make -C ~/qubes-linux-utils/qrexec-lib all
    sudo make -C ~/qubes-linux-utils/qrexec-lib install LIBDIR=/usr/lib64 INCLUDEDIR=/usr/include
    ./run-tests        # make -C qubes-rpc all; python3 -m coverage run -m unittest discover -p 'test_*.py' -v
    shellcheck -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))

There is no black, pylint or mypy job. Checked on `573c5c0`: shellcheck 0.11.0 is clean; the unit tests run 34 tests with 2 skipped, and `test_xdg` fails to import only when PyGObject is missing (CI installs `python3-gobject-base`). A red shellcheck line in a file you touched is yours.

Unit tests are `unittest.TestCase` classes in `qubesagent/test_*.py` with numbered methods (`test_10_main_exec`) and `unittest.mock.patch`. They are installed with the package, so a new test file is also listed in the RPM spec ([#680](https://github.com/QubesOS/qubes-core-agent-linux/pull/680); `rpm_spec/core-agent.spec.in:1103-1109`). Self-contained scripts get a unit test here ([#646](https://github.com/QubesOS/qubes-core-agent-linux/pull/646)); behaviour across qubes gets an integration test in qubes-core-admin (`qubes/tests/integ/vm_update.py`, `network.py`, `network_ipv6.py`), which marmarek asks for and runs in openQA ([#659](https://github.com/QubesOS/qubes-core-agent-linux/pull/659), [#462](https://github.com/QubesOS/qubes-core-agent-linux/pull/462)). Distribution-specific breakage is common (Fedora SELinux denials [#675](https://github.com/QubesOS/qubes-core-agent-linux/pull/675), Debian 13 [#603](https://github.com/QubesOS/qubes-core-agent-linux/pull/603), Whonix [#671](https://github.com/QubesOS/qubes-core-agent-linux/pull/671)), so test at least one Fedora and one Debian template.

## 4. Packaging

- Three packagings: `rpm_spec/core-agent.spec.in`, `debian/` (control, `*.install`, quilt patches listed in `series-debian-vm.conf`) and `archlinux/PKGBUILD.in`, which calls the Makefile's `install-*` targets (`PKGBUILD.in:106-112`).
- A new installed file changes the `Makefile` (or `qubes-rpc/Makefile`), the RPM spec and the matching `debian/*.install` in the same commit, as the human commits adding files since Dec 2024 did (`99988c1`, `29b650e`, `cfc25a6`; `75964b0` also split a package across RPM, Debian and Arch). Files matched by an existing wildcard need nothing more: the renamed RPM key in `606baad` is covered by `RPM-GPG-KEY-qubes*` (`package-managers/Makefile:123`, `spec.in:918`). Otherwise the RPM build fails with "Installed (but unpackaged) file(s) found" ([#540](https://github.com/QubesOS/qubes-core-agent-linux/pull/540), [#627](https://github.com/QubesOS/qubes-core-agent-linux/pull/627)).
- Package relations: no file conflicts between packages ([#608](https://github.com/QubesOS/qubes-core-agent-linux/pull/608)); optional software belongs in `Recommends` of qubes-meta-packages, not here ([#648](https://github.com/QubesOS/qubes-core-agent-linux/pull/648)); drop-in names must not collide with other Qubes packages ([#540](https://github.com/QubesOS/qubes-core-agent-linux/pull/540)); maintainer scripts use `systemctl --global`, not `--user` ([#665](https://github.com/QubesOS/qubes-core-agent-linux/pull/665)); presets meant to apply on upgrade go below the magic comment `# Units below this line will be re-preset on package upgrade` (`vm-systemd/75-qubes-vm.preset:46`); new qube features are announced in `qubes-rpc/post-install.d/10-qubes-core-agent-features.sh` ([#540](https://github.com/QubesOS/qubes-core-agent-linux/pull/540)).
- Versions belong to marmarek: all 30 `version` commits since Dec 2024 are his `version X.Y.Z`, touching `version` and `debian/changelog` (`d8c24ad`). `debian/changelog` lists that release's commit subjects grouped by author, and the RPM changelog is generated (`%changelog`/`@CHANGELOG@`, `spec.in:1392-1393`). A PR never bumps versions, and its subjects become changelog lines.

## 5. Commits

`git log --since=2024-12-14 --no-merges`: 246 commits, 232 after leaving out 5 AI-generated ones (hippalectryon) and 9 that came from AI-disclosed PRs. Authors: marmarek 96, Guillaume Chinal 27, 3np 21, notmuchtohide 11, Piotr Bartman-Szwarc 10, Ali Mirjamali 10, then 23 others with 1-8 each.

| Measure | Value |
|---|---|
| Subject length, median / p90 | 44 / 73; 43 / 67 without 8 commits that lack the blank line after the subject (whole message became the subject, up to 599 characters) |
| `component: summary` prefix | 44 %: `custom-persist:` 13, `archlinux:`/`arch:` 18, `rpm:` 9, `sys-log:` 8, `network:` 5, `qopen-in-vm:`, `bind-dirs:`, `tinyproxy:`, `dom0-updates:` |
| After the prefix | lowercase 95, capitalised 7 (`dnf: avoid deadlock on repository lock after successful update`) |
| Unprefixed | 80 capitalised imperative (`Restart qubes-firewall on failure`), 50 lowercase |
| `type(scope):` style (`fix(network):`, `chore:`) | 10, 8 of them from one contributor; accepted, not the house style |
| Final period | 9 of 232 |
| Body | 51 %; 3 prose lines median, 7 at p90; wrapped near 72 (median longest line 70) |
| Issue reference | 27 %: bare `QubesOS/qubes-issues#N` 19, `Fixes QubesOS/qubes-issues#N` 18, `For: <issue URL>` 6 |
| Size | 1 file, 9 changed lines median; p90 4 files, 35 lines |
| Signed (OpenPGP) | 228 of 232; `Signed-off-by:` 2 |

All 85 merges are marmarek's (78 `Merge remote-tracking branch 'origin/pr/N'`), all signed. Review asks: squash fixes into the original commit ([#538](https://github.com/QubesOS/qubes-core-agent-linux/pull/538), [#671](https://github.com/QubesOS/qubes-core-agent-linux/pull/671)), no functional change inside a reformatting commit ([#634](https://github.com/QubesOS/qubes-core-agent-linux/pull/634)), no merge commits and no outdated commit messages ([#677](https://github.com/QubesOS/qubes-core-agent-linux/pull/677)). A good body says why, as in `Restart qubes-firewall on failure`: the OOM kill, the effect on downstream qubes, then the issue line.

## 6. PR descriptions

Dataset: 200 most recently updated PRs (Jul 2019 to Dec 2026), 133 merged ones by humans after leaving out bots, our 12 PRs and 19 AI-generated or AI-disclosed PRs.

| Merged human PRs | n | Visible words median | p75 | p90 |
|---|---|---|---|---|
| All | 133 | 30 | 59 | 82 |
| Created since 14 Dec 2024 | 114 | 34 | 60 | 80 |
| By the core team | 74 | 26 | 51 | 79 |
| By other contributors | 59 | 34 | 62 | 91 |

No merged human PR has a fold or an image, 2 have a code block, 7 have headings (all from contributors), 19 have lists, 89 reference an issue (42 with a closing keyword) and 5 mention testing. Our 12 PRs have a median of 488 visible words; 11 have headings, folds and code blocks. ben-grande on an AI-assisted PR: "PR description is too verbose"; for a one-commit PR "it is fine to use the single commit message as the PR description" ([#679](https://github.com/QubesOS/qubes-core-agent-linux/pull/679)).

Examples:
- [#651](https://github.com/QubesOS/qubes-core-agent-linux/pull/651) (contributor, 45 words): the old behaviour, "Previously, a mix of global and non-global DNS servers were used.", then the concrete failure it caused.
- [#642](https://github.com/QubesOS/qubes-core-agent-linux/pull/642) (contributor, 34 words): cause, fix, and a one-line test note, "Tested on GNOME-, Xfce-, and KDE-based templates."
- [#657](https://github.com/QubesOS/qubes-core-agent-linux/pull/657) (marmarek, 49 words): symptom, cause, fix, "Restart it on failure automatically, but with 5s delay.", issue line.

Closed without merge (20 human PRs, median 21 words): the wrong layer or repository ([#550](https://github.com/QubesOS/qubes-core-agent-linux/pull/550), [#617](https://github.com/QubesOS/qubes-core-agent-linux/pull/617)), guessing at a cause instead of surfacing the real error ([#225](https://github.com/QubesOS/qubes-core-agent-linux/pull/225)), a change that conflicts with how Qubes firewalling works ([#580](https://github.com/QubesOS/qubes-core-agent-linux/pull/580)), no answer to review for months ([#555](https://github.com/QubesOS/qubes-core-agent-linux/pull/555)), duplicates ([#635](https://github.com/QubesOS/qubes-core-agent-linux/pull/635)); the rest were maintainer housekeeping, superseded by a maintainer's own PR, or withdrawn by their authors.

## 7. What reviewers ask for

Reviewers, by reviews and comments in the dataset: marmarek (267), ben-grande (44), Guiiix (24), HW42 (22), alimirjamali (22), DemiMarie (19), valpackett (12), marmarta (11), adrelanos (10, for Whonix).

- **Complete packaging**: "This needs to be added to the makefile, and also to relevant packaging files (rpm_spec, debian)" ([#627](https://github.com/QubesOS/qubes-core-agent-linux/pull/627), [#540](https://github.com/QubesOS/qubes-core-agent-linux/pull/540), [#680](https://github.com/QubesOS/qubes-core-agent-linux/pull/680)).
- **Every setup keeps working**: headless qubes without a GUI agent, Whonix's update-proxy check, every dnf action, standalone qubes, NixOS paths. "This PR breaks Whonix updates." ([#671](https://github.com/QubesOS/qubes-core-agent-linux/pull/671), [#690](https://github.com/QubesOS/qubes-core-agent-linux/pull/690), [#638](https://github.com/QubesOS/qubes-core-agent-linux/pull/638))
- **POSIX shell, shellcheck-clean** ([#541](https://github.com/QubesOS/qubes-core-agent-linux/pull/541), [#678](https://github.com/QubesOS/qubes-core-agent-linux/pull/678), [#636](https://github.com/QubesOS/qubes-core-agent-linux/pull/636)).
- **Errors visible, not hidden**: "better get an exception that is easy to find, than _silently_ break DNS" ([#593](https://github.com/QubesOS/qubes-core-agent-linux/pull/593)); a pipe into `tee` hides dnf's exit code ([#638](https://github.com/QubesOS/qubes-core-agent-linux/pull/638)); errors to stderr ([#647](https://github.com/QubesOS/qubes-core-agent-linux/pull/647)).
- **Limits on untrusted data**: size caps, NUL bytes, option injection. "This is missing the max size enforcement just below the `rsvg-convert` call." ([#646](https://github.com/QubesOS/qubes-core-agent-linux/pull/646), [#613](https://github.com/QubesOS/qubes-core-agent-linux/pull/613))
- **Reuse what exists**: libqubes-pure, the qubesdb library, `update-proxy-configs`, a symlink instead of a wrapper script. "See libqubes-pure" ([#634](https://github.com/QubesOS/qubes-core-agent-linux/pull/634), [#577](https://github.com/QubesOS/qubes-core-agent-linux/pull/577))
- **The right repository**: VM parts only, no dead code; Admin API changes go to qubes-core-admin; distribution or Whonix specifics go to their own packages. "core-agent-linux is never running in dom0" ([#625](https://github.com/QubesOS/qubes-core-agent-linux/pull/625), [#550](https://github.com/QubesOS/qubes-core-agent-linux/pull/550), [#614](https://github.com/QubesOS/qubes-core-agent-linux/pull/614))
- **Tests where they belong**: "Can you try to add a test for this?" ([#659](https://github.com/QubesOS/qubes-core-agent-linux/pull/659), [#646](https://github.com/QubesOS/qubes-core-agent-linux/pull/646))
- **Clean history** ([#634](https://github.com/QubesOS/qubes-core-agent-linux/pull/634), [#538](https://github.com/QubesOS/qubes-core-agent-linux/pull/538), [#677](https://github.com/QubesOS/qubes-core-agent-linux/pull/677)).
- **AI disclosure, short descriptions**: "we require AI usage disclosure if it was used" ([#679](https://github.com/QubesOS/qubes-core-agent-linux/pull/679)).

Rejection signals: a maintainer naming another repository or layer, openQA failures that the PR causes (marmarek posts them), a design question left unanswered, conflicts after a refactor. On our own [#703](https://github.com/QubesOS/qubes-core-agent-linux/pull/703), valpackett questioned "a >2k line custom program" for a generic job.

## 8. Avoid

- Reformatting Python with black, converting quotes or adding type hints to untouched code.
- Bash-only syntax under `#!/bin/sh`; disabling shellcheck checks instead of fixing or pointing `source=`.
- New files without the Makefile, RPM and Debian entries; new test files missing from the spec.
- dom0-side code, Whonix-specific logic or distribution workarounds that belong in another package.
- Changing proxy, firewall or DNS behaviour beyond the issue; Whonix and other derivatives depend on details such as tinyproxy's error page ([#671](https://github.com/QubesOS/qubes-core-agent-linux/pull/671)).
- Bumping `version`, editing `debian/changelog`, merge commits from `main`.
- Section headings and code-block-heavy visible descriptions (no merged human PR has a fold; the user keeps our full traces folded, so keep the visible prose at the repo's 30-80 word norm).

## 9. Sources

- Code and history: https://github.com/QubesOS/qubes-core-agent-linux at `573c5c057134b6966c2d507e671d7f55dfbd5e1b`; shared CI at QubesOS/qubes-continuous-integration `47b178b` (`devel/gitlab-*.yml`).
- Checks on `573c5c0`: shellcheck 0.11.0 with CI's file list; `python3 -m coverage run -m unittest discover -p 'test_*.py'` with `PYTHONPATH=test-packages`.
