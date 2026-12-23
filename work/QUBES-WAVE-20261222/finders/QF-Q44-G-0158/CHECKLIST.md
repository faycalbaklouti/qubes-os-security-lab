# Bug-Class Checklist: Q44-G-0158

Chunk: `qubes-core-agent-linux/qubes-rpc/suspend-post.d/qvm-sync-clock.sh:1-6` (tree `r44`, byte-for-byte identical in `r43`, 1 function `<script-main>` at lines 3-6).

## a. C memory & integer safety
- Checked: `qvm-sync-clock.sh:1-6`.
- Result: Not applicable. The chunk is a 6-line POSIX `/bin/sh` script with no C code, buffers, pointers, or integer arithmetic.

## b. Shared memory & double-fetch
- Checked: `qvm-sync-clock.sh:3` (`[ ! -f /var/run/qubes-service/clocksync ]`), `vm-systemd/qubes-sysinit.sh:22,68,72-82`, `vm-systemd/qubes-sync-time.service:4`.
- Result: Clean. No vchan, Xen grant ring, or X11 SHM is accessed directly. `/run/qubes-service` is created root-owned at boot from dom0-written QubesDB `/qubes-service/*` entries (`qubes-core-admin/qubes/ext/services.py:106`). Even if `/var/run/qubes-service/clocksync` changed between line 3 and `systemctl restart`, only intra-VM `root` can modify it, and `qubes-sync-time.service:4` re-checks `ConditionPathExists=!/var/run/qubes-service/clocksync`.

## c. Path, filename & filesystem safety
- Checked: `qvm-sync-clock.sh:3`, `qubes-rpc/Makefile:112-114`, `qubes-rpc/qubes.SuspendPostAll:24-28`.
- Result: Clean. Only a single hardcoded absolute path (`/var/run/qubes-service/clocksync`) is read-tested with `[ ! -f ... ]`. No user-supplied paths, `..` traversal, temp files, writes, or glob expansions occur in the chunk. The file is installed root-owned `0755` into `/etc/qubes/suspend-post.d/`.

## d. Protocol framing & escaping
- Checked: `qvm-sync-clock.sh:1-6`, `qubes-core-admin/qubes/api/internal.py:434-440`, `qubes-rpc/qubes-sync-clock:26-63`.
- Result: Clean. The script reads no stdin and emits no protocol output (`internal.py:437-439` attaches `DEVNULL` to stdin/stdout/stderr). Downstream date parsing in `/usr/lib/qubes/qubes-sync-clock:28-59` enforces fixed byte lengths (26 or 36), strict ASCII, strict ISO-8601 UTC regex, and invokes `date` with an argv list (no shell).

## e. Command & option injection (Shell/C/Python)
- Checked: `qvm-sync-clock.sh:1-6`, `qubes-rpc/qubes.SuspendPostAll:24-28`.
- Result: Clean. Zero shell variables, positional arguments, or command substitutions appear anywhere in lines 1-6. Line 5 (`systemctl --no-pager restart qubes-sync-time.service`) uses fixed literal tokens and runs as `root` via `qrexec-agent` from dom0.

## f. Policy, authorization & state machine
- Checked: `qubes-core-admin/qubes-rpc-policy/90-default.policy` (and all other `.policy` files in `r44`), `qubes-core-admin/qubes/api/internal.py:385-470`, `qubes-core-admin/qubes/app.py:1996-2013`, `qvm-sync-clock.sh:3-6`.
- Result: Clean. No default qrexec policy rule allows or asks for `qubes.SuspendPostAll` or `internal.SuspendPost`; default-deny blocks all peer qubes. Only dom0 `qubesd` (`QubesInternalAPI.suspend_post`) invokes `qubes.SuspendPostAll` as `root` after host resume. ClockVM has `service.clocksync=True` (`app.py:2001-2002`) so line 3 skips restarting `qubes-sync-time.service` there. In `@tag:anon-vm` (Whonix) qubes, `90-default.policy:34` denies `qubes.GetDate`, causing `qvm-sync-clock` to fail cleanly without contacting ClockVM.

## g. Network & firewall
- Checked: `qvm-sync-clock.sh:1-6`.
- Result: Not applicable. No firewall, nftables, routing, DNS, or network interface rules exist in this chunk.

## h. Error paths & resource exhaustion
- Checked: `qvm-sync-clock.sh:5`, `vm-systemd/qubes-sync-time.service:1-9`, `qubes-rpc/qvm-sync-clock:22-23`, `qubes-core-admin/qubes-rpc/qubes.GetDate:49-50`, `qubes-core-admin/qubes/api/internal.py:421-462`.
- Result: Clean in this chunk. Line 5 omits `--no-block` so `qubes.SuspendPostAll` waits for `qubes-sync-time.service` (`Type=oneshot`) to finish. On unpatched `r44`, a compromised ClockVM stalling `qubes.GetDate` causes `qubes-core-admin/qubes-rpc/qubes.GetDate:49-50` to hang without timeout, which in turn blocks `qvm-sync-clock.sh:5` until dom0's 60s `qubes.config.suspend_timeout` (`internal.py:449`). However, the unbounded wait defect resides in dom0's `qubes.GetDate` (and `internal.py:449` not killing timed-out `SuspendPostAll` subprocesses), not in `qvm-sync-clock.sh`: a compromised ClockVM can already stall `internal.SuspendPost` for 60s via its own `qubes.SuspendPostAll`, `/etc/qubes/suspend-post.d/` ships no scripts after `qvm-sync-clock.sh`, and adding `--no-block` would not prevent `qubes-sync-time.service` from invoking `qubes.GetDate`.

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `qubesidx.py similar` and `qubesidx.py query`.
- Result: Clean / no new variants. The downstream ClockVM `qubes.GetDate` stall and dom0 `gntalloc` exhaustion are already documented in `ADV:61-MEDIUM-core-qubes-getdate-gntalloc-backup-usb-proxy-qvc-and-aem` (`QubesOS/qubes-issues#11373`, `QubesOS/qubes-core-admin#1016`, explicitly classified outside the Qubes OS threat model as ClockVM availability-only). No QSBs affect `suspend-post.d/qvm-sync-clock.sh`. `r43` and `r44` are identical.
