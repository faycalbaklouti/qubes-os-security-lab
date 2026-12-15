# qubes-fwupd

| | |
|---|---|
| Family | `agent-dom0` ([family guide](../families/agent-dom0.md)) |
| Languages | Python, packaging (spec, Debian, Makefile) |
| Test | `cd contrib/qubes && python3 -m unittest -v test.test_qubes_fwupdmgr` (not run in CI) |
| Lint | none in CI |
| Reuse | the checks in the patch queue for what the UpdateVM sends (PKCS#7 metadata check with `openssl`); code changes go through the patches, applied by `%autosetup` |
| Fixtures | upstream `contrib/qubes/test`, changed through the same patch as the code |

## 1. What it is

Packaging for the Qubes integration of fwupd: `qubes-fwupdmgr` and `fwupd_receive_updates.py` in dom0 (package `fwupd-qubes-dom0`) and the download helper that runs in the UpdateVM (`fwupd-qubes-vm`, RPM and Debian). The Qubes code itself lives upstream in fwupd's `contrib/qubes/`; this repository builds it from the signed upstream release tarball plus a series of `NNNN-qubes-*.patch` files. Firmware metadata and archives arrive from an UpdateVM, so the dom0 side treats them as untrusted.

## 2. Code style

Read at `6029cc3` (main, 10 Dec 2026).

- **All code changes are patches.** The repository holds no Python of its own: a fix is a `git format-patch` file made from a commit on top of the upstream release tag, for example `0011-qubes-replace-PGP-with-PKCS-7-verification.patch` (header `From <sha> Mon Sep 17 00:00:00 2001`, `Subject: [PATCH] qubes: replace PGP with PKCS#7 verification`). Keep the format-patch file name, which is derived from the subject.
- **Patch subjects** use upstream's `qubes:` prefix with a lowercase summary (`qubes: don't fail on duplicate filenames in jcat file`); the patch body explains the cause in 2-3 lines and points at the issue (`See https://github.com/QubesOS/qubes-issues/issues/10869 for discussion.`, patch 0011).
- **Python inside the patches** follows the upstream file it changes (`contrib/qubes/src/*.py`: double quotes, 4-space indent). Prefer the plainest expression: marmarek picked `if not remote.get("Enabled"):` over a string comparison ([#8](https://github.com/QubesOS/qubes-fwupd/pull/8)), and DemiMarie flagged repeated byte-string concatenation as "potentially O(N²)" ([#1](https://github.com/QubesOS/qubes-fwupd/pull/1)).
- **Untrusted downloads**: the dom0 script checks what the UpdateVM sent before using it; patch 0011 switched metadata checks from PGP to PKCS#7 with `openssl`. Any new file handling reuses those checks in `fwupd_receive_updates.py` instead of adding a second path. The build fetches the upstream tarball with its signature and verifies it against `hughsie.pub` (`.qubesbuilder` `source.files`; for the legacy builder `Makefile:29-33`, which downloads to a `.UNTRUSTED` name and renames only after `gpgv` succeeds).
- **Each patch carries its own tests** when it changes behaviour: 0003, 0009, 0010 and 0012 change `contrib/qubes/test/` in the same patch.

## 3. Tests and CI

CI (`.gitlab-ci.yml`) only builds: r4.3 host RPM (dom0), r4.3 VM RPMs for Fedora and the Debian package from `debian-pkg/debian`. No job runs the unit tests and the spec has no `%check`, so a patch that doesn't apply or breaks tests is only caught by a build or by hand.

Checked on `6029cc3`: the tarball verifies ("Good signature from Richard Hughes"), all 11 patches apply in spec order, and the Qubes tests run outside Qubes:

    gpgv --keyring ./k.gpg fwupd-2.0.16.tar.xz.asc fwupd-2.0.16.tar.xz
    tar xf fwupd-2.0.16.tar.xz && cd fwupd-2.0.16
    for p in $(sed -n 's/^Patch[0-9]*: *//p' ../fwupd.spec.in); do patch -p1 < ../$p; done
    cd contrib/qubes && python3 -m unittest -v test.test_qubes_fwupdmgr     # Ran 27 tests, OK (skipped=15)

On Qubes, after installing the built `fwupd-qubes-dom0`, the same tests run as `cd /usr/share/qubes-fwupd && python3 -m unittest -v test.test_qubes_fwupdmgr` (the command a contributor reported in [#8](https://github.com/QubesOS/qubes-fwupd/pull/8)); tests needing a device or sys-whonix are skipped. The real check is an actual update: marmarek asked whether a PR "actually allows you to install a firmware update, or also only claims to refresh metadata" ([#8](https://github.com/QubesOS/qubes-fwupd/pull/8)).

## 4. Packaging

- `version` is the upstream fwupd version (2.0.16) and `rel` the package release (4). Both, and `debian-pkg/debian/changelog`, are bumped only by marmarek (`version 2.0.16-4`, `6029cc3`; `Update to 2.0.16`, `9d03034`). The RPM `%changelog` is `@CHANGELOG@` (`fwupd.spec.in:103-104`).
- Adding a patch is one commit: the patch file plus its `PatchN:` line in `fwupd.spec.in` (`27cf007`). Numbers keep their gaps when a patch is dropped because upstream merged it (`369cffa` removed 0006).
- The Debian VM package (`debian-pkg/debian`) applies only its own `debian/patches/series`, which lists one patch (`0001-contrib-change-symlink-to-be-relative.patch`). The RPM patches are not applied there, including 0007, which changes the VM-side `contrib/qubes/src/vms/fwupd_download_updates.py`. A fix for VM-side code must say whether Debian templates need it too (observation from the files; not run on a Debian template).
- Rebasing onto a new upstream release is the maintainer's job (`9d03034` touched every patch). Backports to Qubes 4.2 go to `release4.2` as a separate PR saying so in the title ([#10](https://github.com/QubesOS/qubes-fwupd/pull/10)).

## 5. Commits

`git log --since=2024-12-14 --no-merges`: 11 commits; 10 after leaving out our own `ea046ed`. marmarek wrote 9, Matt McCutchen 1. The window is too small for firm numbers, so read these with the patch-subject rules above.

| Measure | Value |
|---|---|
| Subject length, median / p90 / max | 17 / 49 / 57 (version bumps pull the median down) |
| Prefix | 1 of 10 (`ci:`); repository commits are plain imperative sentences that mirror the patch subject without `qubes:` (`Replace PGP with PKCS#7 verification`) |
| Body | 4 of 10; 2 lines median |
| Issue reference | `Fixes https://github.com/QubesOS/qubes-issues/issues/10869` (`27cf007`) |
| Signed (OpenPGP) | 10 of 10 |

marmarek merged the contributor PR into his own update branch (`Merge remote-tracking branch 'origin/pr/8' into update-2.0.16`). Our `ea046ed` still carries a tool `Co-authored-by:` trailer, which the user has since dropped.

## 6. PR descriptions

Dataset: all 12 PRs (Jun 2023 to Dec 2026); 10 merged human PRs, 1 closed, 1 ours.

| Merged human PRs | n | Visible words median | p75 | p90 |
|---|---|---|---|---|
| All | 10 | 22 | 23 | 141 |
| marmarek | 7 | 21 | 22 | 22 |
| Other contributors | 3 | 123 | 212 | 265 |

No PR has a heading, code block or fold. Examples:
- [#11](https://github.com/QubesOS/qubes-fwupd/pull/11) (marmarek, 22 words): what changed upstream, what the patch does, then the `Fixes` URL.
- [#8](https://github.com/QubesOS/qubes-fwupd/pull/8) (contributor, 301 words): a list of the issues fixed with their issue numbers, how the packages were tested on Qubes 4.3, and "For easier review, here's a comparison link" to the commit series the patches came from.
- [#10](https://github.com/QubesOS/qubes-fwupd/pull/10) (contributor, 123 words): a backport that says plainly what was not tested and why.

The one closed PR ([#7](https://github.com/QubesOS/qubes-fwupd/pull/7)) was the maintainer's own backport, replaced by the update to 2.0.16.

## 7. What reviewers ask for

Reviewers: marmarek, with suggestions from deeplow, andrewdavidwong and DemiMarie.

- **Link the issue so GitHub closes it**: "you can put `Closes QubesOS/qubes-issues#XXXX` in the PR message" ([#8](https://github.com/QubesOS/qubes-fwupd/pull/8), [#10](https://github.com/QubesOS/qubes-fwupd/pull/10)).
- **Check upstream first**: a patch was found "already removed upstream" and was dropped at the next update ([#8](https://github.com/QubesOS/qubes-fwupd/pull/8), `369cffa`).
- **Simplest correct code**: the boolean check above, `b''.join` instead of repeated concatenation ([#8](https://github.com/QubesOS/qubes-fwupd/pull/8), [#1](https://github.com/QubesOS/qubes-fwupd/pull/1)).
- **A real update, not just a metadata refresh** (section 3; [#8](https://github.com/QubesOS/qubes-fwupd/pull/8)).
- **Reviewable series**: patches regenerated from one commit series with a comparison link ([#8](https://github.com/QubesOS/qubes-fwupd/pull/8)). Upstreaming the series to fwupd is welcome but low on the maintainer's list.

## 8. Avoid

- Hand-editing a `.patch` file; change the commit in an fwupd checkout and regenerate it.
- Forgetting the `PatchN:` line, or renumbering existing patches.
- Bumping `version`, `rel` or the Debian changelog.
- Claiming a fix works because `qubes-fwupdmgr refresh` succeeds.
- Long descriptions for small patches; marmarek's own PRs here are about 20 words.

## 9. Sources

- Code and history: https://github.com/QubesOS/qubes-fwupd at `6029cc32f93ce0031c886dd0c4478e65bf4a2e24`; upstream tarball `fwupd-2.0.16.tar.xz` from the fwupd GitHub release, signature checked with `hughsie.pub`.
