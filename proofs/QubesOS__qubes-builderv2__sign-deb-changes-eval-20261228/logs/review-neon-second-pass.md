# Independent Cross-Family Code & Removal-Only Shape Review: the sign_deb fix (`QubesOS/qubes-builderv2` `[sec:mid]`)

Reviewer: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family from writer Claude Sonnet 5.6/5.5)
Date: 2026-12-28
Target repository: `/work/repo` (untouched; `git status --porcelain` empty)
Branch: `fix/sign-deb-validate-changes`
Base (`origin/main`): `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03`
Reviewed `HEAD`: `c3f96ef01a6ede5a9d72ba5ccfcd622e0e583a9c`
Reviewed `HEAD^{tree}`: `783fea539031021bb0afdf6fdcf325c13a13f9df`
Verdict: `SHIP`

## 1. Commit Split, Metadata, Trailers, and Exported Patch Parity

| Check | Result | Evidence |
|---|---|---|
| Commit 1 (production only) | PASS | `896be19280e95e483f76d2287fa9383bcfc23eef` (tree `b1c564dd5ae6974e76cfa3bee1e186494e66b802`): `qubesbuilder/plugins/sign_deb/__init__.py` (+32/-0) |
| Commit 2 (tests only) | PASS | `c3f96ef01a6ede5a9d72ba5ccfcd622e0e583a9c` (tree `783fea539031021bb0afdf6fdcf325c13a13f9df`): `tests/test_plugins.py` (+99/-0) |
| Author & committer | PASS | Both commits: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` |
| Trailers | PASS | Zero `Co-authored-by` and zero `Signed-off-by` lines in both commits and both exported `.patch` files |
| Exported patch parity (`git am`) | PASS | Applied `patches/0001-sign_deb-refuse-unexpected-names-in-the-.changes-fil.patch` and `patches/0002-tests-sign_deb-refuses-unexpected-names-in-.changes.patch` onto an isolated clone checked out at `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03`; reproduced exact Commit 1 tree `b1c564dd5ae6974e76cfa3bee1e186494e66b802` and exact `HEAD^{tree}` `783fea539031021bb0afdf6fdcf325c13a13f9df` |

## 2. Independent Verification Against Real `debsign` and Test/Lint Suite

All tests ran on isolated clones outside the target checkout. The extracted `tools/extract/usr/bin/debsign` was verified byte-identical (24,041 bytes) to `tools/devscripts_2.23.7ubuntu0.2_all.deb` via fresh `dpkg-deb -x` and diffed against `tools/debsign-upstream-master.sh` (`derive_childfile`, `dosigning`, `fixup_control`, and `check_already_signed` are functionally identical). GNU `sed` 4.9 was used, and the entire adversarial and legitimate test matrix was executed under both `/bin/sh` (`/usr/bin/dash`, Debian/Ubuntu) and `#!/bin/bash` (Fedora `/bin/sh`).

### 2.1 Bypass Vector Matrix

Unmodified base (`2dfa6e104f91eceb8e46bd37ed4d2a80be593f03`) was confirmed live-exploitable (`marker_created=True`) on command substitution, PGP-header + `Files:` eval smuggling, multi-stanza extra `Files:` eval smuggling, and invalid UTF-8 (`0xff`) before a space. On `HEAD` (`783fea539031021bb0afdf6fdcf325c13a13f9df`), every bypass vector failed closed before `debsign` executed (`SignError`, `marker=False`, outside files untouched, zero signatures produced) or was empirically proven inert on real `debsign`:

