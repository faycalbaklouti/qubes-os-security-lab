# qubes-app-u2f: CTAP2 sign-in with a second registered key (new finding in this pass)

Recommendation: SUBMIT (issue in QubesOS/qubes-issues + PR on QubesOS/qubes-app-u2f main). `[low priority]` tag: no.

## What breaks, for whom
Users of the CTAP proxy (opt-in, but documented and commonly used) whose account has more than one
security key registered. Only the key holding the first credential of the site's allowCredentials list can
sign in over CTAP2. A backup key fails with NO_CREDENTIALS. Functional regression, no security impact.

Cause: 0df9e9b (Sept 2026, part of the QSB-120 follow-up, released in 2.0.8) makes sys-usb pass the key
only the credential named in the qrexec argument (correct). The client loop in
`qubesctap/client/qctap_proxy.py:handle_fido2_get_assertion()` only moves to the next credential when the
qrexec call raises; a NO_CREDENTIALS reply (status 0x2E) is a normal response and is returned at once.
The existing upstream test `test_handle_fido2_get_assertion_retries` shows the loop is meant to try every
credential.

Which clients hit it: verified for python-fido2 2.2.1 `Fido2Client` (its `_filter_creds` sends chunks of
up to `maxCredentialCountInList` credentials with up=false, and drops the whole chunk on 0x2E). YubiKey 5
keys report maxCredentialCountInList = 8 (Yubico/Corbado docs). Chromium/Firefox/libfido2 behaviour was
not tested; they are expected to send multi-credential lists too, but the texts do not claim it.
Today Firefox falls back to U2F because of #10981 and Chromium PIN flows break on #11208, so CTAP2 use
is partly masked; PR #42/#43 (pending, maintainer-authored #43) will expose this bug to more users,
and the bug is still present on #43's head.

## Freshness and duplicates
- Upstream main c3e581b080c4315a3d311bdc4d5ac873cfcfa796 (2026-11-26): bug present.
- PR #42 head f132fe6, PR #43 head 35ed560: bug present (same loop). PR #44, #40: unrelated to this loop.
- Searched qubes-issues and qubes-app-u2f issues/PRs (u2f, ctap, allow_list, multiple keys, backup key):
  no report. Related but different: #11302 (U2F check-only on Nitrokey 3), #8950 (closed, registration),
  #10981, #11208, #11131, #11162.

## Evidence (tier: harness with real upstream code; no live test)
- `tests/test_u2f_python_fido2_client.py`: real python-fido2 2.2.1 Fido2Client -> real proxy handler ->
  real sys-usb `qctap_get_assertion.main_async` + real `mux()` -> software key (CTAPHID call level)
  holding only credential B. `tests/test_u2f_multi_cred_e2e.py`: same chain without python-fido2.
- `logs/matrix-python-fido2.log`: 2.0.7 (941f0d5) pass, 0df9e9b fail, main c3e581b fail, fix pass,
  PR #43 head fail, PR #43 + fix pass.
- `logs/pre-fix.log` / `logs/post-fix.log`: upstream suite 74 pass + new test fails on main; 75 pass with
  fix; pylint 10.00/10 (project .pylintrc, same as main); mypy clean.
- `logs/post-fix-on-pr43.log`: rebased variant (`patch/on-top-of-pr43/`) 86 pass on PR #43 head.
- Not done: real browser, real key, live Qubes. The live lab dom0 transport timed out during this pass
  (`dom0-exec.py` TIMEOUT), so installed package versions in the lab were not checked either.

## Patch
`patch/0001-client-try-the-next-credential-on-CTAP2_ERR_NO_CREDE.patch` on c3e581b (10 lines in
qctap_proxy.py, 2 unit tests). Unsigned, author faycalbaklouti <133955468+...>.
Conflicts textually with #42/#43; `patch/on-top-of-pr43/` is the rebased variant.

## Other u2f patch bundles in the tracker (all DO_NOT_SEND)
| Tracker patch | Content | Status on main | Verdict |
|---|---|---|---|
| saturation/s6-ipc-unpacker-usb-auth/qubes-app-u2f-main.patch | CTAPHID.CBOR reply framing | still present | duplicate of qubes-issues#10981 / app-u2f#42 (open, active) |
| same | >7609-byte response AssertionError, allow_list descriptor validation, uhid GET/SET_REPORT id, CTAP1 framing on timeout | present | DO_NOT_SEND: inputs come from sys-usb (already controls the token) or from software in the same client qube; no user-visible failure with real browsers/keys shown |
| same | retry on NO_CREDENTIALS | present | superseded by this kit (smaller fix, regression proof) |
| core-python/h07-qubes-app-u2f-ctap-main.patch | ClientPIN CBOR keys 9/10 | present | duplicate of app-u2f#42 commit e89b014 (diagnosed on #11208 by another contributor) |
| same | reject SET_PIN/CHANGE_PIN | present | duplicate in spirit of app-u2f#44 / qubes-issues#11131 (open, different design: per-subcommand qrexec argument) |
| same | re-encode sys-usb CBOR responses, CTAP2 disable elif, short buffers | present | DO_NOT_SEND: sys-usb-controlled data to client is within design; upstream deliberately restored the decode+encode match check (f1639de); disabling both protocols is a meaningless config |
| post-saturation/p5-ipc-userspace/qubes-app-u2f-{main,r43}.patch | CTAPHID channel robustness, int_to_bytes(0), odd-hex InvalidRequest | present | DO_NOT_SEND: the commit message itself says only same-qube software can send these frames; on main only bytes or APDU codes (always 4 hex digits) reach `InvalidRequest()`, so the odd-hex path is not reachable |
