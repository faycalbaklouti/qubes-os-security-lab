# QSB-DRAFT-03: Out-of-bounds heap read in qubes-u2f-proxy and ctap2-disable policy bypass

- **Date:** 2026-11-29
- **Components:**
  - `QubesOS/qubes-app-u2f` (base `c3e581b`, fixed in `6199b24`)
  - `QubesOS/qubes-app-linux-usb-proxy` (base `e15ab90`, fixed in `01acd24`)
- **Severity:** **MEDIUM** (heap OOB read & admin security policy bypass)
- **Audit Report:** [audit/phase2/usb-u2f.md](../../audit/phase2/usb-u2f.md)
- **Verified Patches & Evidence:**
  - [patches/qubes-app-u2f.patch](../../patches/qubes-app-u2f.patch)
  - [patches/qubes-app-linux-usb-proxy.patch](../../patches/qubes-app-linux-usb-proxy.patch)
  - [patches/u2f-usb-evidence.md](../../patches/u2f-usb-evidence.md)

## Summary

1. **Out-of-bounds heap read on short UHID output reports (`qubesctap/client/hidemu.py:178-180`) — MEDIUM (CWE-125):**
   `CTAPHIDPacket.from_address(ctypes.addressof(event.output.data) + event.output.size - const.HID_FRAME_SIZE)` does not check `HID_FRAME_SIZE <= event.output.size <= UHID_DATA_MAX`. Writing a report shorter than 64 bytes to the `/dev/hidraw*` node (group-writable `0660 qubes` per `60-qctap-hidraw.rules`) computes an address up to 56 bytes *before* the ctypes buffer, reading adjacent process heap memory into CTAPHID packet reassembly and `PING` echoes.
2. **`ctap2-disable` ignored when `ctap1-disable` is also present (`qubesctap/protocol.py:157-163`) — MEDIUM:**
   An `elif` connects the `CTAP1_DISABLE_PATHS` and `CTAP2_DISABLE_PATHS` checks. When an administrator creates both `/etc/qubes/ctap1-disable` and `/etc/qubes/ctap2-disable` to disable all CTAP protocols, only CTAP1 is added to `disable_protocols` and all CTAP2 requests remain allowed.
3. **CTAPHID channel wedge & unbounded channel allocation (`qubesctap/client/hidemu.py:80-107, 300`) — LOW:**
   `bcnt == 0` or `bcnt > MAX_MSG_SIZE` wedges the channel permanently in `CHANNEL_BUSY`, and `create_new_channel()` never evicts idle/old channels.
4. **Unhandled malformed sys-usb/qrexec frames (`qubesctap/protocol.py:168, 302-306`, `ctap1.py:55`) — LOW:**
   Empty requests raise `IndexError`, 1-byte APDU replies raise `struct.error`, and non-UTF-8 APDU error payloads raise `UnicodeDecodeError`, bypassing `ApduError` handlers and hanging browser auth flows.
5. **USB device name overwritten by serial & masked detach exit status (`qubesusbproxy/core3ext.py:311-312`, `qubes.USBDetach:61-64`, `src/usb-import:87-107`) — LOW:**
   Copy-paste bug `self._name = result["serial"] = ...` replaces device names with serial numbers in dom0 device listings/UI and defeats caching; `if ! var=$(grep ...); then status=$?` always exits 0 on lookup errors.

## Real-Life Impact

- **Information leak & DoS in U2F proxy (`qubes-app-u2f`):** Any unprivileged process in an AppVM with `/dev/hidraw*` access can trigger out-of-bounds reads of up to 56 bytes of `qctap-proxy` heap memory per report (and echo heap bytes back via CTAPHID `PING`), or wedge/exhaust the U2F daemon across browser tabs.
- **Security hardening policy silently fails open (`qubes-app-u2f`):** An administrator locking down `sys-usb` by creating both `ctap1-disable` and `ctap2-disable` leaves CTAP2/FIDO2 completely active across all four `sys-usb` qrexec services.
- **Device identity confusion (`qubes-app-linux-usb-proxy`):** Users attaching USB devices via dom0 UI/CLI see the raw serial string in place of the device name, increasing the chance of attaching the wrong physical USB device to a sensitive qube.

## Affected Systems

All Qubes OS R4.2 and R4.3 systems using `qubes-u2f` (`<= c3e581b`) or `qubes-usb-proxy` (`<= e15ab90`).

## Patching & Verification

- `qubes-app-u2f` (`6199b24`): bounded `from_buffer_copy()` with explicit `HID_FRAME_SIZE..UHID_DATA_MAX` check; `elif` -> `if` for `CTAP2_DISABLE_PATHS`; bounded channel table (`MAX_CHANNELS=128`), `bcnt` validation, `sync()` on error, and safe APDU/UTF-8 handling. Verified: 14 pre-fix failures -> **92/92 pytest passed**.
- `qubes-app-linux-usb-proxy` (`01acd24`): fixed `self._serial` assignment and POSIX shell exit-status propagation. Verified: `sh -n` clean + **18/18 unit tests (`TC_30`, `TC_40`) passed**.
