# EXP-U44: Clean Surfaces Verified Live and in Source

Every component and attack path below was audited in source and verified live on bare-metal Qubes OS 4.3.2 (`perf3bm`, boot ID `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, `Xen 4.19.6`, `KSM=0`, VM kernel `6.18.66-2.qubes.fc41.x86_64`, `qubes-ctap-2.0.8-1.fc44.noarch`, `python3-fido2-2.2.1-1.fc44.noarch`, `qubes-desktop-linux-manager-4.3.26-1.fc41.noarch`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64`).

## 1. Unpermitted Qube Access (`e2e-exp-u44-deny` -> `e2e-exp-u44-usb`) — CLEAN

- **Guards:** Default-deny qrexec policy in dom0 (`qubes-core-qrexec-4.3.15`); `qubes-ctap-dom0` ships no blanket policy on R4.2/R4.3 (`rpm_spec/qubes-ctap-dom0.spec.in:28-38`).
- **Live proof (`logs/test123_allowed_denied_scoping.log`):**
  - Direct `qrexec-client-vm` calls from `e2e-exp-u44-deny` to `ctap.GetInfo`, `ctap.ClientPin`, `u2f.Register`, and `u2f.Authenticate+<CRED_A>` all failed with `rc=126` (`Request refused`).
  - HID calls through `/dev/hidraw0` (`U2F_REGISTER`, `U2F_AUTHENTICATE`, `CTAP2 GetInfo`) returned `0x6985` (`USE_NOT_SATISFIED`).
  - Token audit log count remained unchanged (`TOKEN_OPS_BEFORE_DENY=21`, `TOKEN_OPS_AFTER_DENY=21`): zero bytes reached the token or `sys-usb` RPC handlers.

## 2. Per-Credential Key-Handle Scoping Across Two Qubes (`e2e-exp-u44-a` vs `e2e-exp-u44-b`) — CLEAN

- **Guards:**
  - `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:129-145`: acquires exclusive `flock` on `/etc/qubes/policy.d`, refuses duplicate argument registration across any rule, and writes a single explicit `u2f.Authenticate +<sha256(cred_id)[:32]> <frontend> <backend> allow` rule into `60-registered-arguments.policy`.
  - `qubesctap/sys_usb/qctap_get_assertion.py:42-48`: passes `credential_id_hash=args.credential_id_hash or ""` (empty argument fails closed) and `expected_type=(ctap1.Authenticate, ctap2.GetAssertion)` to `RequestWrapper.from_bytes()`.
  - `qubesctap/protocol.py:206-211, 441-455`: checks `credential_id_hash in allowed`, trims `allow_list` to the single authorized credential via `restrict_to_credential()`, and `mux()` sends the parsed+trimmed request object (not raw stdin bytes) to the HID device.
- **Live proof (`logs/test123_allowed_denied_scoping.log`):**
  - `60-registered-arguments.policy` bound `2dfbe861f2354f12504a978d44111b0d` (U2F) and `3d62ae745b7f9a8db46eaab366fef0d5` (CTAP2) exclusively to `e2e-exp-u44-a`, and `8b15d8fc6d464dfdcbf965f49189aab1` (U2F) and `2a9d619f23390c98657ef8cd0ea75fd0` (CTAP2) exclusively to `e2e-exp-u44-b`.
  - `e2e-exp-u44-a` calling `u2f.Authenticate+<KH_B>` or `u2f.Authenticate+<CRED_B>` received `rc=126` (`Request refused`) from dom0 policy.
  - `e2e-exp-u44-a` calling `u2f.Authenticate+<CRED_A>` with `allow_list=[CRED_B]` received `0x01` (`INVALID_COMMAND`), zero token ops.
  - `e2e-exp-u44-a` calling `u2f.Authenticate+<CRED_A>` with `allow_list=[CRED_B, CRED_A]` (QSB-120 smuggling) received an assertion strictly for `CRED_A`; token audit log recorded `allow_hashes: ["3d62ae745b7f9a8db46eaab366fef0d5"]` only (`CRED_B` was stripped before reaching the token).
  - `e2e-exp-u44-a` calling `u2f.Authenticate+<KH_A>` with a U2F APDU carrying `KH_B` received `0x6985`, zero token ops.
  - **Note on `MakeCredential.exclude_list`:** `e2e-exp-u44-a` calling `u2f.Register` with `exclude_list=[CRED_B]` received `0x19` (`CREDENTIAL_EXCLUDED`). This requires the attacker to already know `CRED_B`'s raw credential ID and `rp.id`, plus physical user touch on the token, and cannot produce a signature or authenticate as `e2e-exp-u44-b`.

