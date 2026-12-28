# Review of QubesOS/qubes-builderv2 fix/sign-deb-validate-changes

Reviewed tree `783fea539031021bb0afdf6fdcf325c13a13f9df` (`896be19` + `c3f96ef` on `origin/main` `2dfa6e10`). Real-`debsign` pytest passed (12/12).

## Part A - Shape Review (removal-only)

1. Smallest fix and scope: `qubesbuilder/plugins/sign_deb/__init__.py:20,25,144-171` adds 32 lines (21 code, 2 imports, 7 comment, 2 blank). Before calling `debsign` (`:178`), it rejects symlinked or non-regular `changes`, `dsc`, and `buildinfo` paths (`:151-155`), then scans `.changes` from the first `^(Files|Checksum)` line to EOF, rejecting non-ASCII lines and any last space/tab token ending in `.dsc` or `.buildinfo` outside `build_info` (`:156-171`). No 1-5 line fix closes both shell injection and the UTF-8 `sed` bypass while sanitizing errors.
2. Owner and duplication: `DEBSignPlugin.run()` (`sign_deb/__init__.py:69`) owns the trust boundary before `debsign`. Validation runs in one place (`:151-171`); no sibling plugin (`sign_rpm`, `sign_archlinux`, `sign_windows`, `sign`) calls `debsign`. Minor local repetition: `build_artifacts_dir / build_info["changes"]` appears at `:152`, `:156`, and pre-existing `:178`.
3. Existing helpers and fixtures: Searched `qubesbuilder/common.py`, `qubesbuilder/plugins/{sign*,source_deb,build_deb}/__init__.py`, `qubesbuilder/executors/{container,qubes}.py`, `tests/conftest.py`, and `tests/test_plugins.py`. Reuses `sanitize_line` (`common.py:111`), `SignError` (`plugins/sign/__init__.py:33`), `config` (`tests/test_plugins.py:64`), and `home_directory` (`tests/conftest.py:132`). `is_filename_valid` (`common.py:72`) checks allowed characters rather than equality to `build_info`, `deep_check` (`common.py:132`) checks YAML structures for `..`, and `get_invalid_symlink` (`executors/container.py:46`) recursively checks container copy-outs.
4. Hunks, branches, and tests to delete: None in production code. In `tests/test_plugins.py:277,284`, `quote-break` and `other-dsc` hit the same `.dsc` mismatch branch as `substitution` and `parent-directory` (trimming saves 2 lines, optional). `style_check.py --kind shape` reports 0 FAIL and 2 WARNs (32 non-test lines; 64 test code lines for 16 non-test lines).
5. Changes beyond the bug: None. `black -l80` passes on `sign_deb/__init__.py` (the blank-line diff at `tests/test_plugins.py:34` is pre-existing on `origin/main`; CI lint checks `qubesbuilder` only).

Verdict: `ship`

## Part B - Parser Equivalence and debsign Audit

### BLOCKER

None.

Parser equivalence: 0 disagreements across 42,283 cases in `/tmp/review/diff_test.py` (253,698 batched GNU `sed` 4.9 checks across `C`, `C.UTF-8`, and `en_US.UTF-8` for `dsc` and `buildinfo`, plus 14,052 direct `s/.../p` checks), 2,289 2-byte control/UTF-8 pair cases (6,867 checks), and 16 direct `/bin/sh` `derive_childfile` plus real `debsign` runs. Beyond `fuzz_parser_equiv.py`, this covered all 256 byte values in 20 positions, 27,104 exhaustive small-alphabet 1-/2-line combinations (CR, VT, FF, NUL, DEL, ESC, space/tab mixes, missing final newline, headers with/without colon in first/last/inner lines), multiple ranges, 4 KB-1 MB lines, trailing whitespace/control bytes after `.dsc`/`.buildinfo`, and PGP-armored files. Analytically, both GNU `sed` and Python `re.M`+`split(b"\n")` split strictly on `0x0A`; Python scans every line from the first `^(Files|Checksum)` to EOF, strictly covering all GNU `sed` `/^\(Checksum\|Files\)/,/^\(Checksum\|Files\)/` ranges (which include start and end lines, check end from the next line, and can reopen) regardless of `head -n1`; on ASCII (`0x00`-`0x7F`), `.` matches every byte including NUL/control characters in all three locales and `$` does not strip CR, so greedy `.*[ \t]` stops at the last space or tab and `\1` equals `re.split(b"[ \t]", line)[-1]`.

Legitimate `dpkg-genchanges` files: 0 false rejects on standard uploads. Verified via `Dpkg::Control::FieldsCore` (`CTRL_FILE_CHANGES`), real `dpkg-genchanges`, `patch-changes`, the e2e `.changes`, and re-running `sign_deb` on a clearsigned `.changes`: source+binary, `3.0 (quilt)`, `-dbgsym`, and non-ASCII `Maintainer`/`Changed-By`/`Description`/`Changes` (space-indented continuations, all emitted before `Checksums-*`/`Files`) pass.

Other `debsign` paths: No untrusted-content injection remains. `guess_signas` (`debsign:553-562`) does not `eval` and `-k` overrides `$maintainer`; `fixup_control` (`:441-494`) interpolates `$child` into Perl single quotes, now bounded to `is_filename_valid`-checked `build_info` names, while `$parent` is data only; `signfile`, `movefile`, and `ensure_local_copy` quote paths and never evaluate contents.

### SHOULD-FIX

None.

### NIT

- Trailing non-ASCII `XC-*` fields: `Dpkg::Control::HashCore::output` emits unknown `XC-*` (or `-D`) fields after `Files:`. Verified with real `dpkg-genchanges` (`b"Custom-Note: Caf\xc3\xa9 r\xc3\xa9sum\xc3\xa9"`), which `not line.isascii()` rejects. Because `sed`'s `Files:` range runs to EOF, scanning to EOF and requiring ASCII is necessary for safety; standard packages are unaffected.
- Pre-existing `--no-re-sign` header trust: `check_already_signed` (`debsign:206-254`) skips signing when line 1 is `-----BEGIN PGP SIGNED MESSAGE-----` without verifying a signature. Confirmed with real `DEBSignPlugin` + `debsign`: prepending that line to `.buildinfo` leaves `.dsc` and `.buildinfo` unsigned while `sign_deb` signs `.changes` and exits 0. Pre-existing on `origin/main`; track separately per C3.8(c).
