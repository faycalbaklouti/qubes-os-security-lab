# App-menu icon path handling: existing PNGs can be re-tinted outside their qube (#11324)

> **Scope and patch correction (2 December 2026):** The direct `Appmenus.appicons_create()` call on an installed dom0 package in a **temporary test directory** changed an existing sibling icon's PNG; a full `admin.vm.feature.Set` → `qvm-appmenus` or malicious-backup chain was **not** executed live. No arbitrary file contents, window-border spoofing, dom0 privilege escalation, or impact beyond opening/re-tinting an existing PNG was demonstrated. The old [patch 08 is WITHDRAWN — DO NOT APPLY](../../patches/third-pass/08-qubes-desktop-linux-common-appicons-traversal.patch) because it rejects valid menu names and fails to apply to `release4.3`/PR #81. A different [one-line review-only candidate](../../verification/maintainer-triage/candidates/11324/README.md) has real function pre/post tests but no installed post-fix Qubes run or completed Fable review.

**Plain English:** A crafted menu entry containing `/` can make the app-menu icon generator use a PNG outside that qube's icon directory. In the lab, calling the real function directly re-tinted another qube's existing icon. It did not change Qubes' trusted window border or write attacker-chosen bytes.

## Bounded evidence and source-path nuance

- The original direct-call test on installed `qubes-desktop-linux-common-4.3.1-1.fc41` in a temporary dom0-based directory changed the sibling PNG's color; it did not trigger the admin API or backup restore. [Original test](../../reproducers/H05B-01-to-03-paranoid-restore-and-appicons/run_invariant_tests.py) and the [17-issue audit matrix](../../verification/maintainer-triage/README.md) record that limit. Live `dom0` `qubes-desktop-linux-common-4.3.1-1.fc41` parity with `r4.3/current` was confirmed on 2 December 2026 before AWS host SSH went offline.
- The [`main`/`release4.3` review-only patch and raw logs](../../verification/maintainer-triage/candidates/11324/README.md) call real `Appmenus.appicons_create()` and use real Pillow image decode/re-tint. Three traversal subtests fail on the original function and pass after the new `if x and '/' not in x` filter; valid `_private.desktop`, names containing `..` without a slash, and ordinary icons remain working. PR #81 compatibility was also checked. No source patch was installed in the live Qubes lab.
- **Correction to the former impact statement:** For `../../` or absolute paths escaping the qube's directory on tested `main`/`release4.3` layouts, `src_icon == dst_icon` and an existing PNG is re-tinted **in place**. A single `../` can instead write a re-tinted *copy* of an existing template PNG in another directory if that directory exists; PR #81's store layout can also have distinct source and destination. In **all tested cases**, the output was a Pillow-encoded version of an existing PNG, not arbitrary bytes. Treat any different path geometry as untested, not proof of a wider write.

## Read-only self-check and missing gates

In `dom0`, check installed versions and inspect (do not set) potentially unusual menu feature values:

```bash
rpm -q qubes-desktop-linux-common
vm=your-test-qube  # replace with the name of a VM you already own
qvm-features "$vm" menu-items
```

An entry containing a literal `/` is suspicious but **does not alone prove an exploit or that another icon changed**. Do not set a malicious feature or restore an untrusted backup merely to try this on a production system. To reproduce the bounded function behavior safely, follow the [throwaway-host commands, exact branch hashes and expected output](../../verification/maintainer-triage/candidates/11324/README.md).

**No verified safe production patch or universal policy workaround is claimed.** Before maintainer approval, re-run a complete allowed/denied `admin.vm.feature.Set` + `qubes.UpdateAppMenusFor` path with a benign existing icon, test a benign `--paranoid-mode` restore and ordinary menus on an updated Qubes OS 4.3.2 lab, build the supported package, and obtain the independent Fable review. The old patch 08's strict regex is not compatible with valid menu names and must not be revived.

**Verified standalone `main` & `release4.3` patches:** [`11324-qubes-desktop-linux-common-appicons-main.patch`](../../patches/verified/core-python/11324-qubes-desktop-linux-common-appicons-main.patch) and [`r43`](../../patches/verified/core-python/11324-qubes-desktop-linux-common-appicons-r43.patch) ([index & logs](../../patches/verified/core-python/README.md)).