| Vector class | Cases tested (`dash` + `bash`) | Result on `HEAD` |
|---|---|---|
| Shell metacharacters in `.changes` | `$(...)` (`.dsc` and `.buildinfo`), `` `...` `` (`.dsc` and `.buildinfo`), `x";touch...;a=".dsc`, space inside `$(...)`, tab prefix, `\r`/`\v`/`\f`/`\x00` inside name, payload on `Files:` and `Checksums-Sha256:` header lines, EOF without trailing newline | All blocked (`SignError: Unexpected line ...`), `marker=False`, nothing signed |
| UTF-8 / non-ASCII `sed` bypass | Invalid UTF-8 `0xff` before space (`$(...)` + `\xff comp_1.0-1.dsc`), valid non-ASCII after `Files:`, invalid UTF-8 on a line preceding `Files:` | All blocked (`SignError`), `marker=False`, nothing signed |
| Multi-stanza & PGP clearsigned eval smuggling | Extra `Files:` section after blank line / reopened `sed` range; `-----BEGIN PGP SIGNED MESSAGE-----` + `Files:` eval; `-----BEGIN PGP SIGNATURE-----` + trailing `Files:` eval | All blocked (`SignError`), `marker=False`, nothing signed (confirmed `marker=True` on base) |
| Path traversal & unrecorded names | `../outside.dsc`, `../outside.buildinfo`, absolute path `/.../outside.dsc`, `./comp_1.0-1.dsc`, unrecorded sibling `other_1.0-1.dsc` | All blocked (`SignError`), outside files unmodified, nothing signed |
| Symlinks, missing, and non-regular files | Outside-pointing symlink, broken symlink, missing file, directory, and FIFO for each of `changes`, `dsc`, `buildinfo` (15 cases) | All blocked (`SignError: ... is not a file`), outside files unmodified, nothing signed. Note: `QubesExecutor.copy_out` (`qubesbuilder/executors/qubes.py:139-165`) does not call `get_invalid_symlink()`, so this check closes a live symlink copy-out vector on Qubes executors as well. |
| Accepted tricky lines vs GNU `sed` 4.9 | `$(...) comp_1.0-1.dsc`, `$(...)\tcomp_1.0-1.dsc`, trailing space/tab/CR/NUL after evil `.dsc`, NUL before space + real `.dsc`, `POSIXLY_CORRECT=1` with literal tab | Zero shell execution (`marker=False`), zero outside clearsigning (`out_dsc=False`, `out_bi=False`) under both `dash` and `bash`; greedy `.*[ \t]` stops at the rightmost space/tab on ASCII lines and `$` does not strip CR or NUL |
| Recursive `.buildinfo` / `.dsc` bodies | Injected `$(...)` in `.buildinfo` `Checksums-Sha1:` and `.dsc` `Files:`, `../outside.dsc` in `.buildinfo` | Verified inert on real `debsign`: when invoked on `*.changes`, `dosigning()` takes `elif [ -n "$changes" ]` only and never calls `derive_childfile()` on `.buildinfo` or `.dsc` (`marker=False`, `out_dsc=False`) |

### 2.2 Legitimate Debian Filenames and Real Build Artifacts

| Case | Result |
|---|---|
| Basic native (`comp_1.0-1`) + non-ASCII `Changed-By: Frédéric` + 2nd run (`--no-re-sign`) | PASS; `dsc`, `buildinfo`, `changes` all pass `gpg --verify` |
| Real `proof/sample-legit-build/` (`qubes-example-advanced_1.0.4-1+deb12u1`, `3.0 (quilt)` + `-dbgsym`) + 2nd run | PASS; all 3 files pass `gpg --verify` |
| Special Debian version chars (`+`, `~`, `.`, `_`, `-`): `foo-bar_1.0~rc1+dfsg.2-3+deb12u1~bpo12+1` (`3.0 (quilt)`) + 2nd run | PASS; all 3 files pass `gpg --verify` |
| Debian epoch `:` handling | Verified two ways: (1) real `dpkg-source -b` on `foo (2:1.0~rc1+dfsg-1)` and `source_deb/scripts/debian-parser` strip the epoch `2:` from filenames (`foo_1.0~rc1+dfsg-1.dsc`); (2) even if a literal `:` appears in `build_info` filenames (`foo-bar_2:1.0~rc1+dfsg.2-3`), `sign_deb` accepts it and real `debsign` signs and verifies all 3 files safely (`debsign` only splits on `:` for `-r`, not positional args). |

