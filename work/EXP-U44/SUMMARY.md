# EXP-U44: End-to-End Audit of the Qubes OS CTAP and U2F Proxy

We tested `qubes-app-u2f` (`c3e581b`, shipped RPM `qubes-ctap-2.0.8-1.fc44.noarch`) end to end on bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, `KSM=0`, kernel `6.18.66-2.qubes.fc41.x86_64`, `python3-fido2-2.2.1-1.fc44`, `fido2-tools-1.16.0-5.fc44`, `qubes-desktop-linux-manager-4.3.26-1.fc41`) using a full-crypto software CTAP2.1 and CTAP1/U2F security key over Linux `/dev/uhid`.

Key-handle scoping and the post-QSB-120 command-type checks held across two allowed qubes and an unpermitted qube. Finding 04 from `audit/tcb/historical-qsb-gap-components.md` is confirmed live: a permitted qube can silently set a PIN on an un-PINned key, change a PIN, and burn all 8 PIN retries to permanent `CTAP2_ERR_PIN_BLOCKED` (`0x32`) without user touch, and sending 64 MiB on `ctap.GetInfo` stdin spikes `qctap-get-info` RSS in the USB qube to `363,116 kB` (`355 MiB`, a 5.5x amplification). We also found four new live bugs not covered by any open upstream PR (`_modify_info()` wire leak and `KeyError: 6`, uncaught `CtapError` HID hangs, `U2F_REGISTER` rejecting `p1=0x00`, and malformed `allow_list` crashes), a two-token thread hang in `mux.py` that leaks an orphan credential onto the second key, and a blanket `ctap.ClientPin *` rule added in `qubes-desktop-linux-manager` `main` (`a8d226d`).

