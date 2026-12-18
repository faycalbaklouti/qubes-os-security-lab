# qubes-app-linux-usb-proxy#65: `qvm-usb detach` after a qubesd restart, rerun with the PR's first version

Restarting qubesd prevented detaching an already attached USB stick. This happened with the build of `main` that the pull request was based on (`4591e95`), which listed the stick under the frontend qube's name. With the first version of the pull request, the stick stayed listed under its backend and was detached. The run used a virtual USB stick on Qubes OS 4.3.2 on physical hardware. The logs are [`logs/before-main-4591e95.txt`](logs/before-main-4591e95.txt) and [`logs/after-pr65.txt`](logs/after-pr65.txt).

Qubes OS 4.3 releases are not affected. The bug comes from `fbe494a2`, which is only on `main`. Qubes OS 4.3.2 ships `qubes-usb-proxy-dom0` 4.3.6.

The tested code is no longer upstream. On 15 December 2026, main reverted `fbe494a` as `9d4e53d`. [QubesOS/qubes-app-linux-usb-proxy#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) now restores that change with fixes, and the [record of its current version](../QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/README.md) tests it. The issue, [QubesOS/qubes-issues#11379](https://github.com/QubesOS/qubes-issues/issues/11379), was closed when checked on 17 December 2026.

## Result

The stick was attached to the frontend qube, and then `systemctl restart qubesd` ran. In the logs, the names of the test qubes begin with `e2e-`, and the stick is `1-1` of the backend qube.

### Listing the frontend's devices after the restart

The command is `qvm-device usb list <frontend>`.

| Build | Output |
|---|---|
| main `4591e95` | listed as `1-1` of the frontend: `?******: unknown vendor unknown usb device` |
| With #65 | listed as `1-1` of its backend: `USB_Storage: Linux Foundation ...`, attached to the frontend |

### Detaching the stick

The command is `qvm-usb detach <frontend> <backend>:1-1`.

| Build | Result |
|---|---|
| main `4591e95` | `Device detach failed: Device 1-1 not found or not attached to any VM!`, rc=1, and the stick stays in the frontend |
| With #65 | rc=0, and the stick is gone from the frontend |

### Regression: attach, list, detach again (no restart)

| Build | Result |
|---|---|
| main `4591e95` | attach refused (`already attached`), detach rc=1 |
| With #65 | attach rc=0, listed as attached, detach rc=0 |

Since `main` failed to detach the stick, the PR run reported `already attached` and tested restart and detach from that state.

## What was tested

- The PR head `a6c13960dbdf9469d6682142d657cd6be59c08e0`, built as `qubes-usb-proxy-dom0-4.3.8-1.l4pr65.fc41`.
- "Before" is the PR's base, main at `4591e95c053a7092b42cee2216739e1d217ac4e5`, built the same way (`-1.l4base65`).
- Both are the exact `main` code, with no backport. Here `main` is 5 commits ahead of `release4.3` and runs on the 4.3.53 core-admin.
- Each build was installed with `rpm -Uvh`, and `qubesd` was restarted. The stock 4.3.6 package was restored afterwards.

A throwaway backend qube runs Fedora 44 with the stock `qubes-usb-proxy` 4.3.6. In it, `dummy_hcd` and a `libcomposite` mass-storage gadget are bound to the dummy UDC. The gadget has a 16 MiB image and the ID `1d6b:0104`. The stick then shows up in `qvm-usb list` like a real one and is attached to the frontend qube with `qvm-usb attach`. The script is [`logs/s65.sh`](logs/s65.sh).

## Environment

- Qubes OS 4.3.2 on physical hardware, Xen 4.19.6, `qubes-core-dom0` 4.3.53.
- KSM was off. This functional test measures no timing or memory.
- The dom0 boot_id was `ef0697c8`.
- Both logs end with tracebacks from another test's `qvm-appmenus`, which ran at the same time on an unrelated test qube.

## Not covered

A physical USB device and the system tray widget. The virtual gadget goes through the same qubes-usb-proxy path in the backend.

## Files

- [`logs/before-main-4591e95.txt`](logs/before-main-4591e95.txt): the run with `main`.
- [`logs/after-pr65.txt`](logs/after-pr65.txt): the run with the PR.
- [`logs/s65.sh`](logs/s65.sh) and [`logs/lib.sh`](logs/lib.sh): the test script.
- [`logs/SOURCE_COMMIT-base`](logs/SOURCE_COMMIT-base) and [`logs/SOURCE_COMMIT-pr65`](logs/SOURCE_COMMIT-pr65): the commit of each build.
- [`logs/rpm-SHA256SUMS`](logs/rpm-SHA256SUMS): the hashes of the RPMs.
- [`tested-paragraph.md`](tested-paragraph.md) and [`traces.md`](traces.md): the test summary and the traces written for the PR description.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
