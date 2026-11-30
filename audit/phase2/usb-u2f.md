> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [U2F and USB proxy](../../advisories/02-outside-threat-model-worth-fixing/06-LOW-u2f-proxy-and-usb-proxy.md).

# Phase 2 review: qubes-app-linux-usb-proxy and qubes-app-u2f

Scope: read-only inspection of `/srv/qubes-lab/repos/qubes-app-linux-usb-proxy` (HEAD e15ab90) and `/srv/qubes-lab/repos/qubes-app-u2f` (HEAD c3e581b), plus `/srv/qubes-lab/reports/static/<repo>/`. Paths below are relative to each repo root. All snippets were copied verbatim from the checkouts on <redacted-ip>.

## Summary

| ID | Sev | Repo | Location | Defect class |
|----|-----|------|----------|--------------|
| F1 | MEDIUM | u2f | qubesctap/client/hidemu.py:178-180 | Integer bounds / out-of-bounds read |
| F2 | MEDIUM | u2f | qubesctap/protocol.py:157-163 | Config-validation logic error |
| F3 | LOW | u2f | qubesctap/client/hidemu.py:80-107, 300 | Protocol framing / resource leak |
| F4 | LOW | u2f | qubesctap/protocol.py:168, 302-306; ctap1.py:55 | Unchecked untrusted length / decoding |
| F5 | LOW | usb-proxy | qubesusbproxy/core3ext.py:311-312 | State corruption (wrong field cached) |
| F6 | LOW | usb-proxy | qubes-rpc/qubes.USBDetach:61-64; src/usb-import:87-89, 105-107 | Shell exit-status defect |
| F7 | LOW | usb-proxy | src/usb-export:150-154 | Shell line-continuation defect |

I found no CRITICAL or HIGH issues. There is no cppcheck.txt because neither repository contains C sources. The static-analysis triage is at the end.

---

## F1 - CTAPHID frame address computed from an unchecked report size (MEDIUM, OOB read)

`qubesctap/client/hidemu.py:178-180`
```python
        packet = qubesctap.client.hid_data.CTAPHIDPacket.from_address(
            ctypes.addressof(event.output.data) + event.output.size
            - const.HID_FRAME_SIZE)
```
**Analysis.** `event` is a ctypes copy of a `uhid_event` read in `uhid.py:459-460`. In that struct, `output.data` starts 4 bytes into the buffer (after `type`). `output.size` is the byte count of the HID output report written to the emulated device's hidraw node. `udev/60-qctap-hidraw.rules:2` makes that node `0660 GROUP="qubes"`, so it is writable by the VM's user. The "leading byte" workaround assumes `size >= 64` (normally 64 or 65). For `size < 64`, the computed address falls up to 60 bytes before `output.data`, which means up to 56 bytes before the start of the ctypes buffer. Every later field read (`cid`, `bcnt`, `init.data` copied by `CTAPHIDChannel.get_data_from_array`) then reads process-heap memory the program does not own. The values are attacker-independent garbage, but they reach the reassembly and response paths (for example, a PING echo). Nothing checks `size` against `HID_FRAME_SIZE` or `UHID_DATA_MAX`.

**Test coverage.** `tests/test_hidemu.py:101` and `:153` build events with `size = const.HID_FRAME_SIZE` only. Short or oversized `size` is not covered.

**Patch design.** Before `from_address`, reject when `not HID_FRAME_SIZE <= event.output.size <= UHID_DATA_MAX`: log it and return, since there is no valid CID to send an error to. Alternatively, copy the frame with `bytes(event.output.data)[size-64:size]` into `CTAPHIDPacket.from_buffer_copy()`, which keeps every access in bounds.

**Test plan.** Parametrise `size` in {0, 1, 63} and assert that no task is scheduled and no exception is raised. Use {64, 65} with a valid PING frame and assert the decoded `cid`/`bcnt` are correct, using the monkeypatched `write_ctaphid_response` already used in test_hidemu.py.

## F2 - `ctap2-disable` is ignored when `ctap1-disable` is also present (MEDIUM, logic)

