# QubesOS/qubes-core-admin#1006: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1006 ("perf(qmemman): do not re-balance surplus on every meminfo
update"), head `8b194aea68299f6d2bf55f207056e5f8ec62d998` (2 commits: tests, then the change, as asked in review),
base `main`. Tested 2026-12-12 13:56-14:20 UTC.

Evidence tier: live, bare metal, KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0; Xen does no page sharing). The whole
`main` qubes-core-dom0 package was installed: base = `main` `e27c86b6` (merge base), new = PR head, old = the
first PR head `221dc04d` (tested on 10 Dec; only for the raised-maximum case), all built as RPMs. qmemman was
restarted with each package. The machine is shared with other test lanes; 13 qubes were running in every window.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run

Four throwaway qubes (`memory` 400 MiB, `maxmem` 4000 MiB; m4 `maxmem` 2000 MiB). In m1-m3 `churn.py` allocates and
frees 85 MiB every second (checked running in each window). Arms in order base, new, base, new, old.

1. Core window: after 30 s warm-up, `rec.py` logs every xenstore write under `/local/domain/*/memory` for 240 s;
   `count.py` counts `memory/target` writes and balances (bursts of target writes less than 50 ms apart).
2. Raised maximum: m4 holds 1900 MiB (at its 2000 MiB maximum), then dom0 runs `qvm-prefs e2e-l1-m4 maxmem 4000`
   while the churn continues; `raise.py` polls m4's `memory/target` every 20 ms until it exceeds 2000 MiB.

| | base `e27c86b6` (2 windows) | PR head `8b194aea` (2 windows) |
|---|---|---|
| balances per 240 s | 1902, 1803 | 85, 22 |
| `memory/target` writes per 240 s | 21119, 20243 | 581, 168 |
| qmemman "Xen free ... too small" log lines per window | 233, 269 | 10, 1 |
| tracebacks | 0, 0 | 0, 0 |
| maxmem raised 2000 -> 4000 on a running qube: target above 2000 MiB after | 0.32 s, 0.39 s | 2.49 s, 2.28 s |

First PR head `221dc04d` (one run): target above 2000 MiB after 1.64 s. In every arm m4 then reached a 3984 MiB target
and the holder kept its 1856 MiB.

## Open point (why this record is marked NEEDS_ATTENTION)

The 8b194aea commit adds `is_balance_req_for_raised_max()` so that a balance using a maximum raised by dom0 is not
postponed. In this test the raised maximum was still picked up 2.3-2.5 s late (main: 0.3-0.4 s), inside the 5 s
interval but not immediately. The cause was not traced (qmemman logs at INFO level, and the raised-max decision is
logged at DEBUG). This needs a look before the PR's description promises immediate handling.

## Not covered

Memory pressure (qubes needing more than the host has), suspend/resume and preloaded disposables were not rerun
on this head (they were covered for 221dc04d in the earlier bare-metal run). Only two windows per arm on a shared
machine.

Files: `raw/run-1006.log`, `raw/1006/` (xenstore traces `rec-*.txt`, qmemman journals), `raw/run-1006-try1-nochurn.log`
(an earlier attempt where the churn processes did not start, kept for completeness), `raw/*.py`, `traces.md`.