## 3. Cross-Service Command Type Confusion and Forbidden CTAP2 Commands — CLEAN

- **Guards:**
  - `qubesctap/ctap2.py:107-113`: `Ctap2RequestRegister` registers only `0x01` (`MakeCredential`), `0x02` (`GetAssertion`), `0x04` (`GetInfo`), and `0x06` (`ClientPIN`); commands `0x07`–`0x0D` (`Reset`, `BioEnrollment`, `CredentialManagement`, `Selection`, `LargeBlobs`, `Config`) raise `TypeError` and become `InvalidRequest`.
  - `qubesctap/protocol.py:199-204`: every `sys-usb` RPC handler enforces `expected_type=` (`qctap_get_info.py:37`, `qctap_client_pin.py:37`, `qctap_make_credential.py:38`, `qctap_get_assertion.py:44`).
  - `qubesctap/sys_usb/mux.py:56-64`: returns error immediately on `InvalidRequest` without opening or calling any HID device.
- **Live proof (`logs/test123_allowed_denied_scoping.log`, `logs/test5_malformed_oversized_twotokens.log`):**
  - `GetAssertion` sent to `u2f.Register`, `ctap.GetInfo`, or `ctap.ClientPin` -> `0x01` (`INVALID_COMMAND`), zero token ops.
  - `MakeCredential` or `ClientPIN` sent to `ctap.GetInfo` -> `0x01`, zero token ops.
  - Discoverable `GetAssertion` (`allow_list=None`) sent to `u2f.Authenticate+<CRED_A>` -> `0x01`, zero token ops.
  - Argless `u2f.Authenticate` -> `rc=126` (denied by policy); even if invoked directly, `qctap_get_assertion.py:45` replaces missing arg with `""`, failing closed.
  - `ctap2_reset` (`0x07`), `ctap2_credmgmt` (`0x0a`), `ctap2_config` (`0x0d`) sent to `ctap.GetInfo` / `ctap.ClientPin` -> `0x6a80`, zero token ops.

## 4. `QubesOS/qubes-python-fido2` (`66d505e`, `1.2.0-1`) — CLEAN

- Reviewed all tracked files (`Makefile`, `Makefile.builder`, `debian-pkg/debian/*`).
- Pure Debian packaging of upstream `Yubico/python-fido2` v1.2.0. Tarball download in `Makefile:16-24` enforces `gpgv` signature verification against `debian-pkg/debian/upstream/signing-key.asc` before renaming from `.UNTRUSTED`. No `debian/patches/` or custom Qubes code exist. On Fedora 44 (Qubes 4.3.2 default), `python3-fido2-2.2.1-1.fc44` comes from Fedora directly.

## 5. Shipped Global Config U2F Handler (`qubes-desktop-linux-manager-4.3.26-1.fc41`) — CLEAN FOR DEFAULT `ClientPin`

- Verified installed `/usr/lib/python3.13/site-packages/qubes_config/global_config/usb_devices.py` on `perf3bm`: shipped 4.3.26 writes `u2f.Register`, `policy.RegisterArgument +u2f.Authenticate`, and optional blanket `u2f.Authenticate` rules to `50-config-u2f.policy`, and does **not** emit `ctap.ClientPin` or `ctap.GetInfo` allow rules (confirming marmarek's 20 Sep 2026 note on `#11131`). The blanket `ctap.ClientPin *` rule was introduced later on `main` in commit `a8d226d` (see `finding-03`).

## 6. Subprocess / Shell Injection and Circular Proxying in `qubes-app-u2f` (`c3e581b`) — CLEAN

- `qctap_proxy.py:55-58` refuses circular `vmname == platform.node()`.
- `qctap_proxy.py:70-74` and `qctap_make_credential.py:69-74` invoke `/usr/bin/qrexec-client-vm` via `asyncio.create_subprocess_exec` with argv lists (no shell) and fixed service names or 32-hex-char SHA-256 hashes from `util.qrexec_arg()`.
- `qubes-rpc/*` wrappers exec fixed `/usr/bin/qctap-*` paths with `"$@"`.
- `post-install.d/30-qubes-ctap.sh` invokes `qvm-features-request` with two fixed literal feature names.