`qubesctap/protocol.py:157-163` (+173)
```python
        if any(pathlib.Path(path).exists() for path in CTAP1_DISABLE_PATHS):
            ...
            disable_protocols.add(1)
        elif any(pathlib.Path(path).exists() for path in CTAP2_DISABLE_PATHS):
            disable_protocols.add(2)
```
**Analysis.** Because of the `elif`, an administrator who creates both `/etc/qubes/ctap1-disable` and `/etc/qubes/ctap2-disable` gets only CTAP1 disabled. Every request then falls through to `elif 2 not in disable_protocols:` (line 173) and is served over CTAP2. The `else: return CborRequestWrapper(InvalidRequest(APDU.USE_NOT_SATISFIED))` branch, which is meant to refuse everything, can never be reached. This affects all four sys-usb qrexec services, since they all call `RequestWrapper.from_bytes`.

**Test coverage.** None. test_protocol.py has no test that touches `CTAP1_DISABLE_PATHS` or `CTAP2_DISABLE_PATHS`.

**Patch design.** Replace the `elif` with an independent `if` for CTAP2 (keep both warnings).

**Test plan.** Monkeypatch `CTAP1_DISABLE_PATHS`/`CTAP2_DISABLE_PATHS` to `tmp_path` files and cover the 4 combinations. With both present, assert that a valid CBOR GetInfo (`b"\x04"`) and a valid APDU both yield `InvalidRequest`. With only ctap2 present, assert that CBOR is refused and APDU is accepted.

## F3 - CTAPHID channel wedges on bcnt=0 or bcnt>MAX_MSG_SIZE; channels never freed (LOW, framing)

`qubesctap/client/hidemu.py:80-86, 105`
```python
        if self.remaining is not None:
            raise CtapError(CtapError.ERR.CHANNEL_BUSY)

        self.callback = callback
        self.data = io.BytesIO()
        self.remaining = init.bcnt
...
        if self.is_finished() or self.data is None or self.remaining is None:
```
**Analysis.** (a) With `bcnt == 0`, `init()` sets `remaining = 0` and calls `get_data_from_array`, which immediately raises `INVALID_SEQ` because `is_finished()` is true. The channel is left with `remaining == 0` (not `None`), so every later INIT on that CID gets `CHANNEL_BUSY`. No CTAPHID_SYNC/CANCEL handler exists to reset it. (b) `bcnt` is never checked against `const.MAX_MSG_SIZE` (7609). Larger values need more than 128 continuation packets, but `seq` is a 7-bit field (`hid_data.py:61`), so the message can never complete and the channel stays busy forever. For values up to the 7-bit limit that do complete (PING), the reply trips `assert len(data) <= const.MAX_MSG_SIZE` (line 234) inside a fire-and-forget task. (c) `create_new_channel` (line 300) adds an entry for every CTAPHID_INIT and nothing ever removes one, so memory grows with each client session.

**Test coverage.** test_hidemu.py:83 covers busy-on-reinit. The comment at test_hidemu.py:174 ("bcnt must be > 0") documents the gap, and nothing tests `bcnt=0` or oversize values.

**Patch design.** In `handle_hid_output`, before `channel.init`, raise `CtapError(INVALID_LENGTH)` if `bcnt > MAX_MSG_SIZE`. In `init()`, handle `bcnt == 0` by leaving `remaining = 0` without copying, so `is_finished()` triggers execution. Call `self.sync()` on any `CtapError` raised during `init`/`cont`. Cap the channel table (for example, evict the oldest entry beyond N) or drop channels idle past a deadline.

**Test plan.** Feed an init packet with `bcnt=0` (PING) and assert that execute is scheduled once and a second INIT on the same CID does not raise `CHANNEL_BUSY`. Use `bcnt=MAX_MSG_SIZE+1` and assert the `INVALID_LENGTH` error path with the channel left reusable. Call `create_new_channel` N+1 times and assert the table is bounded.

## F4 - Unchecked lengths and strict decoding of untrusted sys-usb/qrexec data (LOW, parsing)

`qubesctap/protocol.py:302-306`
```python
        status = struct.unpack(">H", untrusted_data[-2:])[0]
        data = untrusted_data[:-2]
        if status != APDU.OK:
            error = ctap1.PrintableApduError(status, data)
            logging.getLogger('ctap').warning("APDU error: %s", str(error))
```
`qubesctap/ctap1.py:55`: `error_str = f"{format(self.code, '#x')} {self.data.decode()}"`
`qubesctap/protocol.py:168`: `req_type, _ = untrusted_data[0], untrusted_data[1:]`

