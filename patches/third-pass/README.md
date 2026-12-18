# Third-pass patches of 2 December 2026

This folder is a record of the third-pass patches for Linux 6.18, Xen 4.19 and Qubes OS components, as they stood on 2 December 2026. They are `git format-patch` series. Don't use them. On 5 December 2026 the replacement patches in [`patches/verified/`](../verified/README.md) superseded this folder.

> [!WARNING]
> Patches [03](03-qubes-core-admin-firewall-restore-devices.patch), [04](04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch), [05](05-qubes-core-agent-linux-firewall-and-nftables.patch) and [08](08-qubes-desktop-linux-common-appicons-traversal.patch) are [withdrawn](../WITHDRAWN.md), and their links now hold a warning instead of a diff. The other patches still need their own review, a supported build, tests on release 4.3 and, where it applies, a live test.

## Replacements and upstream fixes

The replacement patches in `verified/` were rebuilt, compiled with `-Werror` and tested on `main` and `release4.3`. That folder has 405 verified patch files in all, [`post-saturation/`](../verified/post-saturation/README.md) and [`expansion/`](../verified/expansion/README.md) included. Live and nested-Xen runs after the fixes are in [Traces 26 to 56](../../traces/README.md).

Upstream fixes:

- The border bug of patch 02 (#11316) is fixed in `qubes-gui-daemon` v4.3.20 of 5 December 2026, shipped in QSB-128. That day v4.3.20 was in R4.3 `current-testing` and `security-testing`, while `current` had `4.3.18-1.fc41`.
- The QubesDB header bug of patch 06 (H09-01, #11322) is fixed by [qubes-core-qubesdb#86](https://github.com/QubesOS/qubes-core-qubesdb/pull/86), which is merged. The fix is in `qubes-db` 4.3.4.
- The blkback bug of patch 01 (H10-01, #11315) is fixed by the Linux fix that Qubes shipped in [QSB-129](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-129-2026.txt).


## What each patch was, on 2 December 2026

| Patch | Findings | State on 2 December |
|---|---|---|
| [01](01-linux-xen-blkback-and-events-uaf.patch) blkback and event channels | H10-01 | Don't deploy: mock test only, and it leaks a reference |
| [02](02-qubes-gui-daemon-override-redirect-border-and-invariants.patch) GUI daemon border | H03-01 to H03-04 | Applies to `main` only; mocks and unit tests |
| [03](03-qubes-core-admin-firewall-restore-devices.patch) core admin | H05A, H05B | Withdrawn |
| [04](04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch) restore and templates | H05B-02, H08-01 | Withdrawn |
| [05](05-qubes-core-agent-linux-firewall-and-nftables.patch) NetVM firewall | H12-01 to H12-04 | Withdrawn |
| [06](06-qubes-core-qubesdb-zero-init-qdb-hdr.patch) QubesDB header | H09-01 | The strict build is blocked |
| [07](07-qubes-core-qrexec-policy-fixes.patch) qrexec policy | H02-01 to H02-04 | Unit tests fail before and pass after |
| [08](08-qubes-desktop-linux-common-appicons-traversal.patch) appicons | H05B-03 | Withdrawn |
| [09](09-xen-4.19-physmap-add-page-m2p-race.patch) Xen physmap | H10-02 | Sanitizer test fails before and passes after |
| [10](10-qubes-app-u2f-ctap-validation.patch) U2F CTAP | H07-CAND-01 to -03 | Unit tests fail before and pass after |

### What the old checks do and don't show

Passing these checks didn't establish that a patch was safe. Each remaining change needs its own independent review, a supported build and, where it applies, a live test.

- `git apply --check --whitespace=warn` against the exact clean snapshot of the upstream HEAD, with zero warnings and zero fuzz
- `git am` on a clean clone of the upstream snapshot
- Automated regression tests that fail before the fix and pass after it: C with `-Wall -Wextra -Werror -fsanitize=address,undefined` or Clang MemorySanitizer, Python `unittest` and `pytest`, Xvfb X11 rendering tests, `nft -c -f -` syntax checks and Linux kernel `netns` packet tests, plus the upstream test suites where they exist

[`verification.log`](verification.log) has the full commands and their test output.

### 01: Linux blkback and event channel use-after-free

[`01-linux-xen-blkback-and-events-uaf.patch`](01-linux-xen-blkback-and-events-uaf.patch) fixes H10-01 in Linux `6.18.63` and `6.18.64`, in `drivers/block/xen-blkback/xenbus.c` and `drivers/xen/events/events_base.c`. `git apply --check` passes on `linux-full` and `linux-6.18.63`, and `git am` passes. It was tested only with a standalone userspace mock, `test_h10_01_blkback_xendev_uaf.c`, not with Kbuild: the mock fails before the fix and passes after it. Don't deploy it as it is: `rebind_evtchn_irq(..., NULL)` at `events_base.c:1763` leaks the `info->u.interdomain` reference on resume, and the patch was never built or booted.

### 02: GUI daemon override-redirect border and invariants

[`02-qubes-gui-daemon-override-redirect-border-and-invariants.patch`](02-qubes-gui-daemon-override-redirect-border-and-invariants.patch) fixes H03-01 to H03-04 in `qubes-gui-daemon` at `9d1dc9648e7f`, in `gui-daemon/xside.c` and `qubesguidaemon/mic.py`. `git apply --check` and `git am` pass on `main` only: `mic.py` fails on `v4.3.18` and `v4.3.19`. It was tested with standalone mocks and `mic.py` unit tests, not with a built `qubes-guid` binary:

| Finding and test | Before | After |
|---|---|---|
| H03-01, Xvfb mock | 0/1264 | 1264/1264 |
| H03-02, Xvfb mock | (-2,0) | (0,28) |
| H03-03, MSan | fails | passes |
| H03-04, `mic.py` unit tests | 2 FAIL | 2 PASS |

It misses the early return for `g->screen_window` (`xside.c:2539-2543`).

### 03: core admin bundle (withdrawn)

[Patch 03](03-qubes-core-admin-firewall-restore-devices.patch) is withdrawn, and its public link is a warning, not a safe fix. Its [archived original](withdrawn/03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch) bundles device behavior that the answer on [#11323](https://github.com/QubesOS/qubes-issues/issues/11323) showed to be intended. It may make `qubesd` crash at start on existing duplicate IPs, and its expiry timer fails in the real case after a restart. The historical `git am` pass only applied the unsafe original. Its tests targeted models and selected methods and missed the regressions at start and reload. H05A-01, H05A-02, H05A-05, H05B-01 and H05B-02 each need a new independent patch for `qubes-core-admin`, tested on `main` and `release4.3`. H05A-03 and H05A-04 were retracted.

### 04: restore and template bundle (withdrawn)

[Patch 04](04-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch) is withdrawn, and its [original bytes](withdrawn/04-UNSAFE-qubes-core-admin-client-paranoid-restore-and-qvm-template.patch) are archived. It covered H05B-02 and H08-01. It doesn't apply: the safety of its cleanup, and of the next restore after it, is unproved, and it bundles unrelated template code. Passing mock tests didn't establish that real restores or template updates were safe. See the [bounded report for #11317](../../verification/maintainer-triage/11317-bounded-restore-observation.md).

### 05: NetVM firewall bundle (withdrawn)

[Patch 05](05-qubes-core-agent-linux-firewall-and-nftables.patch) is withdrawn, and its [original](withdrawn/05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch) is archived. It targeted `qubes-core-agent-linux` `main` and `release4.3`. It can break forwarding for containers and hotspots and leave a virtual DNS path unguarded. The old dry-run and model tests missed both regressions. H12-01 to H12-04 need a separate review, and the patch stays blocked until independent tests with real packets exist.

### 06: QubesDB header initialization

[`06-qubes-core-qubesdb-zero-init-qdb-hdr.patch`](06-qubes-core-qubesdb-zero-init-qdb-hdr.patch) fixes H09-01 in `qubes-core-qubesdb` at `0e21ba358084`, in `client/qdb-client.c`, `daemon/db-cmds.c`, `daemon/db-core.c` and `daemon/db-daemon.c`. `git apply --check` and `git am` pass. A supplemental `-Wall -Werror` and MSan test fails before the fix with `rc=1` and passes after it with `rc=0`.

The published `qdb_leak_e2e.c` now fails on leaked bytes instead of printing them and exiting `0`. [A new test log](../../verification/maintainer-triage/qubesdb-source-test-blocked-2026-12-02.txt) records the supplemental run on the real source: exit `1` before the fix and exit `0` after it. The required full-source compile with `-Wall -Wextra -Werror -fsanitize=address,undefined` fails on the same existing warnings in the unchanged upstream `daemon/db-cmds.c`, before and after. No warnings were hidden, and no live vchan test after the fix is saved. Don't call this a passed strict test or a test of a deployed package. A replacement patch was later tested live, before and after, in [Trace 26](../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt).

### 07: qrexec policy

[`07-qubes-core-qrexec-policy-fixes.patch`](07-qubes-core-qrexec-policy-fixes.patch) fixes H02-01 to H02-04 in `qubes-core-qrexec` at `662cbf08f743`, in `qrexec/policy/parser.py`, `qrexec/tools/qrexec_policy_exec.py` and `qrexec/tests/tools/qrexec_policy_exec.py`. `git apply --check` and `git am` pass. The Python `unittest` file `test_h02.py` fails before the fix, with `4/4` failures and `rc=1`. After the fix it passes, with `4/4` OK and `rc=0`. The upstream `pytest` suites of `parser.py` and `qrexec_policy_exec.py` give `126 passed, 42 subtests passed`.

### 08: appicons (withdrawn)

[Patch 08](08-qubes-desktop-linux-common-appicons-traversal.patch) is withdrawn, and its [original exact bytes](withdrawn/08-INCOMPLETE-qubes-desktop-linux-common-appicons-traversal.patch) are archived. It covered H05B-03. It doesn't apply on `release4.3` or on PR #81, and its strict regex rejected valid names. A [narrow candidate for review only](../../verification/maintainer-triage/candidates/11324/README.md), for `main` and `release4.3`, comes with tests of the real function before and after. There is no live chain through feature setting and restore after the fix.

### 09: Xen physmap and M2P race

[`09-xen-4.19-physmap-add-page-m2p-race.patch`](09-xen-4.19-physmap-add-page-m2p-race.patch) fixes H10-02 in Xen `4.19.6` at `b359f28`, in `xen/arch/x86/mm/physmap.c` and `xen/common/grant_table.c`. `git apply --check` and `git am` pass. Its test, `test_h10_02_xen_physmap_m2p_race.c`, is built with `gcc -Wall -Wextra -Werror -fsanitize=address,undefined -pthread`:

| Run | Result |
|---|---|
| Before the fix | `rc=1`: dom0 `M2P[17]` corrupted to `0xfffffffffffffffe`, `PTE=0x62` |
| After the fix | `rc=0`: returns `-EINVAL`, keeps `M2P[17]=5` and `PTE=0x5063` |

Xen moved `guest_physmap_add_page()` from `p2m.c` to `xen/arch/x86/mm/physmap.c` by 4.19.6. The `if ( !rc )` guard in `xen/common/grant_table.c` prevents failed transfers from publishing `GTF_transfer_completed`.

### 10: U2F CTAP validation

[`10-qubes-app-u2f-ctap-validation.patch`](10-qubes-app-u2f-ctap-validation.patch) fixes H07-CAND-01, H07-CAND-02 and H07-CAND-03 in `qubes-app-u2f` at `c3e581b080c4`. It changes `qubesctap/ctap2.py`, `qubesctap/protocol.py`, `qubesctap/client/qctap_proxy.py`, `qubesctap/ctap1.py` and `qubesctap/client/hidemu.py`. `git apply --check` and `git am` pass. The Python `unittest` file `test_h07.py` fails before the fix, with `3/3` failures and `rc=1`. After the fix it passes, with `3/3` OK and `rc=0`. The upstream `pytest` suite in `qubesctap/tests/` gives `73 passed`.

H07-CAND-04 is not in this patch. It covers low-severity items outside the QSB bar in another repository, `qubes-app-linux-split-gpg2`.

## Second-pass isolation

The third pass left the second-pass patch files in `patches/*.patch`, the advisories, the traces and the live Qubes VM state unchanged.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
