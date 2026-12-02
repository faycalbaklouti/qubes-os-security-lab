# Review-only candidate: keep app-menu icon names inside their qube (#11324)

**Status: real `Appmenus.appicons_create()` function tests, not a verified backup-restore exploit or installed fix.** An earlier direct call in a temporary dom0-based directory re-tinted a sibling qube's **existing PNG**. It did **not** run a complete `admin.vm.feature.Set` or malicious-backup path, write attacker-chosen bytes, change X11 window security borders, or demonstrate privilege escalation. `src_icon == dst_icon` holds for the two-level `../../` and absolute escaping paths on `main`/`release4.3`, but **not** for all single-level `../` or PR #81 store layouts: those can re-tint a *copy* of an existing template PNG to another location. [Old combined patch 08 is WITHDRAWN](../../../../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch) for valid-icon regression and release/PR incompatibility.

## Exact source and one-line production guard

The [`main.patch`](main.patch) changes the icon whitelist comprehension to `for x in whitelist if x and '/' not in x`. `/`-bearing names are ignored rather than resolving outside the qube's icon directory; empty tokens are ignored. Names beginning with `_` or containing `..` **without a slash** stay valid. The same change is in [`release4.3.patch`](release4.3.patch); it also cherry-picks cleanly onto PR #81 (tested, not part of this packet's release package). This is a review-only code candidate, not an end-to-end QSB claim.

| Source checked 2 Dec 2026 17:01 UTC | Base | Candidate commit | Archived patch hash |
|---|---|---|---|
| `qubes-desktop-linux-common` `main` | `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` | `242f047a3ebb15dbd6e2afa4191994dde684533c` | [`main.patch`](main.patch): SHA-256 `8e758f567ad6dc4c6698d50212b6d712a93a9851ece525341341c5d765d0e2d2` |
| `release4.3` | `3667bff4eddc3c901ac1b09902b089c0ac712d8d` | `3daf3115f10a97e254ff967d33fe63c08616ee83` | [`release4.3.patch`](release4.3.patch): SHA-256 `ba45ca769d1ebeadc0137b5e7d76171ce2931873de7775456755c7a8e80cc40e` |
| PR #81 test tree | `496945d1cec977c2660b83a8d3ca480451595a98` | Main change applied to PR; no package | [PR #81 pre/post pytest logs](logs/) |

## Re-run in a throwaway development checkout, NOT in production dom0

Install the project's test dependencies (including Pillow, numpy, XDG helpers and Qubes Python dependencies) in an isolated host environment. On the AWS test host, the exact temporary file swap below kept the **new tests** while restoring only unmodified production source for a true pre-fix check. **Use a new throwaway checkout with no user changes**; these two redirections intentionally change that checkout's production file.

```bash
git clone https://github.com/QubesOS/qubes-desktop-linux-common.git review-11324
cd review-11324
git checkout 992d022cd39bc4523d67d62d52f2f4374b6ff0e1
git am /path/to/this/directory/main.patch
git show HEAD^:qubesappmenus/__init__.py > qubesappmenus/__init__.py
PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -v -p no:cacheprovider qubesappmenus/tests.py
# Expected on the configured test host: test_010 has THREE failing traversal subtests.
git show HEAD:qubesappmenus/__init__.py > qubesappmenus/__init__.py
PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -v -p no:cacheprovider qubesappmenus/tests.py
# Expected on the same host: 24 passed, 3 formerly failing subtests passed; warnings are not hidden.
```

Recorded source-function tests: [`main` pre](logs/v2-main-prefix-pytest.log) / [post](logs/v2-main-postfix-pytest.log): 3 failing subtests → 24 passed; [`release4.3` pre](logs/v2-release4.3-prefix-pytest.log) / [post](logs/v2-release4.3-postfix-pytest.log): 3 failing → 16 passed; [PR #81 pre](logs/v2-pr81-prefix-pytest.log) / [post](logs/v2-pr81-postfix-pytest.log): 3 failing → 42 passed. Warnings appear in the raw logs and are **not suppressed**. [`v2-probe-all.log`](logs/v2-probe-all.log) records actual source/destination paths and changed-file hashes. The previous strict-regex patch 08 fails `git apply --check` on `release4.3` and PR #81; its historical bytes and hash are archived under [WITHDRAWN.md](../../../../patches/WITHDRAWN.md).

**Still required:** Fable hostile review of this v2 change, a Qubes-supported package build, and a safe real feature-set/backup-restore trigger plus ordinary icon/menu tests on current Qubes 4.3.2 (`qubes-desktop-linux-common-4.3.1-1.fc41` verified matching `latest` in live `dom0` on 2 December 2026 before AWS host SSH went offline; no post-fix live system or full malicious-archive chain is claimed). Do not request QSB treatment or an approval-seeking PR from this packet.
