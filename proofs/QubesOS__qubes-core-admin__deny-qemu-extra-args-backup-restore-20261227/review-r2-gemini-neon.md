# Independent Cross-Family Code & Shape Review (Round 2, Gemini 4 Neon) - R5-08

- Verdict: **SHIP**
- Target repository: `/tmp/deep-races-20261227/fix-r5-08-qemu-extra-args/repo` (read-only; verified untouched)
- Base commit: `8e45f31d198d5e70a991e77ab38395ea60424ada`
- Reviewed Commit 1: `fed72d6214389fa2c1ce2c6e60559eff4bb6aae3` (tree `02ffbebc05994d92dc3dc0ee8a8b842151fed1a9`)
- Reviewed HEAD (Commit 2): `c6de52691d7ec18283d1143f5d778b56e1f74dca`
- Reviewed `HEAD^{tree}`: `57211d551e9bb9e43e4c95f562c5a68d0aeb36c7`
- Writer model family: Anthropic (Claude Sonnet 5.6)
- Reviewer model family: Google (Gemini 4 Neon)
- Prior review: `/tmp/deep-races-20261227/fix-r5-08-qemu-extra-args/review-gemini-neon.md`
- Guides read: `/root/.omo/agent/skills/qubes-code-quality/references/repos/qubes-core-admin.md`, `/root/.omo/agent/skills/qubes-code-quality/references/families/core-admin.md`

## Verdict Summary

All round-1 blockers and non-blocking cleanups are resolved, all independent scratch-clone checks pass cleanly, and the removal-only shape review passes on `HEAD^{tree}` `57211d551e9bb9e43e4c95f562c5a68d0aeb36c7`. Verdict: **SHIP**.

## 1. Round-1 Blocker & Cleanup Verification

1. **Blocker 1 (installed-package policy path fallback in `qubes/tests/ext_admin.py`) — RESOLVED:**
   - `qubes/tests/ext_admin.py:94-107` resolves `pathlib.Path(__file__).parents[2] / "qubes-rpc-policy" / "85-admin-backup-restore.policy"` first and falls back to `pathlib.Path("/etc/qubes/policy.d/85-admin-backup-restore.policy")` when the checkout file does not exist, matching `qubes/tests/devices_pci.py:147-150`, `qubes/tests/vm/qubesvm.py:49-52`, `Makefile:166-167`, and `rpm_spec/core-dom0.spec.in:573`. It also reads with explicit `encoding="utf-8"`.
   - Verified outside a git checkout (copied `qubes/` into a scratch `site-packages/` with no `qubes-rpc-policy/` directory) using an isolated `unshare -m` overlayfs over `/etc` (host `/etc/qubes` verified untouched):
     - No `/etc/qubes/policy.d/85-admin-backup-restore.policy` present: fails with `FileNotFoundError: '/etc/qubes/policy.d/85-admin-backup-restore.policy'` (confirming fallback path is selected).
     - Patched policy installed at `/etc/qubes/policy.d/85-admin-backup-restore.policy`: `5 passed` via `pytest` and `Ran 5 tests ... OK` via `python3 -m unittest -v qubes.tests.ext_admin`.
     - Unpatched base policy installed at `/etc/qubes/policy.d/85-admin-backup-restore.policy`: `1 failed, 4 passed` (`AssertionError: AccessDenied not raised` at `qubes/tests/ext_admin.py:145`).
     - Inside a git checkout with unpatched base policy in `/etc`: `5 passed` (confirming checkout copy takes precedence over `/etc`).
2. **Blocker 2 (positive control feature in `qubes/tests/ext_admin.py`) — RESOLVED:**
   - `qubes/tests/ext_admin.py:148` now checks `evaluate("gui")` against `qrexec.policy.parser.AllowResolution`. `"gui"` is a normal restorable feature (`qubes/ext/core_features.py:94,221`), not in `qubes.ext.admin.PROHIBITED_FEATURES` (`qubes/ext/admin.py:30-35`), and not stripped in `qubes/backup.py:859-864`.
3. **Commit 1 policy diff & commit message — VERIFIED:**
   - Commit 1 (`fed72d6214389fa2c1ce2c6e60559eff4bb6aae3`) tree is `02ffbebc05994d92dc3dc0ee8a8b842151fed1a9` (unchanged from round 1; `qubes-rpc-policy/85-admin-backup-restore.policy`, +3/-1).
   - Subject updated to `Deny qemu-extra-args during backup restore` (42 chars). `style-check --kind commit-msg --repo QubesOS/qubes-core-admin` reports `0 failures, 0 warnings` on Commit 1 and `0 failures, 0 warnings` on Commit 2.
   - Full `FilePolicy` stack check (with `85-admin-backup-restore.policy`, generated `90-admin-default.policy`, `90-default.policy`, `91-admin-default-deny.policy`, `include/admin-*`): denies `disp-backup-restore` -> `restored-hvm` / `restored-tpl` / `existing-vm` / `dom0` for `+qemu-extra-args`, and allows `+gui`, `+qrexec`, `+video-model`, `+menu-items` (`target=dom0`) on `restored-hvm`.
   - Non-blocking round-1 note on `SUMMARY.md`: the unverified `qemu: -r508-extra-probe: invalid option` line was removed and replaced with the verified live-log findings.