No `JUDGE-QUEUE` manifests were queued. Upstream `QubesOS/qubes-app-u2f#44` already covers `ctap.ClientPin` subcommand splitting for `QubesOS/qubes-issues#11131` (duplicate of https://github.com/QubesOS/qubes-app-u2f/pull/44), open PRs `#42`, `#43`, and `#45` already cover `#10981`, `#11162`, `#11208`, and `#11302`, and non-security submissions are paused under the 14 Dec decision. All findings, runnable PoCs, verified patches, and bare-metal traces are recorded below and packaged under `proof-for-publish/QubesOS__qubes-app-u2f__exp-u44/`.

## Environment and Host Choice

`aws3`, `aws4`, and `e2e1` all returned `CAPACITY WAIT` (`private_labs` full). Per the capacity rule, the end-to-end runs executed on idle bare-metal Qubes OS 4.3.2 (`perf3bm`, boot ID `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, `Xen 4.19.6`, `KSM=0`) using throwaway AppVMs cloned from `fedora-44-xfce` (`e2e-exp-u44-usb`, `e2e-exp-u44-a`, `e2e-exp-u44-b`, `e2e-exp-u44-deny`) and the official Fedora 44 RPMs (`qubes-ctap-2.0.8-1.fc44.noarch`, `python3-fido2-2.2.1-1.fc44.noarch`, `fido2-tools-1.16.0-5.fc44.x86_64`). QEMU 8.2.2 on the KVM hosts lacks `u2f-emulated` and `canokey`, so the emulated authenticator runs via Linux `/dev/uhid` inside the USB qube (`swtoken.py`, real P-256 ECDSA/ECDH, AES-256-CBC, HMAC-SHA-256, CTAP1/U2F and CTAP2.1 PIN protocols 1 and 2). All throwaway qubes and policy files were destroyed after testing.

## Ranked Findings

| ID | Severity & Scope | Component & Version | Boundary / Precondition | Evidence Tier | Live Result | Upstream / Duplicate Status |
|---|---|---|---|---|---|---|
| `finding-01` | Medium (opt-in external token lockout + USB qube RAM DoS; non-QSB) | `qubes-app-u2f` `c3e581b` (`qubes-ctap-2.0.8-1.fc44`) | Permitted client qube -> USB qube (`root`) -> FIDO2 token; requires `ctap.ClientPin` allow (not default on 4.3.2 Global Config `4.3.26`, enabled by manual policy or `qubes-desktop-linux-manager` `main` `a8d226d`) | Live bare-metal Qubes 4.3.2 (`KSM=0`), three-arm RPM proof + WebAuthn `Fido2Server` + `91/91` pytest | Confirmed live: `setPIN` (`0x03`) set attacker PIN with zero touch (`clientPin: False -> True`, victim gets `0x36 PIN_REQUIRED`), `changePIN` (`0x04`) succeeded, 8 wrong PINs hit permanent `0x32 PIN_BLOCKED`, 0-byte stdin crashed all 4 services (`rc=1`), 64 MiB stdin spiked `qctap-get-info` `VmHWM` to `363,116 kB` (`355 MiB`). Patched RPM refused all disallowed subcommands (`0x01`, 0 token ops), dropped `VmHWM` 10x to `36,348 kB`, passed full PIN WebAuthn `Fido2Server` register/login, and reverted cleanly on stock RPM. | ClientPIN subcommand filtering is a **duplicate of** https://github.com/QubesOS/qubes-app-u2f/pull/44 (`QubesOS/qubes-issues#11131`, labeled `P: minor`, `security` removed by maintainers). Unbounded stdin read is DoS-only (`tracker-only`, non-security under Qubes threat model). |
| `finding-02` | Low (functional / reliability, 4 bugs not in open PRs) | `qubes-app-u2f` `c3e581b` (`qubes-ctap-2.0.8-1.fc44`) | Client proxy (`qctap-proxy`) and USB qube parser (`protocol.py`) | Live bare-metal Qubes 4.3.2 (`KSM=0`), before/after RPM proof + `78/78` pytest | Confirmed live: (a) `_modify_info()` leaves `_raw_ok` intact so `pinUvAuthProtocols` (`0x06`) still leaks on the wire when `ctap.ClientPin` is denied, and crashes with `KeyError: 6` if `0x06` is absent; (b) `hidemu.py` catches only `ApduError`, so invalid CTAP2 requests raise uncaught `CtapError` and hang the HID client forever; (c) `ctap1.Register.verify_p1` rejects spec `p1=0x00` (`APDU 0x6A80`); (d) malformed `GetAssertion.allow_list` (`[{}]`, `[{"id": 123}]`) crashes `qctap-get-assertion` with `KeyError`/`TypeError`. All 4 fixed and verified live. | `tracker-only` (new bugs, non-security; non-security submissions paused 14 Dec). |
| `finding-03` | Low-Medium (cross-repo policy interaction + typo) | `qubes-desktop-linux-manager` `main` `364dc8a` (commit `a8d226d`; not yet in shipped `4.3.26`) | `dom0` Global Config `50-config-u2f.policy` generation (`usb_devices.py`) | Source review + live policy check against `qubes-desktop-linux-manager-4.3.26` | `a8d226d` emits `ctap.ClientPin * <vm> <sys-usb> allow` for every U2F-enabled qube without denying `+set-pin` or `+change-pin`, so even after `qubes-app-u2f#44` merges, Global Config will still grant PIN management to every U2F qube. Also `deny_all_policy` has a typo (`policy.RegisterArgument +u2f.Register` instead of `+u2f.Authenticate`) and `ConflictFileHandler` omits `ctap.GetInfo`/`ctap.ClientPin`. | `tracker-only` (relates to `QubesOS/qubes-issues#11131` / `qubes-app-u2f#44`, not yet shipped in 4.3.2). |
| `finding-04` | Low (reliability with 2 keys attached) | `qubes-app-u2f` `c3e581b` (`qubes-ctap-2.0.8-1.fc44`) | USB qube `mux.py` with two FIDO tokens attached simultaneously | Live bare-metal Qubes 4.3.2 (`KSM=0`) | Confirmed live: with Token 1 instant and Token 2 delayed 6 s, `u2f.Register` blocked `6.23 s` waiting for `asyncio.run()` executor shutdown after Token 1 already succeeded in `0.002 s`, and never sent `CTAPHID_CANCEL`, causing Token 2 to create an unregistered orphan credential (`8ce21af8203e47b78255aed5e38a50c4`). | `tracker-only` (functional reliability bug, non-security). |

## Clean Surfaces Verified Live

All isolation boundaries tested cleanly on bare-metal Qubes OS 4.3.2 (details in `covered-clean.md`):

- Unpermitted qube (`e2e-exp-u44-deny`) was refused on all four qrexec services (`rc=126`, `Request refused`) and over `/dev/hidraw0` (`0x6985`), with `0` operations reaching the token (`TOKEN_OPS_BEFORE_DENY=21`, `AFTER=21`).
- Cross-qube key-handle scoping (`e2e-exp-u44-a` vs `e2e-exp-u44-b`) held for both CTAP1/U2F and CTAP2: `60-registered-arguments.policy` bound each credential hash to its registering qube only, direct cross-qube calls returned `rc=126`, `allow_list=[CRED_B]` via `+CRED_A` returned `0x01`, `allow_list=[CRED_B, CRED_A]` was trimmed in `sys-usb` so only `CRED_A` reached the token, and U2F `KH_B` via `+KH_A` returned `0x6985`.
- Cross-service command confusion (sending `GetAssertion`, `MakeCredential`, `ClientPIN`, `Reset` `0x07`, `CredentialManagement` `0x0a`, `Config` `0x0d`, or discoverable `allow_list=None` to mismatched services) was rejected before reaching the token (`0x01`, `0x6a80`, or `rc=126`).
- `QubesOS/qubes-python-fido2` (`66d505e`, `1.2.0-1`) contains Debian packaging only with upstream GPG tarball verification and no Qubes patches.

## Open `C: CTAP/U2F proxy` Issue Triage

Full per-issue notes are in `triage.md`. Every open issue was checked against upstream PRs and reproduced live on bare-metal `perf3bm`:

- `#11302` (Nitrokey 3 U2F check-only): reproduced live (`sw=6985` on `p1=0x07`); **skip**, duplicate of open PR `QubesOS/qubes-app-u2f#45`.
- `#11208` (Chromium ClientPIN keys 9/10 dropped): reproduced live (`0x14 MISSING_PARAMETER`); **skip**, duplicate of open PRs `QubesOS/qubes-app-u2f#42` and `#43`.
- `#11162` (`MakeCredential` without `rp.name`): reproduced live (and found uncaught `CtapError` hang); **skip**, duplicate of open PRs `QubesOS/qubes-app-u2f#42` and `#43`.
- `#11131` (split `ctap.ClientPin` actions): reproduced live; **skip**, duplicate of open PR `QubesOS/qubes-app-u2f#44`.
- `#10981` (`CTAPHID_CBOR` answered on `CTAPHID_MSG`): reproduced live (`RAW_CMD_0x83`, strict `python-fido2` raises `0x01`); **skip**, assigned + open PRs `#42` and `#43`.
- `#9001` (`libfido2` / `fido2-token -L` misses proxy due to `BUS.BLUETOOTH`): reproduced live (`[]` with `BUS.BLUETOOTH`, detected immediately with `--hid-bus USB`); **skip**, non-security bug (submissions paused 14 Dec) and requires legacy `hidapi` verification plus `#10981`.
- `#8847` (`ctap.ClientPin` called 4 times): **skip**, assigned and expected protocol sequence (`_pin_allowed` probe + `getPinRetries` + `getKeyAgreement` + `getPinToken`).

## Artifacts in This Lane Directory

- `SUMMARY.md`, `findings.json`, `covered-clean.md`, `triage.md`, `STATUS`
- `finding-01/{report.md,poc/,patch/finding-01-clientpin-allowlist-stdin-cap.patch}`
- `finding-02/{report.md,poc/,patch/finding-02-proxy-modify-info-and-error-handling.patch}`
- `finding-03/{report.md,poc/}`
- `finding-04/{report.md,poc/}`
- `logs/` (all 10 verbatim bare-metal `perf3bm` traces)
- `proof-for-publish/QubesOS__qubes-app-u2f__exp-u44/` (tracker-ready proof folder for publication by the orchestrator)
