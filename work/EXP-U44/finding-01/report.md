# Finding 01: Unfiltered `ctap.ClientPin` Subcommands Allow Silent Token PIN Set/Lockout and `sys-usb` Handlers Read Unbounded `stdin`

**Severity & classification:** Medium (opt-in external hardware token takeover/lockout + `sys-usb` root process memory DoS; non-QSB under Qubes OS threat model).
**Upstream / duplicate status:** ClientPIN subcommand filtering is a **duplicate of** open upstream PR `QubesOS/qubes-app-u2f#44` (fixes `QubesOS/qubes-issues#11131`, where maintainers removed the `security` label and rated it `P: minor` as external hardware-key security). Unbounded `stdin` read is DoS-only (`tracker-only`, non-security). No `JUDGE-QUEUE` item was created.

## Summary and Threat Model

A compromised client qube permitted to call `ctap.ClientPin` can silently set an attacker-controlled PIN on an un-PINned FIDO2 security key, change a PIN, or exhaust all 8 PIN retries to permanent lockout (`CTAP2_ERR_PIN_BLOCKED`, `0x32`) with zero physical touch on the key. Separately, any client qube permitted to call any of the four `qubes-app-u2f` RPC services (even read-only `ctap.GetInfo`) can stream arbitrary megabytes into unbounded `sys.stdin.buffer.read()` in the USB qube's `root` handler, amplifying RAM usage by ~5.5x (`64 MiB` input -> `363,116 kB` peak RSS), or trigger an uncaught `IndexError` with 0-byte input.

- **Attacker & control:** Compromised client AppVM sending raw CBOR/bytes over `qrexec-client-vm <usb-qube> ctap.ClientPin` (or `ctap.GetInfo` / `u2f.*`).
- **Boundary crossed:** Client AppVM -> USB qube (`root` qrexec service) -> shared external FIDO2 authenticator.
- **Precondition:** Optional `qubes-ctap` installed and `ctap.ClientPin` allowed for the client qube. Shipped Qubes 4.3.2 Global Config (`qubes-desktop-linux-manager-4.3.26-1.fc41`) does not emit `ctap.ClientPin`, so this requires either a manual policy (per CTAP forum/user setups) or upcoming `qubes-desktop-linux-manager` `main` (`a8d226d`, see `finding-03`).
- **Affected code:** `QubesOS/qubes-app-u2f` `main` at `c3e581b` (`qubes-ctap-2.0.8-1.fc44.noarch`):
  - `qubesctap/sys_usb/qctap_client_pin.py:36-38` (forwards every `ctap2.ClientPIN` subcommand without filtering)
  - `qubesctap/sys_usb/qctap_{client_pin,get_info,make_credential,get_assertion}.py` (unbounded `sys.stdin.buffer.read()`)
  - `qubesctap/protocol.py:168` (`untrusted_data[0]` without empty-input check)

## Live Bare-Metal Proof (Three Arms + WebAuthn Normal Use)

