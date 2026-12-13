# End-to-end proof: concurrent `usb-import` `vhci_hcd` port selection lock (`QubesOS/qubes-issues#11120`)

When two or more USB devices are attached to a qube concurrently (for example multiple auto-attach USB devices on qube startup), concurrent `/usr/lib/qubes/usb-import` processes read the same free root-hub port from `/sys/devices/platform/vhci_hcd.0/status` before writing to `/sys/devices/platform/vhci_hcd.0/attach`, causing losing writes to fail with `printf: write error: Device or resource busy` (`EBUSY`) and leaving devices unattached.

Patch: [`0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch`](0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch) (commit `98e68d75d0d2` on `QubesOS/qubes-app-linux-usb-proxy` `main` `4591e95c053a`; cherry-picks cleanly onto `release4.3`).

## Environment

- Qubes OS 4.3.2 nested lab (`KSM on at L0`), Xen `4.19.6`, dom0 and VM kernel `6.18.64-1.qubes.fc41.x86_64`
- dom0 packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch`
- USB backend: `sys-usb` exposing 4 Linux `dummy_hcd` + `libcomposite` USB HID devices (`1209:0001`..`1209:0004` on `sys-usb:2-1`..`5-1`)
- Frontend AppVM (`fedora-44-xfce`): stock `qubes-usb-proxy-4.3.6-1.fc44.noarch` (`usb-import` sha256 `db3c5a22...`) vs patched `qubes-usb-proxy-4.3.8-1.fc44.noarch` (`usb-import` sha256 `76527728...`)

## Before / After Summary

| Test case (4 USB devices `sys-usb:2-1`..`5-1`) | Stock `qubes-usb-proxy-4.3.6-1.fc44` | Patched `qubes-usb-proxy-4.3.8-1.fc44` |
|---|---|---|
| 4 auto-attach VM boot cycles (`qvm-start` with dom0 CPU load per reporter) | **3 / 4 cycles failed** (`cycle=2` 3/4, `cycle=3` 2/4, `cycle=4` 3/4 attached; `QubesUSBException: ... usb-import: line 78: printf: write error: Device or resource busy_`) | **0 / 4 cycles failed** (`4/4` attached in `qvm-usb` and `lsusb` on all 4 boots, zero exceptions) |
| 8 concurrent 4-device `qvm-usb attach` rounds on running VM | **2 / 8 rounds failed** (`round=4` and `round=7` attached 3/4 with `Device or resource busy`) | **0 / 8 rounds failed** (`4/4` attached in all 8 rounds) |
| Normal-use regression (single attach, lock release check while attached, single detach) | N/A | Single attach & detach pass; `flock -n /var/run/qubes/usb-import.lock` succeeds while device stays attached (`LOCK_RELEASED_WHILE_ATTACHED_OK`) |
| Unit tests & linters on `main` | 15 passed (`TC_30_USBProxy_core3`) | 15 passed (`TC_30_USBProxy_core3`), `sh -n`, `black -l80 --check`, `mypy` clean (`ci-unit-rpmbuild.log`) |

## Not Covered

- SuperSpeed (`ss` hub, `>= 5000` Mbps) physical USB 3.x hardware devices (`dummy_hcd` high-speed `480` Mbps `hs` ports were tested; both `hs` and `ss` ports share the same `$DEVPATH/status` and `$DEVPATH/attach` sysfs interface serialized by the lock).

## Files

- [`before-stock-4.3.6.log`](before-stock-4.3.6.log)
- [`after-patched-4.3.8.log`](after-patched-4.3.8.log)
- [`ci-unit-rpmbuild.log`](ci-unit-rpmbuild.log)
- [`0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch`](0001-usb-import-lock-vhci_hcd-port-selection-and-attach.patch)
