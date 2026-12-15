# U33-F02: `xenvbd` divides by zero in `__RingGetBlkifRing` when `multi-queue-max-queues` is `0`

If a Xen block backend advertises `multi-queue-max-queues` as `"0"` (or a non-numeric string) in XenStore, the Windows `xenvbd` driver sets `Frontend->NumQueues = 0` and hits a Ring-0 integer divide-by-zero bugcheck on the first I/O request.

- **Affected versions:** Qubes Windows Tools 4.3.0-1 (`qubes-vmm-xen-windows-pvdrivers` `b3a10ee`, `xenvbd` pin `db1af4dede92`) and upstream `xenbits/pvdrivers/win/xenvbd` `master` (`df4cd2c55715`).
- **Attacker & boundary:** Compromised storage qube (block backend via `qvm-block attach`) -> Windows guest kernel (`xenvbd.sys`).
- **Threat-model classification:** `bug:low` (DoS-only guest kernel crash; does not cross confidentiality or integrity; `tracker-only` under the `qubes-devel` steer and Xen `SUPPORT.md`).
- **Root cause:** `src/xenvbd/frontend.c:1191-1202` (`FrontendSetNumQueues`) parses `multi-queue-max-queues` with `strtoul` and computes `Frontend->NumQueues = __min(__FrontendGetMaxQueues(Frontend), BackendMaxQueues)` without rejecting `0` (unlike `xenvif` `FrontendSetNumQueues`, which rejects `BackendMaxQueues == 0`). `src/xenvbd/ring.c:3320` (`__RingGetBlkifRing`) then executes `Value % FrontendGetNumQueues(Ring->Frontend)`.
- **Evidence tier:** Source verification on pin `db1af4dede92` + upstream `df4cd2c55715`, standalone C UBSan model (`h2_xenvbd_numqueues_poll.c`: `runtime error: division by zero` pre-fix -> `NumQueues=1 idx=0` post-fix), and clean EWDK release compilation (`xenvbd.sys` SHA-256 `e0d9921539473dd8492c26e8bd55f156390f89f45925f5dcc68b64a26b57758f`). Not triggered live on `perf2bm` because Linux `xen-blkback` clamps `max_queues >= 1`.
- **Fix:** Clamp `BackendMaxQueues == 0` to `1` in `FrontendSetNumQueues` (+3 lines, `patches/rfc-xenvbd/0001-xenvbd-Clamp-zero-multi-queue-max-queues-to-one-queu.patch`, authored by `anthropic/claude-fable-5-2`).