Environment: bare-metal Qubes OS 4.3.2 (`perf3bm`, boot ID `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, `Xen 4.19.6`, `KSM=0`), VM kernel `6.18.66-2.qubes.fc41.x86_64`, `python3-fido2-2.2.1-1.fc44.noarch`, software CTAP2.1+U2F authenticator over `/dev/uhid` (`poc/swtoken.py`). Full logs in `../logs/test4_clientpin_and_modinfo.log`, `../logs/test5c_rss_real64.log`, `../logs/three_arm_and_webauthn.log`, `../logs/three_arm_part2_webauthn_and_f2.log`, `../logs/three_arm_part2c_and_f2.log`, and `../logs/pytest_before_after.log`.

### Three-Arm Results Table

| Scenario | Arm 1 (Before: stock `qubes-ctap-2.0.8-1.fc44`) | Arm 2 (After: patched `qubes-ctap-2.0.8-2.expu44f1.fc44`) | Arm 3 (Reverted: stock `qubes-ctap-2.0.8-1.fc44`, `rpm -V` clean) |
|---|---|---|---|
| `setPIN` (`0x03`) on un-PINned key (zero touch) | `rc=0 status=0x0`; `clientPin: False -> True`; victim qube gets `0x36 PIN_REQUIRED` | `rc=0 status=0x1` (`INVALID_COMMAND`); `pin_set: false`; `0` disallowed token ops | `rc=0 status=0x0` (vulnerable again) |
| `changePIN` (`0x04`) (zero touch) | `rc=0 status=0x0` (PIN overwritten) | `rc=0 status=0x1` (`INVALID_COMMAND`); `0` token ops | `rc=0 status=0x0` (vulnerable again) |
| `sub_cmd=True` and `sub_cmd=0x08` | `True` returned retries (`0x00`); `0x08` reached token | `rc=0 stdout=01`; `0` token ops | reverts |
| 8 wrong PINs across 2 replugs (`0x05`) | `pin_retries` dropped `8 -> 5 -> 2 -> 0` (`0x32 PIN_BLOCKED`); victim with right PIN got `0x32` | Note: wrong-PIN lockout remains inherent when `getPinToken` (`0x05`/`0x09`) is permitted (same limitation noted by marmarek in `#11131` and in PR `#44`) | same |
| Empty 0-byte `stdin` (all 4 services) | `rc=1` uncaught `IndexError` | `rc=0 stdout=6a80` (clean reject, `0` token ops) | `rc=1` uncaught `IndexError` |
| Oversized `64 MiB` `stdin` to `ctap.GetInfo` | `sent_mb=64 early_pipe=False`, `MAX_VMHWM_KB=363116` (`355 MiB`, 5.5x amp) | `sent_mb=1 early_pipe=True stdout=6a80`, `MAX_VMHWM_KB=36348` (`35.5 MiB`, 10x drop) | reverts |
| Unit tests (`pytest` on Fedora 44 `python3-fido2-2.2.1`) | Fails on untouched `c3e581b` | `18/18` new tests pass; `91/91` full suite passes | N/A |

### Must-Keep-Working Regression List (Verified in Arm 2)

1. `ctap.GetInfo` returns device info (`versions=['U2F_V2', 'FIDO_2_0', 'FIDO_2_1']`, `clientPin=True`) — **PASS**.
2. `ctap.ClientPin` `getPinRetries` (`0x01`) returns `{3: 8, 4: False}` — **PASS**.
3. `ctap.ClientPin` `getKeyAgreement` (`0x02`) + `getPinToken` (`0x05`) with valid PIN `123456` returns 32-byte PIN token — **PASS**.
4. Full WebAuthn Relying Party HTTP server (`fido2.server.Fido2Server` with `UserVerificationRequirement.REQUIRED`) registration (`u2f.Register` -> `policy.RegisterArgument` -> `register_complete()`, `flags=0x45` UP+UV+AT) — **PASS**.
5. Full WebAuthn login (`u2f.Authenticate+<hash>` -> `authenticate_complete()`, `uv=True, up=True`) — **PASS**.
6. Legacy CTAP1/U2F registration and authentication through `/dev/hidraw0` (`RegistrationData.verify()` + `SignatureData.verify()`, `counter=1`) — **PASS**.
7. Cross-qube key-handle isolation (`e2e-exp-u44-b` calling `u2f.Authenticate+<cred_a_hash>` returns `rc=126`, `Request refused`) — **PASS**.

## Minimal Fix

`patch/finding-01-clientpin-allowlist-stdin-cap.patch` (7 files changed, `+130/-7` including 18 new unit tests):
- `qubesctap/sys_usb/qctap_client_pin.py`: enforces `ALLOWED_CLIENT_PIN_SUBCMDS = frozenset({0x01, 0x02, 0x05, 0x06, 0x07, 0x09})`, rejecting `0x03` (`setPIN`), `0x04` (`changePIN`), `bool`, and unknown subcommands with `CtapError.ERR.INVALID_COMMAND` before calling `mux()`.
- `qubesctap/sys_usb/__init__.py`: adds `read_qrexec_request()` bounded at `const.MAX_MSG_SIZE + 1` (`7610` bytes), returning `b''` on overflow; used by all four `sys_usb` RPC handlers.
- `qubesctap/protocol.py`: returns `InvalidRequest(APDU.WRONG_DATA)` on empty input instead of raising `IndexError`.
