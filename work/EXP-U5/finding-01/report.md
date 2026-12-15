# Finding 01: Changing a running qube's `netvm` clears dom0's microphone attachment state while the qube keeps recording

In shipped Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41` + `qubes-gui-dom0-4.3.20-1.fc41`), changing a running qube's `netvm` (or `default_netvm`) deletes `/audio-input-config/<qube>` in dom0 QubesDB. After the change, `qvm-device mic list` and the desktop Devices tray widget report the microphone as detached and `qvm-device mic detach` fails with `mic device mic not attached`, while `pacat-simple-vchan` keeps its PipeWire record stream open and continues streaming live audio into the qube.

## Affected components and versions

- `qubes-gui-dom0-4.3.20-1.fc41` / `qubes-gui-daemon` (`release4.3` `0542143` and `main` `4d8c2519ec`, `qubesguidaemon/mic.py`)
- `qubes-core-dom0-4.3.53-1.fc41` (`qubes/vm/mix/net.py` `on_property_set_netvm()`, `qubes/vm/qubesvm.py` `create_qdb_entries()`)
- `qubes-audio-daemon-4.3.20-1.fc41` (`pulse/pacat-simple-vchan.c`)
- Configuration: default (`audiovm = dom0`)

## Root cause

1. In shipped `qubes-core-dom0-4.3.53`, `NetVMMixin.on_property_set_netvm()` (`qubes/vm/mix/net.py:651`) calls `self.create_qdb_entries()` whenever a running qube's `netvm` changes.
2. `QubesVM.create_qdb_entries()` (`qubes/vm/qubesvm.py:2856`) ends with `self.fire_event("domain-qdb-create")`.
3. `MicDeviceExtension.on_domain_qdb_create()` (`qubesguidaemon/mic.py`, `release4.3` line 235 / `main` line 285) assumes `domain-qdb-create` only fires when a qube starts and removes `/audio-input-config/<qube>`, `/audio-input/<qube>`, and `/audio-input-request/<qube>` from the AudioVM's QubesDB.
4. `MicDeviceExtension.on_device_list_attached_mic()` reads `/audio-input-config/<qube>` when `audiovm` is `dom0`, so dom0 immediately reports the microphone detached, and `on_device_pre_detach_mic()` refuses `qvm-device mic detach` because no attachment is listed.
5. In `pacat-simple-vchan` (`pulse/pacat-simple-vchan.c:910-970`), `is_rec_allowed_from_qdb()` returns `-ENOENT` when `/audio-input-config/<qube>` disappears, and `control_socket_callback()` ignores negative return values (`if (new_rec_allowed >= 0)`), keeping `u->rec_allowed = 1` and the PipeWire capture stream active.

With an opt-in separate `sys-audio` AudioVM, `on_device_list_attached_mic()` checks `self.attached_vms` in memory rather than dom0 QubesDB, so the UI detachment desync affects the default `audiovm = dom0` setup.

## Threat-model placement and severity

- Trigger: a normal user/admin action in dom0 (switching a running qube's `netvm` between `sys-firewall`, a VPN ProxyVM, `sys-whonix`, or `none` during or after a call). A qube cannot trigger `domain-qdb-create` on itself.
- Impact: silent microphone state desynchronization across the dom0 device boundary; a compromised qube that had the microphone attached retains live audio capture while the desktop tray indicator shows no microphone attached and normal revocation (`qvm-device mic detach` / tray detach) fails.
- Severity: **MEDIUM** functional/privacy bug (`[bug:mid]`, outside the QSB bar because triggering requires a dom0 `netvm` change after a prior mic attach).

## Upstream status check (12 Dec 2026)

- Upstream `QubesOS/qubes-core-admin` merged `8590cb585b` on `main` (2026-11-17) and cherry-picked `ee08419b7d` onto `release4.3` on **2026-12-12 11:09 UTC** (`"vm: update only network QDB entries on netvm change"`, for `qubes-issues#9892` keyboard layout reset, queued for `4.3.54`, not yet shipped in stable R4.3.2 `4.3.53-1.fc41`). That change stops `on_property_set_netvm()` from calling `create_qdb_entries()`.
- However, `qubesguidaemon/mic.py` on **both `release4.3` (`0542143`) and `main` (`4d8c2519ec`)** still hooks `domain-qdb-create` rather than `domain-spawn`, so any call to `create_qdb_entries()` on a running qube still wipes `/audio-input-config/<qube>`. Moving stale-entry cleanup in `mic.py` to `domain-spawn` fixes the lifecycle hook directly in `qubes-gui-daemon`.