## 2. Commit Split, Identity, Patch Replay & Test/Lint Verification

All runs executed in fresh `/tmp` scratch clones; target repo remained clean (`HEAD=c6de52691d7ec18283d1143f5d778b56e1f74dca`, `HEAD^{tree}=57211d551e9bb9e43e4c95f562c5a68d0aeb36c7`, empty `git status --porcelain`).

- **Strict 2-commit split above `8e45f31d198d5e70a991e77ab38395ea60424ada`:**
  1. `fed72d6214389fa2c1ce2c6e60559eff4bb6aae3` (tree `02ffbebc05994d92dc3dc0ee8a8b842151fed1a9`): `M qubes-rpc-policy/85-admin-backup-restore.policy` (+3/-1, production-only).
  2. `c6de52691d7ec18283d1143f5d778b56e1f74dca` (tree `57211d551e9bb9e43e4c95f562c5a68d0aeb36c7`): `M qubes/tests/ext_admin.py` (+63/-0, tests-only).
  - Author/Committer on both: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Zero `Co-authored-by`, zero `Signed-off-by`.
- **Patch & `git am` replay:**
  - Exported `patches/0001-*.patch` and `patches/0002-*.patch` are byte-identical to `git format-patch 8e45f31d..HEAD`.
  - Clean `git am` replay onto `8e45f31d198d5e70a991e77ab38395ea60424ada` reproduces exact Commit 1 tree `02ffbebc05994d92dc3dc0ee8a8b842151fed1a9` and exact `HEAD^{tree}` `57211d551e9bb9e43e4c95f562c5a68d0aeb36c7`.
- **3-arm pytest (`PYTHONPATH=/tmp/rev-core-admin-1011-20261226/qubes-core-qrexec:test-packages python3 -m pytest -p no:cacheprovider -v qubes/tests/ext_admin.py`):**
  - Arm 1 (base `8e45f31d` + Commit 2 cherry-picked): `1 failed, 4 passed` (`rc=1`; `test_002_restore_policy_denies_qemu_extra_args` fails at `qubes/tests/ext_admin.py:145` with `AssertionError: AccessDenied not raised`).
  - Arm 2 (Commit 1 alone `fed72d62`): `4 passed` (`rc=0`).
  - Arm 3 (HEAD `c6de5269`): `5 passed` (`rc=0`).
- **Static & shape checks:**
  - `black -l80 --check --diff qubes`: `134 files would be left unchanged.` (`rc=0`).
  - `pylint --ignore-paths='' qubes/tests/ext_admin.py`: `10.00/10` (`rc=0`, 0 messages).
  - `pylint qubes/ext/admin.py`: `10.00/10` (`rc=0`).
  - `pylint -j 4 -r n qubes` (HEAD vs base): `9.99/10` (`rc=2`), identical to base `8e45f31d` (only 5 pre-existing `sphinx` `import-error` entries in `qubes/dochelpers.py`).
  - `mypy --cache-dir=/dev/null --ignore-missing-imports --exclude tests/ qubes` (HEAD vs base): `rc=1` (3 errors), identical to base `8e45f31d` (`qubes/vm/dispvm.py:803`, `qubes/ext/pci.py:46`, `qubes/tools/qubesd.py:33`).
  - `mypy --cache-dir=/dev/null --ignore-missing-imports --follow-imports=silent --check-untyped-defs qubes/tests/ext_admin.py`: `Success: no issues found in 1 source file` (`rc=0`).
  - `style-check --kind shape --git <scratch> --base 8e45f31d198d5e70a991e77ab38395ea60424ada`: `0 failures, 0 warnings` (tree `57211d551e9bb9e43e4c95f562c5a68d0aeb36c7`).

## 3. Removal-Only Shape Review (Exact Tree `57211d551e9bb9e43e4c95f562c5a68d0aeb36c7`)

1. **Smallest change fixing the symptom:** Yes. Commit 1 adds one deny line and updates a 2-line comment in `qubes-rpc-policy/85-admin-backup-restore.policy` (+3/-1); Commit 2 adds one focused unit test in `qubes/tests/ext_admin.py` (+63/-0).
2. **Single owner / no duplicated logic:** `qubes-rpc-policy/85-admin-backup-restore.policy:19` is the sole owner of the restore-policy restriction; zero duplicated logic.
3. **Existing helpers and conventions reused:** Reuses `TC_50_Admin`, `qrexec.policy.parser.StringPolicy`/`Request`/`AllowResolution`, and the repo's checkout-first `/etc` fallback pattern.
4. **Hunks/branches/tests to delete:** None.
5. **Changes beyond the bug:** None.

**Final verdict:** **SHIP** (`HEAD`: `c6de52691d7ec18283d1143f5d778b56e1f74dca`, `HEAD^{tree}`: `57211d551e9bb9e43e4c95f562c5a68d0aeb36c7`).