**Analysis.** `qctap_proxy.qrexec_transaction` (lines 85-90) only guarantees that stdout from sys-usb is non-empty, and sys-usb is less trusted than the client VM. A 1-byte reply makes `struct.unpack` raise `struct.error`. An unknown status word with non-UTF-8 data makes `str(error)` raise `UnicodeDecodeError`, because it is evaluated eagerly at line 306. Neither exception is an `ApduError`, so both escape `_handle_ctaphid_request`, which catches only `ApduError`. No CTAPHID response is sent, and the browser waits until its own timeout. On the sys-usb side, an empty qrexec stdin raises `IndexError` at line 168. That line is outside the parser `try`, so the service exits with a traceback instead of returning `WRONG_DATA`.

**Test coverage.** test_protocol.py:31-96 uses well-formed responses only.

**Patch design.** Return `ApduResponseWrapper(ApduError(APDU.WRONG_DATA))` when `len(untrusted_data) < 2`. Use `self.data.decode(errors="replace")` (or `hexlify`) in `PrintableApduError.__str__`. At line 168, return `CborRequestWrapper(InvalidRequest(APDU.WRONG_DATA))` when `untrusted_data` is empty.

**Test plan.** Assert that `ApduResponseWrapper.from_bytes(b"\x90")` and `from_bytes(b"\xff\x6f\x00")` return `is_ok is False` without raising, and that `RequestWrapper.from_bytes(b"")` returns `InvalidRequest`.

## F5 - `_load_desc_from_qubesdb` stores the serial into `_name` (LOW, state corruption)

`qubesusbproxy/core3ext.py:311-312`
```python
        self._name = result["name"] = self._sanitize(untrusted_name)
        self._name = result["serial"] = self._sanitize(untrusted_serial)
```
**Analysis.** This is a copy-paste error: line 312 should assign `self._serial`. After the first description load, `USBDevice.name` returns the sanitized serial number instead of the device name. `_serial` stays `None`, so every `.serial` access (twice in `device_id`, line 397) triggers another qubesdb read and parse. Any UI or log that displays `name`, such as the device listing or attach prompts, shows the wrong identity string. Sanitization still applies, so there is no injection risk.

**Test coverage.** TC_30_USBProxy_core3 (tests.py:664) mocks qubesdb through `TestQubesDB` (tests.py:565) but never asserts `name` or `serial`.

**Patch design.** Change line 312 to `self._serial = result["serial"] = ...`.

**Test plan.** In TC_30, seed `TestQubesDB` with `/qubes-usb-devices/1-1/desc = b"1234:5678 Mfr Widget SER01"`. Assert `dev.name == "Widget"` and `dev.serial == "SER01"`, then assert that a second `.serial` access does not call `untrusted_qdb.read` again (count reads with a wrapper).

## F6 - `$?` after `if ! cmd` is always 0; bash-only `[[` under /bin/sh (LOW, shell)

`qubes-rpc/qubes.USBDetach:61-64`
```sh
    if ! port_status=$(grep -- "^\\(hs\\|ss\\)\\? *$port" "$DEVPATH/status"); then
        status=$?
        echo "Failed to find USB port '$port'" >&2
        exit "$status"
```
`src/usb-import:87-89` (same at 105-107)
```sh
            local status="$?"
            if [[ "$status" -gt 1 ]]; then exit "$status"; fi
```
**Analysis.** Inside the `then` branch, `$?` is the status of the negated pipeline, which is 0. As a result, qubes.USBDetach exits 0 ("success") when the port cannot be found, so dom0 believes the detach succeeded while the statefile is left behind. In usb-import (`#!/bin/sh --`), the grep error check can never fire for two reasons: `$?` is 0, and `[[` is not a builtin in dash, so it returns 127 and the condition is false.

**Test coverage.** None. The scripts are only exercised by the VM-level ExtraTestCase classes TC_00/TC_20, which need real qubes.

**Patch design.** Capture the status explicitly: `port_status=$(grep ...) || { status=$?; ...; exit "$status"; }`. Replace `[[ ... ]]` with `[ ... ]`. For USBDetach, exit 1 when `status` is 0 or 1 (no match).

**Test plan.** Write a shell test (bats or a pytest subprocess) with `DEVPATH` pointed at a temp dir whose `status` file lacks the port. Assert USBDetach exits non-zero and prints "Failed to find USB port". Run usb-import's `wait_for_detached` under `dash` with an unreadable status file and assert a status greater than 1 propagates.

## F7 - usb-export cleanup merges two commands (LOW, shell)

