# QubesOS/qubes-app-linux-usb-proxy#65: qvm-usb detach after a qubesd restart (live test)

**Result: the PR fixes the bug on a live Qubes OS 4.3.2 dom0 (bare metal) with a virtual USB stick.** With the
`main` package the PR is based on (`4591e95`), after `qubesd` restarted the attached stick was reported under
the frontend qube's name (`e2e-l4-uf:1-1 ... unknown usb device`) and `qvm-usb detach` failed. With the PR the
stick stayed listed under its backend and was detached.

| Check (stick `e2e-l4-ub:1-1` attached to `e2e-l4-uf`, then `systemctl restart qubesd`) | main `4591e95` | With #65 |
|---|---|---|
| `qvm-device usb list e2e-l4-uf` after the restart | `e2e-l4-uf:1-1  ?******: unknown vendor unknown usb device` | `e2e-l4-ub:1-1  USB_Storage: Linux Foundation ... e2e-l4-uf (attached)` |
| `qvm-usb detach e2e-l4-uf e2e-l4-ub:1-1` | `Device detach failed: Device 1-1 not found or not attached to any VM!`, rc=1; stick still in the frontend | rc=0; stick gone from the frontend |
| Regression: attach, list, detach again (no restart) | attach refused (`already attached`), detach rc=1 | attach rc=0, listed as attached, detach rc=0 |

Qubes OS 4.3 releases are not affected: the bug comes from `fbe494a2`, which is only on `main`
(4.3.2 ships `qubes-usb-proxy-dom0` 4.3.6).

## What was tested
- PR head tested: `a6c13960dbdf9469d6682142d657cd6be59c08e0`, built as `qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41`;
  "before" is the PR's base, `main` `4591e95c053a7092b42cee2216739e1d217ac4e5`, built the same way
  (`-1.l4base65`). Both are the exact `main` code (no backport needed: `main` is 5 commits ahead of
  `release4.3` here and runs on the 4.3.53 core-admin). Installed with `rpm -Uvh` and `qubesd` restarted; the
  stock 4.3.6 package was restored afterwards (host swap log).
- Virtual USB device: in a throwaway backend qube (`e2e-l4-ub`, Fedora 44, stock `qubes-usb-proxy` 4.3.6),
  `dummy_hcd` plus a `libcomposite` mass-storage gadget (16 MiB image, `1d6b:0104`) bound to the dummy UDC. It
  shows up in `qvm-usb list` like a real stick and is attached with `qvm-usb attach` to the frontend
  `e2e-l4-uf`. Script: `logs/s65.sh`.
- The PR run started with the stick still attached, because the `main` run could not detach it; its own
  attach step therefore reports `already attached`, and the restart and detach steps run from that state.
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, `qubes-core-dom0` 4.3.53, KSM off, dom0 boot_id `ef0697c8`.
  The tracebacks at the end of both logs are from another test's `qvm-appmenus` running at the same time
  (unrelated qube `e2e-l4-n10b`).

## Not covered
- A physical USB device and the system tray widget; the virtual gadget goes through the same qubes-usb-proxy
  path in the backend.
