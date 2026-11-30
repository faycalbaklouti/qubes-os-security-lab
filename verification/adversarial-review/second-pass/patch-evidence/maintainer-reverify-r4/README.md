# Maintainer re-runs of the repaired patches (second review pass)

These runs were made by the maintainer, separately from the agents that repaired the patches, on 30 November 2026. "Before" means the code before the change with the new tests; "after" means the repaired branch.

| Patch | Run | Before | After | Tests failing only on the branch |
|---|---|---|---|---|
| `qubes-linux-kernel.patch` (9 commits) | [r4-reverify.log](r4-reverify.log) | 11 failed, 14 passed | 30 passed | 0 |
| `qubes-vmm-xen-r4.3.patch` (13 commits; every spec patch applied with `--fuzz=0`) | [r4-reverify.log](r4-reverify.log) | 15 failed, 9 passed | 24 passed | 0 |
| `qubes-core-agent-linux.patch` (13 commits), Python tests in 6 files | [r4-reverify.log](r4-reverify.log) | 15 failed, 33 passed | 40 passed | 0 |
| `qubes-core-agent-linux.patch` and `qubes-core-agent-linux-firewall-leaks.patch`: full `qubesagent/test_firewall.py` and `test_firewall_leaks.py` | [r4-reverify.log](r4-reverify.log) | n/a | 26 passed on each, `test_006_init` PASSED | n/a |
| `qubes-core-agent-linux.patch`, C tests (ASan + UBSan) | [r4-reverify.log](r4-reverify.log), [r4b-reverify.log](r4b-reverify.log) | tar2qfile 20 FAIL, gui-fatal 1 FAIL, vm-file-editor 2 FAIL (LeakSanitizer) | 26, 2 and 2 PASS | n/a |
| `qubes-gui-daemon.patch` (15 commits), per commit | [r4d-reverify.log](r4d-reverify.log), [r4e-reverify.log](r4e-reverify.log) | every commit's own tests fail on the code before it | they pass after it; whole suite at the tip: 32 PASS, 0 FAIL | n/a |
| `backports/qubes-gui-daemon-v4.3.19.patch` (2 commits) | [r4e-reverify.log](r4e-reverify.log) | commit 1: LeakSanitizer, 100000 bytes in 100 allocations; commit 2: 8 FAIL | 1 PASS; 13 PASS | n/a |

Notes:

- In the first run (`r4-reverify.log`) and in `r4b`/`r4c`, the gui-daemon harness did not build because build inputs from sibling Qubes repositories were missing (`qubes-gui-common`, `qubes-core-vchan-xen`, `qubes/pure.h`, `qubesdb-client.h`). `r4d` and `r4e` add them; those two runs are the gui-daemon evidence.
- For gui-daemon, "before" takes only the commit's production files from its parent, so each commit's own new tests run against the old code. Commit 1 adds a test hook to `xside.h`, so its "before" keeps `xside.h` and takes only `xside.c` from the parent (`r4e`).
- The scripts that made these runs are in this folder (`r4-reverify.sh` to `r4d-reverify.sh`).