### 2.3 Unit Tests and Linters

| Check | Result |
|---|---|
| `pytest tests/test_plugins.py -k sign_deb` on `HEAD` | 12 passed (1.47s); full `tests/test_plugins.py`: 24 passed |
| Three-arm check (`sign_deb/__init__.py` reverted to `origin/main`) | 1 passed, 11 failed (all 11 new refusal tests fail without the fix) |
| Full CI `pytest` suite (7 modules from `.gitlab-ci.yml:357`) | 212 passed, 18 skipped, 3 failed (all 3 are pre-existing Qubes-host-only tests in `test_executors.py` requiring `/usr/lib/qubes/qrexec-client-vm`) |
| `black -l80 --check --diff qubesbuilder` | PASS (`rc=0`, 63 files unchanged). `tests/test_plugins.py` has 1 pre-existing blank-line diff at line 34 on `origin/main`; CI runs `black` only on `qubesbuilder`. |
| `mypy qubesbuilder` | Identical to `origin/main`: 1 pre-existing error in `qubesbuilder/component.py:64`; 0 errors in `qubesbuilder/plugins/sign_deb/__init__.py`. |
| `pylint qubesbuilder/plugins/sign_deb/__init__.py` | Not run by repo CI (no `.pylintrc`). Adds `R0912` (`too-many-branches` 14/12), `R0915` (`too-many-statements` 57/50), and raises pre-existing `R0914` (`too-many-locals` 16 -> 25/15) due to inlining per C3.2. Zero error/warning/import regressions. |

## 3. Removal-Only Shape Review (C5.5)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   `qubesbuilder/plugins/sign_deb/__init__.py` adds 32 lines (2 imports, 2 blank lines, 7 comment lines, 21 code lines / 16 statements counted by `style-check`) and `tests/test_plugins.py` adds 99 lines. No 1-5 line fix closes all three required parts cleanly: regular-file/non-symlink checks on `changes`/`dsc`/`buildinfo`, scanning every line from the first `^(Files|Checksum)` header to EOF against the exact `build_info` names on the last `[ \t]`-separated token, and rejecting non-ASCII lines after the first header to block the UTF-8 GNU `sed` bypass while sanitizing untrusted bytes in the error message. The diff addresses only this vulnerability.

2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing (with file and line):**
   `DEBSignPlugin.run()` (`qubesbuilder/plugins/sign_deb/__init__.py:71-202`) owns the trust boundary directly before invoking `debsign` (`:178`). Validation occurs in one place (`:151-171`). No sibling plugin (`sign`, `sign_rpm`, `sign_archlinux`, `sign_windows`) calls `debsign`. One minor local expression repetition exists: `build_artifacts_dir / build_info["changes"]` appears at `:152` (via loop), `:156` (`changes = ...`), and pre-existing `:178`. In `tests/test_plugins.py`, setup is factored into one `deb_signer` fixture (`:225-259`) with parametrized test functions (`:272-310`).

3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   Searched `qubesbuilder/common.py`, `qubesbuilder/plugins/{sign,sign_deb,sign_rpm,sign_archlinux,build_deb,source_deb,publish_deb}/__init__.py`, `qubesbuilder/executors/{__init__,container,qubes}.py`, `tests/conftest.py`, and `tests/test_plugins.py`. The patch reuses `sanitize_line` (`common.py:111`), `SignError` (`plugins/sign/__init__.py:33`), `config` (`tests/test_plugins.py:64`), and `home_directory` (`tests/conftest.py:132`). `is_filename_valid` (`common.py:72`) checks character allow-lists rather than exact equality with `build_info` (and does not accept `~`), `deep_check` (`common.py:132`) validates `.qubesbuilder` YAML structures for `..`, and `get_invalid_symlink` (`executors/container.py:46`) checks recursive container copy-out trees rather than rejecting top-level symlinks.