`src/usb-export:150-154`
```sh
cleanup() {
    qubesdb-rm \
        /qubes-usb-devices/${safe_busid}/connected-to \
        /qubes-usb-devices/${safe_busid}/x-pid \
        qubesdb-write /qubes-usb-devices ''
```
**Analysis.** The trailing backslash joins `qubesdb-write /qubes-usb-devices ''` into the `qubesdb-rm` argument list. The cleanup therefore never rewrites the `/qubes-usb-devices` trigger key, which the matching write at lines 158-161 does to notify dom0's `domain-qdb-change:/qubes-usb-devices` watch. Instead it tries to remove a bogus `qubesdb-write` path and the trigger key itself. Detach notification then depends on side effects of the removal rather than the intended write, which is consistent with the "1sec delay" FIXMEs in tests.py:264/370.

**Test coverage.** None.

**Patch design.** End the `qubesdb-rm` argument list after `x-pid` and put `qubesdb-write /qubes-usb-devices ''` on its own line.

**Test plan.** Put `qubesdb-rm` and `qubesdb-write` shims on `PATH` that log their argv, source the `cleanup` function, and assert exactly one rm call with 2 paths followed by one write call.

---

## Static-analysis triage

**cppcheck.txt:** not present for either repo, since there is no C/C++ code. Nothing to confirm.

**usb-proxy bandit.txt / bandit.json (1 Medium, 2 Low by metrics):**
- B103 `qubesusbproxy/core3ext.py:525` `os.chmod(policy_new.name, 0o660)`: **Dismissed** as a defect. It is the intended mode for a root-owned qrexec policy file with group `qubes` (chown at 522-523, also listed in sinks.txt:522) and has no world bits. A related real hardening gap exists: `NamedTemporaryFile(prefix=path, delete=False)` (516-518) is not unlinked if `write`/`chown` raises a non-`KeyError` exception, which leaves a stray file in `/etc/qubes-rpc/policy/`. The fix is to wrap the block in `try/except BaseException: os.unlink(policy_new.name); raise`.
- The 2 Low results (core3ext.py:1, tests.py:1) are counted in metrics but were filtered out of the exported results, so their IDs cannot be confirmed from the artifact. In core3ext.py the only subprocess use is `import subprocess` (line 32) for `CalledProcessError` (742, 782), with no process spawning, so a B404-class Low there would be dismissed.

**u2f bandit.txt (2 Medium, 106 Low):**
- B108 `qubesctap/tests/test_systemd_notify.py:104`: **Dismissed.** The test sets an env var to a fake socket path and creates no file.
- B103 `setup.py:38` `os.chmod(path, 0o755)`: **Dismissed.** It makes the generated `/usr/bin` launchers executable, which is correct.
- Of the 106 Low results, 85 are in tests/ (expected pytest `assert`), 1 is in setup.py, and 20 are in runtime modules (hid_data 2, hidemu 6, uhid 4, ctap1 7, ctap2 1). These are B101-class asserts. **Dismissed as exploitable.** The installed entry points are generated as `#!/usr/bin/python3` (setup.py:31) and are not run with `-O`. `CommandAPDU.__init__` (ctap1.py:111-114) turns `AssertionError` into `ApduError(WRONG_DATA)`. Hardening is still recommended: replace the validation asserts in ctap1.py (174, 194, 276, 319-320, 349) with explicit `raise ApduError(APDU.WRONG_DATA)`.

**u2f sinks.txt:**
- `util.py:82` memmove: **Dismissed.** It is guarded by `value_len > sizeof` (lines 74-76).
- `hidemu.py:245, 258` memmove: **Dismissed.** The copy is bounded by `min(len(data), chunk_size)`.
- `uhid.py:446` memmove: **Dismissed.** The copy is bounded by `min(sizeof(field), ...)`.
- `qctap_proxy.py:71` and `sys_usb/qctap_make_credential.py:69` `create_subprocess_exec`: **Dismissed.** They use argv lists with no shell, and the RPC arguments are fixed names or SHA-256 hex (`util.qrexec_arg`).

**Reviewed areas with no defect found:** the usb_device_re/qubesdb identifier path (qubesdb `verify_path` rejects control characters); `connected-to` validation (an invalid name fails closed via a `KeyError` on `domains`); usb-import speed/devid whitelist checks (lines 133-155); `CommandAPDU.from_bytes` Lc/Le bounds (ctap1.py:225-255); and the `restrict_to_credential` allow-list trimming. For defense in depth, use `re.fullmatch` instead of `^...$` in core3ext.py:109-111, and re-validate `port_id` with `usb_device_re` in `on_device_get_usb` before it reaches the policy path at line 731.
