# qubes-app-linux-usb-proxy: concurrent USB attaches pick the same port, and a lock fixes it (qubes-issues#11120)

When several USB devices are attached to a qube at once, some attaches can fail. This can happen during automatic attachment at qube startup. Each attach runs `/usr/lib/qubes/usb-import`, and concurrent processes can pick the same free port of the `vhci_hcd` root hub. They read the free port from `/sys/devices/platform/vhci_hcd.0/status` before they write to `/sys/devices/platform/vhci_hcd.0/attach`. The process that loses fails with `printf: write error: Device or resource busy` (`EBUSY`). The patch locks port selection and attachment. With it, no attach failed in these runs. The runs were on Qubes OS 4.3.2 running nested under KVM, and the logs are [`before-stock-4.3.6.log`](before-stock-4.3.6.log) and [`after-patched-4.3.8.log`](after-patched-4.3.8.log).

The issue is [QubesOS/qubes-issues#11120](https://github.com/QubesOS/qubes-issues/issues/11120), a user report. No pull request was opened for this fix. Since 14 December 2026 the audit sends only security fixes upstream, so this one stays in this tracker.

## Result

Each test used 4 USB devices of the USB qube, `sys-usb:2-1` to `5-1`.

### Automatic attach at qube start, 4 boot cycles

The qube was started with `qvm-start` while dom0 had CPU load, as the reporter described.

| Build | Result |
|---|---|
| Stock 4.3.6 | 3 of 4 cycles failed. The cycles attached `cycle=2` 3/4, `cycle=3` 2/4 and `cycle=4` 3/4, with `QubesUSBException: ... usb-import: line 78: printf: write error: Device or resource busy_`. |
| Patched 4.3.8 | 0 of 4 cycles failed. All 4 boots had `4/4` attached in `qvm-usb` and `lsusb`, with zero exceptions. |

### Concurrent `qvm-usb attach` of 4 devices to a running qube, 8 rounds

| Build | Result |
|---|---|
| Stock 4.3.6 | 2 of 8 rounds failed. `round=4` and `round=7` attached 3/4, with `Device or resource busy`. |
| Patched 4.3.8 | 0 of 8 rounds failed, with `4/4` attached in all 8 rounds. |

### Normal use with the patch

A single attach and a single detach pass. While the device stays attached, `flock -n /var/run/qubes/usb-import.lock` succeeds (`LOCK_RELEASED_WHILE_ATTACHED_OK`), so the lock is released once the attach is done. This check ran only with the patch.

### Unit tests and linters on `main`

The log of these checks is [`ci-unit-rpmbuild.log`](ci-unit-rpmbuild.log).

| Check | Result |
|---|---|
| `TC_30_USBProxy_core3` without the patch | 15 passed |
| `TC_30_USBProxy_core3` with the patch | 15 passed |
| `sh -n` with the patch | clean |
| `black -l80 --check` with the patch | clean |
| `mypy` with the patch | clean |

## The patch

[`0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch`](0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch) holds commit `98e68d75d0d2` for QubesOS/qubes-app-linux-usb-proxy. The commit's base is main at `4591e95c053a`, and it cherry-picks cleanly onto `release4.3`.

## Environment

- Qubes OS 4.3.2 running nested under KVM, with Xen `4.19.6`.
- KSM was on in the KVM host. KSM can change the timing of the race and thus the failure counts.
- The dom0 and VM kernel is `6.18.64-1.qubes.fc41.x86_64`.
- The dom0 packages are `qubes-core-dom0-4.3.53-1.fc41.noarch` and `qubes-core-admin-client-4.3.36-1.fc41.noarch`.
- The dom0 side of the USB proxy is `qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch`.
- The USB backend is `sys-usb`. It exposes 4 USB HID devices, made with the Linux `dummy_hcd` and `libcomposite`.
- Their IDs are `1209:0001`..`1209:0004`.
- The frontend is an AppVM on `fedora-44-xfce`.

The two builds in the frontend:

- Stock: `qubes-usb-proxy-4.3.6-1.fc44.noarch`. Its `usb-import` has the sha256 `db3c5a22...`.
- Patched: `qubes-usb-proxy-4.3.8-1.fc44.noarch`. Its `usb-import` has the sha256 `76527728...`.

## Not covered

- SuperSpeed physical USB 3.x devices, on the `ss` hub at `>= 5000` Mbps. The test used the high-speed `hs` ports of `dummy_hcd`, at 480 Mbps. Both port kinds use the same `$DEVPATH/status` and `$DEVPATH/attach` sysfs files, which the lock serializes.
- The patch also adds the integration test `test_012_assign_multiple`, which was not run. The CI log ran only the 15 unit tests of `TC_30_USBProxy_core3`.

## Files

- [`before-stock-4.3.6.log`](before-stock-4.3.6.log): the runs with the stock package.
- [`after-patched-4.3.8.log`](after-patched-4.3.8.log): the runs with the patch.
- [`ci-unit-rpmbuild.log`](ci-unit-rpmbuild.log): the unit tests, the linters and the RPM build.
- [`0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch`](0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch): the patch.

Models used: patch and tests by Gemini 4 Carbon, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
