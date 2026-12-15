from common import *
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
readme = f"""# QubesOS/qubes-core-admin#1006: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1006 ("perf(qmemman): do not re-balance surplus on every meminfo
update"), head `8b194aea68299f6d2bf55f207056e5f8ec62d998` (2 commits: tests, then the change, as asked in review),
base `main`. Tested 2026-12-12 13:56-14:20 UTC.

Evidence tier: live, bare metal, KSM off in dom0 (`/sys/kernel/mm/ksm/run` = 0; Xen does no page sharing). The whole
`main` qubes-core-dom0 package was installed: base = `main` `e27c86b6` (merge base), new = PR head, old = the
first PR head `221dc04d` (tested on 10 Dec; only for the raised-maximum case), all built as RPMs. qmemman was
restarted with each package. The machine is shared with other test lanes; 13 qubes were running in every window.

Environment: {ENV}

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
"""
tested = """Tested on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6, KSM off) with the whole `main` qubes-core-dom0 built as RPMs, `e27c86b6` (merge base) and this head `8b194aea` alternating (base, new, base, new). With three qubes allocating and freeing 85 MiB every second, qmemman ran 1902 and 1803 balances per 240 s on main and 85 and 22 with this PR (`memory/target` writes 21119/20243 vs 581/168), with no tracebacks. When dom0 raised a running qube's maxmem from 2000 to 4000 MiB, its target went above 2000 MiB after 0.3-0.4 s on main and after 2.3-2.5 s with this PR. Raw logs, xenstore traces and traces: <PROOF_URL>"""
write("s1006", dict(dir="QubesOS__qubes-core-admin__1006", logs=[RAW + "logs/run-1006.log"], readme=readme, tested=tested,
      build=core_build("main e27c86b604addabc59b89ebac42cfe50f3fe2908 (PR merge base)", "qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm",
                       "8623ed01b110203539b56da20956fabe7846731a2933a2593d9c71294c7c23b3",
                       "PR head 8b194aea68299f6d2bf55f207056e5f8ec62d998 (old head 221dc04d: qubes-core-dom0-4.4.1-1.l1old1006, sha256 60ce7665c583c1a80a74a6de0e4fbc8eab33e67a2fa7ef58e8201684db14a63d)",
                       "qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm", "fd56fb06000dbe8a8fc9aaaa9f5f5bf896a23eccc332d2cc662f7dab73652c10",
                       "# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves)."),
      files=[[RAW + "logs/run-1006-try1-nochurn.log", "raw/run-1006-try1-nochurn.log"]] +
            [[RAW + "logs/1006/" + f, "raw/1006/" + f] for f in ("journal-base1.txt", "journal-base3.txt", "journal-new2.txt", "journal-new4.txt", "rec-base1.txt", "rec-base3.txt", "rec-new2.txt", "rec-new4.txt")] +
            [[RAW + "qm/" + f, "raw/" + f] for f in ("count.py", "raise.py", "churn.py", "hold.py")] + [[RAW + "run-1006.sh", "raw/run-1006.sh"]]))
