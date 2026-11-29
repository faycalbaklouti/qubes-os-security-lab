# QSB-DRAFT-01: Stack buffer overflow in qubes-gui-agent, X property OOB reads, clipboard-wipe bypass, and PipeWire UAF

- **Date:** 2026-11-29
- **Component:** `QubesOS/qubes-gui-agent-linux` (commit `2ff799ab85421dcbb34a2983c8c4e23dd611fc28`, 4.4.2)
- **Severity:** **HIGH** (in-qube local privilege escalation to root `qubes-gui` + privacy-control bypass)
- **Audit Report:** [audit/phase1/gui-agent.md](../../audit/phase1/gui-agent.md)

## Summary

Multiple memory-safety and boundary-validation flaws exist in `qubes-gui-agent-linux`:

1. **Stack buffer overflow in `handle_window_flags()` (`gui-agent/vmside.c:2684, 2693-2694, 2711`) — HIGH (CWE-121):**
   `XGetWindowProperty(..., long_length=10, ..., XA_ATOM, &act_type, &act_fmt, &nitems, ...)` does not verify `act_fmt == 32` or cap `nitems`. Because `long_length=10` specifies 32-bit units, an X11 client setting `_NET_WM_STATE` with type `XA_ATOM` and format `8` produces up to `nitems = 40`. The loop reads 8-byte `Atom` elements beyond the heap buffer and writes them into the 12-slot stack array `Atom new_state_list[12]`. Even with valid format 32, 10 unrelated atoms plus the 3 appended Qubes flags perform 13 writes into a 12-element stack buffer.
2. **Unchecked X11 property format before indexing as `long[]` (`gui-agent/vmside.c:1319-1320, 1268-1269, 1021-1022, 1689-1690`) — MEDIUM (CWE-125):**
   Selection `TARGETS`, window-state, and tray-dock handlers index property buffers as 64-bit `Atom`/`long` arrays using `nitems` without checking `format == 32`, allowing heap out-of-bounds reads across an arbitrary X property size.
3. **Clipboard-wipe timer trusts requestor-supplied X11 timestamp (`gui-agent/vmside.c:1500-1503, 1579, 2643`) — MEDIUM:**
   The 60-second automatic clipboard wipe compares against `req->time` supplied by the requesting X11 client (`CurrentTime == 0` makes `g->time > g->clipboard_last_access + CLIPBOARD_WIPE_TIME` false and resets `clipboard_last_access` to `0`).
4. **NULL dereference on selection request before first paste (`gui-agent/vmside.c:1507, 1550-1551`) — MEDIUM (CWE-476):**
   `g->clipboard_data` is `NULL` before the first `MSG_CLIPBOARD_DATA`, yet `qubes-gui` owns the tray selection from startup and dereferences `clipboard_data` on `UTF8_STRING` or wipe-enabled selection requests.
5. **Unbounded `MSG_CLIPBOARD_DATA` allocation wrap (`gui-agent/vmside.c:2633-2642`) — MEDIUM (CWE-190):**
   `malloc(len + 1)` wraps at `UINT32_MAX`, and `read_data` narrows `uint32_t` to signed `int`.
6. **PipeWire QubesDB watch use-after-free & dropped AudioVM XID (`pipewire/qubes-pw-module.c:764-793, 991, 1800-1803, 371-386`) — MEDIUM:**
   `impl_decref()` frees `impl` without removing `impl->qdb_watch_source` from the main loop or closing `impl->qdb`. Separately, a valid `org.qubes-os.audio-domain-xid` property is never stored into `impl->domid` (leaving `0` = dom0), and parse errors return `-errno == 0`.

## Real-Life Impact

- **Privilege escalation inside sandboxed AppVMs / sys-maint-split qubes:** `qubes-gui-agent.service` runs `qubes-gui` as `root` inside Linux qubes while unprivileged graphical applications (browsers, document viewers, sandboxed users) connect to the same X11 server. A compromised or malicious non-root X11 application inside a qube that enforces root/non-root separation (such as `sysmaint`/non-passwordless-root qubes) can corrupt `qubes-gui`'s stack or crash the qube's GUI session cleanly, breaking intra-VM privilege boundaries and disrupting GUI isolation visibility.
- **Privacy leak past clipboard wipe:** Any unprivileged X11 application in a qube can retrieve sensitive clipboard contents pasted earlier — even long after Qubes's 60-second clipboard-wipe window has elapsed — by passing `CurrentTime` (`0`) in a `SelectionRequest`.
- **Audio isolation misrouting:** In setups using a dedicated `sys-audio` AudioVM configured via `org.qubes-os.audio-domain-xid`, PipeWire silently ignores the configured AudioVM XID and offers audio vchans to dom0 (`domid 0`) instead.
- *Boundary note:* Impact of findings 1–5 remains contained within the affected Linux qube (no dom0 escape is claimed from these guest-side flaws).

## Affected Systems

All Qubes OS R4.2 and R4.3 Linux TemplateVMs / AppVMs / DispVMs running `qubes-gui-agent-linux` up to commit `2ff799a` (4.4.2).

## Patching & Verification

- Validate `act_type == XA_ATOM && act_fmt == 32`, cap `nitems <= 10`, and size `new_state_list[13]` (10 + 3 Qubes flags) in `handle_window_flags()`.
- Enforce `format == 32` across all `Atom`/`long` property handlers.
- Guard `g->clipboard_data == NULL` and restrict selection replies to `PRIMARY`/`CLIPBOARD`; enforce `len <= MAX_CLIPBOARD_BUFFER_SIZE`.
- Switch clipboard-wipe expiration tracking to `CLOCK_MONOTONIC`.
- Remove `qdb_watch_source` and call `qdb_close()` in `impl_decref()`, store valid `domid_from_props`, and propagate `parse_number()` errors.
- Defensive patch & ASan/UBSan regression harness: in progress (`patches/qubes-gui-agent-linux.patch`).