4. **Hunks, branches, and tests to delete:**
   None in production code; every branch closes a demonstrated attack vector. In `tests/test_plugins.py`, `quote-break` (`:277`) and `other-dsc` (`:284`) hit the same `.dsc` mismatch path as `substitution` and `parent-directory` (optional 2-line trim, not required since both are named in Commit 2's message and total test code is 64 lines, well below the 120-line cap).

5. **Changes beyond the bug:**
   None.

## 4. `style-check` Results

- `style-check --kind commit-msg --repo QubesOS/qubes-builderv2` on Commit 1 (`896be19`): `rc=0`, `0 failures, 1 warnings` (`WARN prefix: 'sign_deb:'` is not in the checker's short prefix list, but plugin-name prefixes such as `build_windows:` and `sign_rpm:` match repository conventions; subject 54 chars).
- `style-check --kind commit-msg --repo QubesOS/qubes-builderv2` on Commit 2 (`c3f96ef`): `rc=0`, `0 failures, 0 warnings` (subject 52 chars).
- `style-check --kind shape --repo QubesOS/qubes-builderv2 --git <clone> --base origin/main`: `rc=0`, `0 failures, 2 warnings`:
  - `INFO tree: 783fea539031021bb0afdf6fdcf325c13a13f9df`
  - `WARN size: 32 changed non-test code lines` (justified: 2 imports, 2 blank lines, 7 comment lines, regular-file check, ASCII + last-token scan, and sanitized error message; no smaller form preserves the UTF-8 bypass guard).
  - `WARN test-ratio: 64 test code lines for 16 non-test lines (4.0)` (justified: real `debsign` + GnuPG fixture takes ~30 lines and 11 refusal cases cover distinct bypass classes; well below the 120-line FAIL threshold).

## 5. Non-Blocking Observations (NITs, Not Blockers)

1. **`tests/test_plugins.py:300` locale-dependent `read_text`:** Line 291 writes `text` with `encoding="utf-8", errors="surrogateescape"`, while line 300 reads it back with `read_text(errors="surrogateescape")` without `encoding="utf-8"`. Standard `LC_ALL=C`, `LC_ALL=C.UTF-8`, and `LANG=en_US.UTF-8` all pass (Python 3.12 PEP 538 coerces `C` to `C.UTF-8`), and it only fails if `PYTHONCOERCECLOCALE=0 PYTHONUTF8=0 LC_ALL=C` is explicitly forced. Not a CI blocker.
2. **Lingering `gpg-agent` per test (`sign/keyring`):** Each `DEBSignPlugin.run()` invocation runs `gpg2 --homedir <keyring_dir> --import`, leaving a `gpg-agent` daemon bound to `tmp_path/.../sign/keyring` (consistent with pre-existing `home_directory` tests in `tests/test_scripts.py` and `tests/test_self_upgrade.py`, and outside `temp_directory`'s `shutil.rmtree` path).
3. **Pre-existing `debsign --no-re-sign` header trust:** Verified empirically that prepending `-----BEGIN PGP SIGNED MESSAGE-----` to `.changes` skips signing all three files while exiting `0`, and prepending it to `.buildinfo` skips signing `.buildinfo` and `.dsc` while signing `.changes` and exiting `0` (note `publish_deb` subsequently verifies all three signatures via `gpg2 --verify` before `reprepro include`). Because `--no-re-sign` is used for idempotent re-signing and this behavior is pre-existing on `origin/main` with no RCE or arbitrary-file clearsign, leaving it out of this PR and tracking it separately follows C1.6 and C3.8(c).

## Verdict

`SHIP` (tree `783fea539031021bb0afdf6fdcf325c13a13f9df`).
