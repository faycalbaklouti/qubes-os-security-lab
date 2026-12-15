# L1-1006: maxmem-raise latency in core-admin#1006 (12 Dec 2026)

Verdict: expected behaviour of the PR, not a bug in `is_balance_req_for_raised_max()`. No code change.

## Root cause

qmemman only runs `do_balance()` when a qube writes `memory/meminfo` (or a VM start's `do_balloon()` ends); nothing
watches `memory/hotplug-max`, on `main` or with the PR. `refresh_mem_actual()` reads the new `hotplug-max` at the
start of the next balance. With the PR that balance is never postponed: in 8/8 traced PR raises the first
`do_balance()` after the `hotplug-max` write logged `dom <m4> is below pref, allowing balance` and set the target to
4000 MiB.

On `main`, every balance re-targets every qube; the ballooning transients make qubes post new `meminfo` values
(`meminfo-writer` uses `current_kb - Buffers - Cached - MemFree`), so `main` sustains ~16 `meminfo` updates/s even
with the test qubes idle, and any change is seen within ~0.1 s. The PR removes that loop (its purpose), leaving
0.8-3 updates/s here and 1.1 / 0.1 per s in L1's `8cedad9` windows (mean wait to the next update 2.7 s / 17 s).
L1's 2.3-2.5 s raises are that wait; no VM start or qmemman warning was logged at those times.
Three of my PR raises were further delayed by another lane's VM start holding `GLOBAL_LOCK` (same on both versions).

## Bare-metal numbers (perf2bm, KSM off, boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da)

Time from dom0's `hotplug-max` write to m4's `memory/target` above the old max:

| scenario | main e27c86b6 | PR 8b194aea |
|---|---|---|
| 3 qubes cycling 85 MiB/s | 0.416, 0.841, 0.597, 0.379 s | 0.840, 1.989*, 0.752, 0.641 s |
| other qubes idle | 0.402, 0.434, 0.386, 0.377 s | 0.572, 1.306*, 2.403*, 1.059 s |
| meminfo updates/s before the raise | 6-16 | 0.8-3.2 |

`*` another lane's qube start held qmemman's lock.

## Outputs

- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88443f992c00b8c7893198cedc721d467d31629e/proofs/QubesOS__qubes-core-admin__1006-maxmem-latency/README.md
- Planned PR body: `pr-body.md`; traces spec for `add_traces.py`: `add-traces-1006.json` (tracker 88443f9; includes
  L1's 8 blocks from 8cedad9 plus 4 maxmem blocks). Supersedes `L1-e2e-dom0/planned/add-QubesOS__qubes-core-admin__1006.json`
  (its insert_text states 2.3-2.5 s without the explanation).
- Queue manifest: `JUDGE-QUEUE/items/L1-1006-pr-body.json`.
- Host restored: stock qubes-core-dom0-4.3.53 (`rpm -V` clean), `/etc/qubes/qmemman.conf` identical to the backup,
  `SWAP.log` start/end lines written, all `e2e-l11006-*` qubes removed.

## Optional follow-up (not done)

A xenstore watch on `memory/hotplug-max` in `XSWatcher` would apply a raise without waiting for a `meminfo` update,
on `main` too (dom0-written key; the qube can't write it). Kept out of #1006 to keep it to one change (rule 7e).
