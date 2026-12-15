# Finding 04: Two Simultaneous FIDO Tokens Hang `sys-usb` `mux()` Until the Second Token Finishes and Leak an Unregistered Orphan Credential

**Severity & classification:** Low (functional reliability bug with two keys plugged in; non-security).
**Upstream / duplicate status:** `tracker-only` (non-security reliability bug).

## Root Cause

In `qubes-app-u2f` `c3e581b` (`qubesctap/sys_usb/mux.py:92-151`):
1. `_mux()` spawns one `asyncio.to_thread(call_device, device, request)` task per discovered HID device.
2. When Token 1 completes with `result.is_ok`, `_mux()` calls `pending.pop().cancel()` on Token 2's asyncio task and returns. Cancelling an `asyncio.to_thread` task does **not** interrupt the running worker thread, and `mux.py` passes no `threading.Event` cancel signal to `python-fido2` (`CTAPHID_CANCEL`, `0x11`).
3. `mux()` writes Token 1's response and closes `stdout`, then returns to `asyncio.run()`, which blocks in `loop.shutdown_default_executor()` until Token 2's worker thread returns.
4. During `u2f.Register` (`qctap_make_credential.py`), `qrexec_register_argument()` runs only after `mux()` returns, while Token 2 keeps waiting for touch and (if touched/completed) mints an extra credential whose key handle is never registered in `60-registered-arguments.policy` or returned to the client.
5. Separately, `while pending: done, pending = await asyncio.wait(pending, timeout=timeout, ...)` (`mux.py:109-114`) does not exit when `done` is empty on timeout, and an uncaught `OSError` from one unplugged token in `fut.result()` (`mux.py:118`) aborts the entire call even if the other token is healthy.

## Live Bare-Metal Proof

Environment: bare-metal Qubes OS 4.3.2 (`perf3bm`, `Xen 4.19.6`, `KSM=0`, `qubes-ctap-2.0.8-1.fc44.noarch`). Full log in `../logs/test5cd_oversized_and_twotokens.log`.

With Token 1 (`--delay 0`, `/dev/hidraw0`) and Token 2 (`--delay 6`, `/dev/hidraw1`) attached simultaneously in `e2e-exp-u44-usb`:
- Token 1 completed `MakeCredential` at `ts=1797248219.170` (`0.002 s`, `cred_hash=d9d648170be59094cea6de7c19a324a0`).
- `qrexec-client-vm e2e-exp-u44-usb u2f.Register` did not exit until `dt=6.23s` (`ts=1797248225.169`), after Token 2 finished its 6-second wait and created an orphan credential (`cred_hash=8ce21af8203e47b78255aed5e38a50c4`) that was discarded.

## Suggested Fix Direction

Create a shared `threading.Event()` per `_mux()` call, pass it through `RequestWrapper.execute(device, event=cancel_event)` into `fido2`'s `ctap.send_cbor(..., event=cancel_event)` / `ctap.send_apdu(..., event=cancel_event)` (which sends `CTAPHID_CANCEL`), set `cancel_event.set()` as soon as one device succeeds (or on timeout), and catch `Exception` around `fut.result()` so one failing device does not abort healthy tokens.
