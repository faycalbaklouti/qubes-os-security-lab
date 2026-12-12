# App-menu icon path handling: existing PNGs can be re-tinted outside their qube (#11324)

> **Upstream (checked 12 December 2026):** [`#11324`](https://github.com/QubesOS/qubes-issues/issues/11324) (closed, not planned); [`QubesOS/qubes-desktop-linux-common#84`](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84) (open).

> **Scope and patch correction (2 December 2026):** The direct `Appmenus.appicons_create()` call on an installed dom0 package in a **temporary test directory** changed an existing sibling icon's PNG; a full `admin.vm.feature.Set` → `qvm-appmenus` or malicious-backup chain was **not** executed live. No arbitrary file contents, window-border spoofing, dom0 privilege escalation, or impact beyond opening/re-tinting an existing PNG was demonstrated. The old [patch 08 is WITHDRAWN — DO NOT APPLY](../../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch) because it rejects valid menu names and fails to apply to `release4.3`/PR #81. The standalone replacement [`11324-qubes-desktop-linux-common-appicons-{main,r43}.patch`](../../patches/verified/core-python/README.md) (superseding the earlier [review-only candidate](../../verification/maintainer-triage/candidates/11324/README.md)) was verified live in `dom0` on 3 December 2026 ([Trace 31](../../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt)), blocking `../` traversal while preserving `_private.png` and normal icons (submitted upstream on 10 December 2026 as PGP-signed PR [`qubes-desktop-linux-common#84`](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84), CI passing).

**Severity:** LOW (renamed from `21-MEDIUM` on 12 December 2026). The evidence is a direct call to the real function in a temporary directory. The admin API and backup-restore paths were not run, and the only effect shown is re-tinting an existing PNG. The fix is open as [`qubes-desktop-linux-common#84`](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84).

**Plain English:** A crafted menu entry containing `/` can make the app-menu icon generator use a PNG outside that qube's icon directory. In the lab, calling the real function directly re-tinted another qube's existing icon. It did not change Qubes' trusted window border or write attacker-chosen bytes.

## Bounded evidence and source-path nuance

- The original direct-call test on installed `qubes-desktop-linux-common-4.3.1-1.fc41` in a temporary dom0-based directory changed the sibling PNG's color; it did not trigger the admin API or backup restore. [Original test](../../reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py) and the [17-issue audit matrix](../../verification/maintainer-triage/README.md) record that limit. Live `dom0` `qubes-desktop-linux-common-4.3.1-1.fc41` parity with `r4.3/current` was confirmed on 2 December 2026 before AWS host SSH went offline.
- The [`main`/`release4.3` review-only patch and raw logs](../../verification/maintainer-triage/candidates/11324/README.md) call real `Appmenus.appicons_create()` and use real Pillow image decode/re-tint. Three traversal subtests fail on the original function and pass after the new `if x and '/' not in x` filter; valid `_private.desktop`, names containing `..` without a slash, and ordinary icons remain working. PR #81 compatibility was also checked. For that earlier 2-Dec candidate, no source patch was installed in the live lab; the subsequent 3-Dec live `dom0` post-fix run on `11324-qubes-desktop-linux-common-appicons-{main,r43}.patch` is recorded in [Trace 31](../../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt).
- **Correction to the former impact statement:** For `../../` or absolute paths escaping the qube's directory on tested `main`/`release4.3` layouts, `src_icon == dst_icon` and an existing PNG is re-tinted **in place**. A single `../` can instead write a re-tinted *copy* of an existing template PNG in another directory if that directory exists; PR #81's store layout can also have distinct source and destination. In **all tested cases**, the output was a Pillow-encoded version of an existing PNG, not arbitrary bytes. Treat any different path geometry as untested, not proof of a wider write.

## Read-only self-check and missing gates

In `dom0`, check installed versions and inspect (do not set) potentially unusual menu feature values:

```bash
rpm -q qubes-desktop-linux-common
vm=your-test-qube  # replace with the name of a VM you already own
qvm-features "$vm" menu-items
```

An entry containing a literal `/` is suspicious but **does not alone prove an exploit or that another icon changed**. Do not set a malicious feature or restore an untrusted backup merely to try this on a production system. To reproduce the bounded function behavior safely, follow the [throwaway-host commands, exact branch hashes and expected output](../../verification/maintainer-triage/candidates/11324/README.md).

**3 December 2026 verification:** Standalone [`11324-qubes-desktop-linux-common-appicons-{main,r43}.patch`](../../patches/verified/core-python/README.md) was verified live in `dom0` ([Trace 31](../../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt)), blocking `../` icon traversal while preserving `_private.png` and normal icons alongside end-to-end `qvm-backup-restore --paranoid-mode`. Old patch 08's strict regex remains withdrawn.

**Verified standalone `main` & `release4.3` patches:** [`11324-qubes-desktop-linux-common-appicons-main.patch`](../../patches/verified/core-python/11324-qubes-desktop-linux-common-appicons-main.patch) and [`r43`](../../patches/verified/core-python/11324-qubes-desktop-linux-common-appicons-r43.patch) ([index & logs](../../patches/verified/core-python/README.md)).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3 / Admin API / Pillow PNG logic — `PC_CONTROLLED = 0` on tested paths and `0` command executions both pre-fix and post-fix)
- **What the proof shows:** In plain English: these `qubesd`, disposable-firewall, backup-restore, `qmemman`, and app-icon bugs live in Python 3 logic and XML/tag state, so they do not perform native memory writes on the tested Python paths (`PC_CONTROLLED = 0` observed) or hijack `RIP`. `py_ast_boundary_check.py` across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC) confirms **`0` `ctypes` pointer writes, `0` `eval`/`exec`/`compile`, `0` `pickle`/`marshal`, and `0` guest-interpolated `shell=True` calls**, while obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`) confirm Jinja2 `autoescape=True` SSTI immunity, `lxml` external-entity (`XXE`) rejection, and `.bashrc`/`/proc/self/mem` symlink rejection in `appicons_create` (`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0` pre & post).
- **Proof artifacts & recorded trace:** [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) (JSON verdict: [`lane-13-core-admin-restore-dispvm.json`](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Multi-step chain verification (`#11317` restore → `#11324` `appicons_create` → Pillow PNG barrier):** [`lane-24-chain-windows-qwt-and-restore-wyng.md`](../../verification/pc-control-proofs/proofs/lane-24-chain-windows-qwt-and-restore-wyng.md) ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)) confirms Pillow rejects non-image scripts (`UnidentifiedImageError`) and serializes valid inputs strictly as `PNG` binary data (`dom0` `PC_CONTROLLED = 0`).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
  ```

