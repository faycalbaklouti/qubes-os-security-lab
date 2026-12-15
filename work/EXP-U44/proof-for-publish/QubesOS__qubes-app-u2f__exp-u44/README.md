# End-to-End Audit Proof: `QubesOS/qubes-app-u2f` (`c3e581b`, `qubes-ctap-2.0.8-1.fc44`)

## Environment

- **Host:** Bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, `KSM=0` in dom0).
- **VM kernel:** `6.18.66-2.qubes.fc41.x86_64`.
- **Packages:** `qubes-ctap-2.0.8-1.fc44.noarch` (`QubesOS/qubes-app-u2f` `c3e581b`), `python3-fido2-2.2.1-1.fc44.noarch`, `fido2-tools-1.16.0-5.fc44.x86_64`, `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`, `Python 3.14.10`, `pytest-8.4.2`.
- **Emulated token:** Software CTAP2.1 + CTAP1/U2F authenticator over Linux `/dev/uhid` (`swtoken.py`) running inside the USB qube (`usb-qube`). Throwaway qube names from the shared bare-metal host are mapped to role names (`usb-qube`, `work-a`, `work-b`, `unpermitted`) in the scrubbed traces below.

## Summary of Live Results

| Test Area | Baseline (`qubes-ctap-2.0.8-1.fc44`) | After Patched RPM | Reverted (`qubes-ctap-2.0.8-1.fc44`, `rpm -V` clean) |
|---|---|---|---|
| Unpermitted qube (`unpermitted`) | Denied on all 4 RPCs (`rc=126`) and HID (`0x6985`); `0` token ops | Same (clean) | Same |
| Cross-qube key-handle scoping (`work-a` vs `work-b`) | Enforced: `60-registered-arguments.policy` isolates creds; QSB-120 `allow_list=[CRED_B, CRED_A]` trimmed strictly to `[CRED_A]` | Same (clean) | Same |
| `ctap.ClientPin` `setPIN` (`0x03`) / `changePIN` (`0x04`) | Succeeded silently without touch (`clientPin: False -> True`, victim gets `0x36`); 8 wrong PINs hit permanent `0x32 PIN_BLOCKED` | Refused with `0x01` (`INVALID_COMMAND`), `0` token ops (`finding-01` patch; note upstream duplicate `QubesOS/qubes-app-u2f#44`) | Reverted to `0x00` success |
| `sys-usb` empty / `64 MiB` oversized `stdin` | 0-byte crashes all 4 services (`rc=1`); `64 MiB` spikes `qctap-get-info` `VmHWM` to `363,116 kB` (`355 MiB`) | 0-byte returns `6a80` (`rc=0`); `64 MiB` stops at `7610 B` (`early_pipe=True`, `VmHWM=36,348 kB`) | Reverted to `rc=1` crash |
| Normal use: WebAuthn `Fido2Server` HTTP server + PIN `123456` | N/A | Full PIN-verified `register_complete()` (`flags=0x45`), `authenticate_complete()`, legacy U2F register+auth, and cross-qube denial all passed | N/A |
| `_modify_info()` with `ctap.ClientPin` denied | Wire reply keeps `pinUvAuthProtocols` (`[2, 1]`); token without `0x06` crashes `qctap-proxy` with `KeyError: 6` | Strips `0x06` on the wire; handles missing `0x06` cleanly (`finding-02` patch) | Reverted |
| Invalid CTAP2 (`0x07`) via HID & U2F `Register p1=0x00` & malformed `allow_list` | HID hangs (`NO_REPLY_TIMEOUT`, uncaught `CtapError`); `Register p1=0x00` fails `0x6A80`; malformed `allow_list` crashes `rc=1` | Returns `0x90`/`0x01` immediately; `Ctap1.register()` (`p1=0x00`) succeeds; malformed `allow_list` returns `0x01` cleanly | Reverted |
| Two tokens simultaneously (`mux.py`) | Hangs `6.23 s` waiting on slow second token and leaks unregistered orphan credential | Tracked in `finding-04` (unpatched) | N/A |

## Untested Scope

- Real browser GUI flows (Chromium/Firefox) were not run on X11; CTAP2 browser framing defects (`#10981`, `#11162`, `#11208`, `#11302`) and WebAuthn server registration/login were exercised directly over `/dev/hidraw0`, qrexec, and `fido2.server.Fido2Server`.
- Hardware-specific quirks beyond Nitrokey 3 `p1=0x03` UP-before-key-handle ordering (simulated in `swtoken.py --nitrokey-p1-order`) and physical USB hotplug electrical behavior were not tested on physical USB tokens.

## Files in This Proof Folder

- `patches/finding-01-clientpin-allowlist-stdin-cap.patch`
- `patches/finding-02-proxy-modify-info-and-error-handling.patch`
- `traces/` (scrubbed verbatim bare-metal logs for Tests 1–5, Three-Arm + WebAuthn `Fido2Server`, and `pytest`)
