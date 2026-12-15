# Finding 02: Four Unpatched Client and Parser Bugs in `qubes-app-u2f` (`_modify_info` Wire Leak & `KeyError: 6`, `hidemu` `CtapError` Hang, `U2F_REGISTER` `p1=0x00`, Malformed `allow_list`)

**Severity & classification:** Low (functional and reliability bugs; non-security).
**Upstream / duplicate status:** `tracker-only`. None of the open `QubesOS/qubes-app-u2f` PRs (`#40`, `#42`, `#43`, `#44`, `#45`) or prior advisories cover these four defects. Not queued under the 14 Dec pause on non-security submissions.

## What Breaks

Four distinct defects in `QubesOS/qubes-app-u2f` `main` at `c3e581b` (`qubes-ctap-2.0.8-1.fc44.noarch`) were reproduced live on bare-metal Qubes OS 4.3.2 (`perf3bm`, `Xen 4.19.6`, `KSM=0`):

1. **`_modify_info()` is a silent wire no-op AND crashes with `KeyError: 6` when key `0x06` is absent (`qubesctap/client/qctap_proxy.py:135-149`, `qubesctap/protocol.py:362-373`):**
   - When `ctap.ClientPin` is denied by dom0 policy, `handle_fido2_get_info()` calls `_modify_info(wrapped_resp)` to strip `pinUvAuthProtocols` (key `0x06`) so clients do not prompt for a PIN that will time out.
   - `CborResponseWrapper.from_bytes()` stores the original unmodified CBOR payload in `self._raw_ok`. `_modify_info()` replaces `wrapped_resp.data` without clearing `wrapped_resp._raw_ok`, so `to_bytes()` returns `b'\x00' + self._raw_ok` with key `0x06` still present. Existing unit test `test_handle_fido2_get_info_modifies_info_when_pin_disabled` missed this because it only asserted `0x06 not in resp.data` and never inspected `bytes(resp)`.
   - If the hardware token omits `pinUvAuthProtocols` (`0x06`), `del resp_dict[0x06]` raises an uncaught `KeyError: 6`, killing the asyncio handler task and hanging the HID client (`NO_REPLY_TIMEOUT`).
2. **`CTAPHIDDevice._handle_ctaphid_request()` does not catch `CtapError` (`qubesctap/client/hidemu.py:264-281`):**
   - On any invalid CTAP2 CBOR command (such as `0x07 Reset`, malformed CBOR, or `MakeCredential` without `rp.name` as in `#11162`), `request.raise_error(protocol="fido2")` raises `CtapError(0x6A80)`.
   - `_handle_ctaphid_request()` catches only `ApduError`, so `CtapError` escapes the fire-and-forget `asyncio.create_task` uncaught. Zero HID frames are written back, leaving the browser/client blocked until its own timeout.
3. **`ctap1.Register.verify_p1()` rejects spec-standard `P1=0x00` (`qubesctap/ctap1.py:283-286`):**
   - The FIDO U2F Raw Message Formats specification (§4.1) defines `U2F_REGISTER` with `P1=0x00`, which `python-fido2`'s `Ctap1.register()` sends by default.
   - `Register.verify_p1()` validates `untrusted_p1` against `U2F_AUTH` (`{0x07, 0x03, 0x08}`), raising `ValueError: 0 is not a valid U2F_AUTH` -> `APDU error: 0x6A80`.
4. **Malformed `GetAssertion.allow_list` entries crash `qctap-get-assertion` outside the parser `try/except` (`qubesctap/protocol.py:206-211, 439`):**
   - Sending `allow_list=[{}]` or `[{"id": 123}]` passes CBOR decoding and then raises an uncaught `KeyError: 'id'` or `TypeError: object supporting the buffer API required` in `list(result.qrexec_args)`. This fails closed (nothing reaches the token) but exits `rc=1` with a Python traceback in the USB qube's journal.

## Live Bare-Metal Before/After Proof

Full logs in `../logs/test123_allowed_denied_scoping.log`, `../logs/test4_clientpin_and_modinfo.log`, `../logs/test5_malformed_oversized_twotokens.log`, `../logs/three_arm_part2c_and_f2.log`, and `../logs/pytest_before_after.log`.

| Check | Before (`qubes-ctap-2.0.8-1.fc44`) | After (`qubes-ctap-2.0.8-2.expu44f2.fc44`) |
|---|---|---|
| `GetInfo` with `ctap.ClientPin` denied (token has `0x06=[2,1]`) | Wire reply still contains `key_0x06=[2, 1]` | `has_key_0x06_pin_protocols=False key_0x06=None` |
| `GetInfo` with `ctap.ClientPin` denied (token omits `0x06`) | `NO_REPLY_TIMEOUT` + `KeyError: 6` traceback in `qctap-proxy` | `status=0x0 has_key_0x06_pin_protocols=False` |
| Invalid CTAP2 (`0x07`) via `/dev/hidraw0` | `NO_REPLY_TIMEOUT` + uncaught `CtapError: 0x6A80` | `rcmd=0x90 payload=01` immediate CTAP2 error reply |
| Standard `python-fido2` `Ctap1(dev).register(ch, app)` (`p1=0x00`) | `APDU error: 0x6A80` (`ValueError: 0 is not a valid U2F_AUTH`) | `F2_CTAP1_REGISTER_P1_0_OK kh_len=64` (`RegistrationData.verify()` OK) |
| Malformed `allow_list` (`[{}]`, `[{"id": 123}]`) | `rc=1` uncaught `KeyError`/`TypeError` traceback | `rc=0 stdout=01` clean `INVALID_COMMAND` |
| Unit tests (`pytest`, Fedora 44 `python3-fido2-2.2.1`) | `5/5` new tests FAIL on `c3e581b` | `5/5` new tests PASS; `78/78` full suite PASS |

Stock `qubes-ctap-2.0.8-1.fc44.noarch.rpm` was restored afterwards and verified `rpm -V qubes-ctap` clean.

## Minimal Fix

`patch/finding-02-proxy-modify-info-and-error-handling.patch` (5 files changed, `+75/-6` including 5 unit tests).