## Verification (live bare-metal Qubes OS 4.3.2 + unit tests)

Live runs executed on bare-metal Qubes OS 4.3.2 (`KSM=0`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-gui-daemon-4.3.20-1.fc41`, `qubes-audio-daemon-4.3.20-1.fc41`, `pipewire-pulseaudio-1.2.8-1.fc41`) using throwaway `fedora-44-xfce` qubes and a 440 Hz tone on dom0's default PipeWire monitor source (`poc/f1-poc-stock.log`, `poc/f1-poc-fixed.log`, `poc/f1-poc-upstream.log`):

| Step | Stock R4.3.2 (`4.3.53` + `4.3.20`) | With `mic.py` fix (`domain-spawn`) | With `core-admin` `ee08419b7d` |
|---|---|---|---|
| 1. Before mic attach | Detached; `0` non-zero frames | Detached; `0` non-zero frames | Detached; `0` non-zero frames |
| 2. After `qvm-device mic attach` | Attached (`/audio-input-config=1`); `132,354` frames (~447 Hz) | Attached (`/audio-input-config=1`); `121,965` frames (~444 Hz) | Attached (`/audio-input-config=1`); `122,440` frames (~444 Hz) |
| 3. Change running qube's `netvm` | **Shown as NOT attached** (`config` missing); qube still captures **`96,355` frames (~448 Hz)** | **Stays attached** (`/audio-input-config=1`); captures `107,694` frames (~441 Hz) | **Stays attached** (`/audio-input-config=1`); captures `105,332` frames (~444 Hz) |
| 4. Run `qvm-device mic detach` | **Fails (`exit 1`, `not attached`)**; qube still captures **`85,819` frames** | **Succeeds (`exit 0`, `/audio-input-config=0`)**; **`0` frames** | **Succeeds (`exit 0`, `/audio-input-config=0`)**; **`0` frames** |
| 5. Check 15–60 s later | Still capturing (**`87,230` frames** at +60 s) | **`0` frames** | **`0` frames** |
| 6. Regression: `qvm-kill` with mic attached, then `qvm-start` | Stale entry cleared at start; `0` frames | Stale entry cleared on `domain-spawn`; `0` frames | Stale entry cleared at start; `0` frames |

Unit tests (`poc/unit-test-before-after.log`, `qubesguidaemon.tests.test_mic`):
- Unpatched `origin/main`: `FAILED (failures=1, errors=2)` across `TestStaleEntries`.
- Patched `main` (`patch/qubes-gui-daemon-mic-netvm-main.patch`): `Ran 12 tests in 0.003s — OK`.
- Both `patch/qubes-gui-daemon-mic-netvm-main.patch` and `patch/qubes-gui-daemon-mic-netvm-release4.3.patch` apply cleanly with `git apply --check`.

## Duplicate check

- Tracker advisories `01..65`: Advisory 05 (`qubes-issues#11368` / `qubes-gui-daemon#198`) covers `pacat-simple-vchan` vchan backpressure blocking QubesDB watch reads on detach; Advisory 23 (`H03-04`) covers untrusted `sys-audio` QubesDB forging `1` on `audiovm` migration. Neither covers `on_domain_qdb_create` or `netvm` changes.
- Upstream: `qubes-issues#9892` (`core-admin` `ee08419b7d`) was filed and fixed for keyboard-layout resets without noting the microphone attachment revocation bug or changing `qubesguidaemon/mic.py`.
