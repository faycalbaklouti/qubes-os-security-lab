# EXP-U10-06: `qubes-video-companion` dom0 extension trusts `untrusted_qdb` `connected-to`, allowing cross-qube webcam attachment spoofing and detach blocking

In `qubes-video-companion`'s `dom0` `qubesd` extension (`core3ext/qvc/__init__.py`), `WebcamDeviceExtension` watches `/webcam-devices` in every qube's untrusted QubesDB and determines `WebcamDevice.attachment` solely from `backend_domain.untrusted_qdb.read("/webcam-devices/<port>/connected-to")`. Any compromised AppVM can spoof an active webcam attachment onto `vault` or `work` in `dom0`, and a compromised `sys-usb` can hide an active `dom0`-attached webcam stream and make `qvm-device webcam detach` fail.

## Affected versions and configuration
- Upstream `QubesOS/qubes-video-companion` `4.3.5-1` (`main` `b9a06e9`).
- Configuration: Opt-in (`qubes-video-companion-dom0` installed in `dom0`).

## Root cause
1. Unverified cross-qube attachment claims (`core3ext/qvc/__init__.py:143-171, 224`): `on_domain_init_load()` registers `/webcam-devices` QubesDB watches on all domains, and `WebcamDevice.attachment` resolves whatever VM name is written in `backend_domain.untrusted_qdb` `/webcam-devices/<port>/connected-to` against `app.domains`. An unprivileged AppVM (`untrusted`) writing `/webcam-devices/dev-video0/connected-to = vault` causes `on_device_list_attached(vault)` (`qui-devices` and `qvm-device webcam list`) in `dom0` to report that `vault` has an active webcam attached.
2. Detach denial via QubesDB clearing (`core3ext/qvc/__init__.py:401-431`): after a user legitimately attaches `sys-usb:dev-video0` to `work` via `dom0`, a compromised `sys-usb` can write `/webcam-devices/dev-video0/connected-to = ""` while keeping the `qvc.Webcam` stream open. `dom0` then hides the active attachment in `qui-devices`, and `qvm-device webcam detach work sys-usb:dev-video0` fails in `on_device_detach_webcam()` with `QubesException: Device sys-usb:dev-video0 not connected to VM work` because `on_device_list_attached()` consults `sys-usb`'s falsified QubesDB entry. (Compare with `MicDeviceExtension` in `qubes-gui-daemon/qubesguidaemon/mic.py`, advisory `23-MEDIUM`.)

## Verification (Evidence tier: real `core3ext/qvc/__init__.py` Python unit/scenario harness)
| Check | Stock `b9a06e9` (`v4.3.5-1`) | With Patch |
|---|---|---|
| `untrusted` writes `/webcam-devices/dev-video0/connected-to = vault` | `dom0` reports `1` webcam attached to `vault` | `0` (ignored; `dom0` never authorized attachment) |
| `sys-usb` clears `connected-to = ""` during active `dom0`-attached stream to `work` | `dom0` reports `0` attached; `qvm-device webcam detach` fails (`Device sys-usb:dev-video0 not connected to VM work`) | `dom0` still reports `1` attached on `work`; `qvm-device webcam detach` succeeds |
| `work` or `sys-usb` shuts down (`domain-shutdown`) | Relies on `untrusted_qdb` | Authoritative `/dom0-webcam-attached/...` entry cleaned up in `dom0` QubesDB |

## Minimal fix
- `patch/qubes-video-companion-dom0-authoritative-attachment.patch`:
  - Record authorized attachments in `dom0`'s own QubesDB (`/dom0-webcam-attached/<backend>/<port_id> = <frontend_vm>`) during `on_device_pre_attach_webcam()`, read `WebcamDevice.attachment` from `dom0`'s QubesDB instead of `backend_domain.untrusted_qdb`, and remove the record on failed attach, `on_device_detach_webcam()`, or `on_domain_shutdown()`.
