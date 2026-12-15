# Clarity judgement: QubesOS/qubes-vmm-xen#226 (planned body, batch 2)

Live PR checked read-only: open, ready, base `release4.3`, head `efc337f0f399`, no comments or reviews, diff touches only
`1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` (three `return` -> `ret = ...; break`). Nothing quoted by a
maintainer, so the body can be rewritten freely.

## Verdict: planned body needs changes; final body written (`...226.final-body.md`, 8.5 KB, folds balanced)

### What a maintainer needs first
The user-visible effect (every later `xl`/`qvm-start` hangs until reboot) and the trigger. The planned first line opened
with "patch 1011's `XEN_DOMCTL_createdomain` code returned directly...", i.e. mechanism before impact. Final body leads
with the impact and trigger, then one short paragraph on cause, fix, scope (1011 only, release4.3 only, why not main).

### Factual problems in the planned body (all fixed)
1. **Altered "verbatim" trace.** The after fold showed `test-pvh-guest` in `xl list`; the raw log has `e2e-l8-xen-guest`
   (an internal lane name). Renaming is fine, but the body must say so. Final: `test-qube`, with "lab name replaced" stated.
2. **Internal lab host leaked:** `AWS3_ALL_2071_251_226_COMPLETE` (lab host + internal run IDs) and `/var/tmp/l8/` paths. Removed.
3. **Row 2 "Stock: blocked once domctl_lock leaks"** was an inference, not an observation: the stock boot never ran the qube
   lifecycle. Final says "not run (session already stuck on the lock)" and lists it under Not tested.
4. **qvm-* / Fedora 44 claims not visible in the published log.** The log records only output (`xl list` with d2,
   guest `uname -r` + `.6`), not the commands. The commands come from the run script (`aws3_run_2071_251_226.sh`, which runs
   under `set -euo pipefail`, so shutdown/remove succeeded). Final body shows the commands, says where they come from, and
   drops the unverifiable "PVH" label from the table. **Recommended before PATCH:** publish a scrubbed copy of the run script
   into `proofs/QubesOS__qubes-vmm-xen__226/` so the command list is checkable; if done, link it from the after fold.
5. **90 s timeout** is the session runner's wait (script `' 90`), not in the log; final explains that the probe printed
   nothing after step 2 and that even `timeout 8` never returned.
6. Table header mixed "shipped 4.19.6-7.fc41" into the stock column for rows that only ran on the rebuilt `9a0e6ec` RPMs.
   Final puts the build per row (shipped binary only in the exhaustion row).
7. Raw log contains an unrelated qubes-core-dom0-linux#251 check on the same nested dom0 (and shares the after boot_id);
   one sentence now tells the reader so they aren't confused when opening it.

### Evidence layout
All three table rows now have verbatim trace lines: before fold (Qubes dom0, stock RPMs), after+regression fold (PR RPMs,
probe + qube), and a new third fold with the 32,752-domain exhaustion lines from dea665bf92 (shipped 4.19.6-7.fc41 leaks,
PR returns `-12` again). Dropped the 15-line Xen boot banner (VGA/e820/disc info) from the after fold; kept version and
build-id lines. Progress lines every 4,096 domains trimmed with a note; full logs linked.

### Preserved
Both proof permalinks (f6a22c2fc9, dea665bf92), versions (Xen 4.19.6, 4.19.6-7, dom0 kernel 6.18.64-1.qubes.fc41, SHAs
9a0e6ec386ae / efc337f0f399), KSM disclosure, untested scope (no bare-metal boot, exhaustion not via qubesd), 80 patches
apply with -F0, `Fixes QubesOS/qubes-issues#11354`, `Written with AI assistance.` last. No bold bullets, no em dashes,
no model names. Title `... [bug:mid]` unchanged (not in scope).
