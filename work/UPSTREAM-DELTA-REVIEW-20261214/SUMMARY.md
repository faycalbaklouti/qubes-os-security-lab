# Upstream delta review, 14 Dec 2026

Sixteen commits landed on the default branches of four audited repositories since 12 Dec 07:00 UTC. None of them gives a qube a new way to read or change another qube or dom0. Two are possible issues that affect availability only (`leads/`). Two of our open pull requests now conflict: QubesOS/qubes-core-admin#1006 and QubesOS/qubes-core-vchan-xen#49 (`vchan-49/REVISION-BRIEF.md`). Nothing of ours is obsolete or superseded.

Line numbers are at the new tips: qubes-core-admin e4f81ba169bc, qubes-core-vchan-xen 866285adb878, qubes-desktop-linux-manager 364dc8a94d3d, qubes-mirage-firewall 80bdb8849977. A PR number without a repository belongs to the repository of its row.

| Repo | Commit | What changed | Security relevance | Effect on our items |
|---|---|---|---|---|
| qubes-core-admin | `d51ff4a34de3` (#810) | Adds one log line when `QubesVM.start()` completes (`qubes/vm/qubesvm.py:1741`). | No security relevance. | None. |
| qubes-core-admin | `a51e30c2be43` (#810) | Renames the helper `_default_with_template()` to `default_with_template()` so `dispvm.py` can use it (`qubes/vm/qubesvm.py:271` and its users in that file, `qubes/vm/templatevm.py:180`, `qubes/tests/vm/qubesvm.py:214,225`). The "name protection" in the subject is the Python leading underscore. Nothing about qube names changes. | No security relevance. | None. No open PR or queued patch of ours uses the old name. |
| qubes-core-admin | `56b3b9414f65` (#810) | qubesd may now start a qube again after the qube asks for a reboot. New property `allowed_reboots` (0 never, N times, -1 always; `qubesvm.py:101-107,990-1001`), default from the template and then from the new global `default_allowed_reboots` = 0 (`qubes/app.py:1313-1321`). A counter `allowed_reboots_counter` (`qubesvm.py:1003-1009`) that the Admin API refuses to set or reset (`qubes/ext/admin.py:37-40,67-79`). Disposables with `auto_cleanup` refuse a non-zero value (`qubes/vm/dispvm.py:66-83,310-317`). The restart is at `qubesvm.py:1972-1975`. | Possible issue, with the next two rows: the stop handler calls `self._check_reboot_counter()` (`qubesvm.py:1952`), but the only method defined is `_check_and_increment_reboot_counter()` (`:1983`). See `leads/qubes-core-admin-56b3b9414f65.md`. Hardening note on the design: off by default, and the commit message itself warns that a reboot loop uses up volume revisions. | #1000, #1010, #1014, #1015, #1017, #1019, #1022, #1025, #1029 touch the same files. All merge cleanly, and their tests pass and fail the same on the merge as on the PR head. |
| qubes-core-admin | `465ea49ca823` (#810) | Passes the libvirt STOPPED detail down to `_domain_stopped_coro(detail)` (`qubesvm.py:1848-1849,1921-1939`). Only detail REBOOT counts as a reboot request (`:1951`). Stops missed during a libvirt reconnect are replayed as plain shutdowns (`qubes/app.py:1946-1950`). The constant comes from qubes-core-libvirt 12.8.0-2 (`0020-libxl-Propagate-reboot-stopped-reason.patch`). | Possible issue, same lead: this is the branch a guest reaches by asking Xen for a reboot. | None. |
| qubes-core-admin | `7b50ef36ef9c` (#810) | `<on_reboot>` is now `preserve` instead of `destroy` for every qube (`templates/libvirt/xen.xml:114`), so qubesd destroys a rebooting domain itself (`qubesvm.py:1958-1962`) and resets the cached xid only after that (`:1964-1966`). qmemman gets `save <domid>` and `claim <domid> <bytes>` to hold a rebooting qube's memory for up to 15 s (`qubes/tools/qmemmand.py:233-242`, `qubes/qmemman/systemstate.py:50,96-140`, `qubes/qmemman/client.py:47-51`, `qubesvm.py:1744-1788,2537-2558`). | Possible issue, same lead: anything that fails before `destroy()` leaves a shut-down domain behind while qubesd reports Halted. Hardening note: the qmemman socket is dom0-only, so the new commands take no guest input. As merged, `save_mem()` never succeeds (`systemstate.py:99` compares an int with a str). | #1006: its rebase must count a successful `claim` (`qmemmand.py:238-242`) as memory handed out, like a plain request. |
| qubes-core-admin | `4db39d6ce8a2` (#810) | Thousands separators in qmemman log lines (`qubes/qmemman/algo.py:75-276`, `qubes/qmemman/systemstate.py`). One slip: `info[0]["maxmem_kb"]` became `info["maxmem_kb"]` (`systemstate.py:102`), a TypeError once line 99 is fixed. | No security relevance. | #1006 now conflicts (one hunk in `systemstate.py`, around `is_balance_req_significant`). It needs a rebase and a new proof run. |
| qubes-core-admin | `12745f48887e` (#919) | When a disposable template's postponed template change is applied, halted disposables based on it switch to the new root volume at once, and running ones at their shutdown (`qubes/vm/appvm.py:46-58,79-101`). Fixes QubesOS/qubes-issues#11182. | No security relevance: only admin actions and power states feed this code. It removes a case where a halted named disposable kept booting the old template's root. `release4.3` has no postponed template change (`active_template`), so R4.3 is not affected. | None. #1000, #1015, #1025 share `qubes/tests/vm/dispvm.py`; merge and tests are clean. |
| qubes-core-admin | `085fd868ffdf` (#919) | Integration tests for the row above (`qubes/tests/integ/basic.py:51-181`, `qubes/tests/integ/dispvm.py:1360-1457`). | No security relevance. | None. |
| qubes-core-admin | `0f4b0adb5d56` | Merge of #919, same diff as the two rows above (`qubes/vm/appvm.py:46-58,79-101` and the tests). | No security relevance. | None. |
| qubes-core-admin | `0958ccbcef7a` (#1028) | Moves the REBOOT check inside the `try` (`qubesvm.py:1950-1956`). A libvirt Python module without the constant now fails the STOPPED waiter instead of leaving it pending. | Hardening note: with such a module every qube stop still skips `domain-stopped` and `domain-shutdown` (scratch check 2). Upstream knows this and accepts it for the upgrade window (discussion on #810 and #1028). | None. |
| qubes-core-admin | `e4f81ba169bc` | Merge of #1028, same diff as the row above (`qubes/vm/qubesvm.py:1950-1956`). Current tip. | No security relevance. | New base for our 20 open core-admin PRs on main. The queued `IF7-9855-pr-v2-spaced` and `EXP-U27-expire-after-suspend-pr` still name d6f47cb4; both patches apply cleanly here. |
| qubes-core-vchan-xen | `4a64dca06b52` (#48) | Where domctl works (dom0), each vchan opens its own xenstore connection, watches `@releaseDomain` and waits on it together with the event channel (`vchan/io.c:97-142,149-176,178-214`, called from `vchan/init.c:63,241`). `libvchan_fd_for_select()` returns an epoll fd (`io.c:443-444`). Blocking read, recv, send and write wait in the wrapper and fail once the peer is dying (`io.c:223-318`). Fixes QubesOS/qubes-issues#9884. | Possible issue, availability only: the wrapper checks the ring and then calls libxenvchan's blocking function, which reads the guest-writable indices again and can wait on the event channel alone (`io.c:249,273,291,317`; Xen 4.19.6 `tools/libs/vchan/io.c:249,269,325,342`). See `leads/qubes-core-vchan-xen-4a64dca06b52.md`. Otherwise a hardening change. | #49 conflicts in `vchan/io.c` and `vchan/libvchan_private.h`. Brief and compile-checked candidate in `vchan-49/`. |
| qubes-core-vchan-xen | `866285adb878` (#48) | Built against Xen 4.22 or newer the watch is `@releaseDomain/<domid>`, otherwise the plain one (`vchan/Makefile.linux:34-36`, `vchan/io.c:102-108,117`). | No security relevance. On Xen 4.19 (R4.3) every domain shutdown wakes every dom0 vchan once. | Same conflict as the row above. |
| qubes-desktop-linux-manager | `d667b3d2a483` (#367) | The disk space tray widget clears its cached qube list on each refresh (`qui/tray/disk_space.py:380`). | No security relevance. It runs in dom0 or the GUI qube and reads the Admin API only. | None. #363, #365, #366, #368 merge cleanly and don't touch this file. The queued `IF4-dlm-missing-device-rules-10896-spaced` is already based on 364dc8a. |
| qubes-desktop-linux-manager | `364dc8a94d3d` | Merge of #367, same diff as the row above (`qui/tray/disk_space.py:380`). | No security relevance. | None. |
| qubes-mirage-firewall | `80bdb8849977` (mirage/qubes-mirage-firewall#241, ours) | NAT and DNS source ports come from `Mirage_crypto_rng` through `Randomconv`, no longer from the unseeded `Random` (`my_nat.ml:20-21,34`). New build hash in `qubes-firewall.sha256:1`. | Hardening note: our own fix, squash-merged by palainp. No new path. | #241 is merged and #240 closed. palainp's #243 and #244, which we tested on 13 Dec, now conflict with main. They are his to rebase. |

## How the commit list was made

Three sources agree. The reflog of each clone's `origin/<default>` gives the value before and after every fetch since the sweep of 12 Dec 07:07 UTC (`raw/delta.txt`). GitHub's branch activity API, asked for all 204 default branches, shows pushes after the cutoff in the same four repositories with the same SHAs (`raw/activity.json`). `git log --since=2026-12-12T07:00Z` alone finds 13 of the 16: it misses the two vchan commits (committed 28 Nov, pushed 13 Dec 15:45Z) and the manager commit d667b3d2 (committed 11 Dec 23:06 UTC, merged 12 Dec 19:52Z).

`git ls-remote` for all 204 default branches matched the clones at 04:57Z and again at 05:47Z (`raw/freshness-recheck.txt`), so nothing landed while this lane ran.

## Possible issues

Both are unconfirmed on a live system. Neither shows a confidentiality or integrity effect, so under the Qubes threat model they are bugs, not security issues.

The first is in the reboot feature of qubes-core-admin#810. On main with qubes-core-libvirt 12.8.0-2, a qube that asks Xen for a reboot sends qubesd into a call to a method that does not exist. The domain stays in Xen as a shut-down, preserved domain, `domain-stopped` and `domain-shutdown` never fire, and qubesd reports the qube as Halted. This holds for every qube, not only for those with `allowed_reboots` set, because `on_reboot=preserve` is now in the common libvirt template. The repo's unit tests don't reach this path; a scratch test on the repo's own harness shows the AttributeError (`raw/aws2/logs/tests/scratch-tip.log`). R4.3 is not affected. Upstream's own integration tests (`qubes/tests/integ/misc.py:129-136`) should fail on the merged code, and marmarek wrote on #810 that he would schedule a full openQA run, so upstream may fix it before we do anything.

The second is a gap in the vchan death watch of qubes-core-vchan-xen#48. A peer that rewrites its ring indices between the wrapper's check and libxenvchan's own check can still park a dom0 blocking call in libxenvchan's wait, which doesn't see the watch. If the qube is then destroyed, that dom0 process stays blocked, which is the symptom of qubes-issues#9884 again. This is code reading only. It doesn't make anything worse than before #48.

## Hardening notes

| Note | Where | Why it matters |
|---|---|---|
| `on_reboot=preserve` also applies to qubes that never opted in. | `templates/libvirt/xen.xml:114` | Teardown after a guest reboot now depends on qubesd reaching `destroy()`. Rendering `preserve` only for qubes with `allowed_reboots` set would keep the old, toolstack-enforced teardown for everyone else. |
| The stop handler can end before it fires `domain-stopped` and `domain-shutdown`. | `qubes/vm/qubesvm.py:1950-1981` | Besides the undefined method: `save_mem()` raises when qmemman is unreachable (`:1758-1759`), `destroy()` raises when the domain is already gone, and the assert at `:1941` fires when `start()` or `remove_from_disk()` handled the stop first. `_domain_stopped_future` is never set any more, so the cancel at `:1493-1498` is dead code. After such an exit the cached xid stays (`:1095-1096`). |
| An opted-in qube can answer `qvm-shutdown` with a reboot and come back. | `qubesvm.py:1951-1975` | By design, and `qvm-kill` still ends it. Worth one sentence in the documentation PR QubesOS/qubes-core-admin-client#506. |
| Changing `default_allowed_reboots` fires `property-reset:allowed_reboots` with `name="netvm"`. | `qubes/app.py:2087` | Clients drop the cached `netvm` instead of `allowed_reboots`. Cosmetic. |
| The same Set/Reset check on `PROHIBITED_PROPERTIES` exists twice. | `qubes/ext/admin.py:67-79,95-107` | Harmless duplicate left by the rebase. |
| qmemman never reserves memory for a rebooting qube. | `qubes/qmemman/systemstate.py:99,102`, `qubesvm.py:1786-1788` | `save_mem("12")` returns False, `save_mem(12)` raises TypeError (scratch test). The restart then asks for memory the normal way, so the feature is inert, not harmful. |
| Each dom0 vchan now holds a second xenstore connection, a watch and an epoll fd. | `vchan/io.c:112-133` | On Xen before 4.22 every domain release event wakes every dom0 vchan. marmarek saw spinning qrexec-daemons and one early daemon exit while reviewing #48 and could not reproduce them later. A lane that verifies the vchan lead should also try those. |

## Our open pull requests

Checked with `git merge-tree` against the new tips and, for core-admin, by running each PR's own test files on the PR head and on the merge (`raw/aws2/logs/mergecheck.txt`, `raw/aws2/logs/runtests.out`).

| PR | Merge into the new tip | Its tests on the merge | What to do |
|---|---|---|---|
| core-admin#997, #1026 | clean | no test files (policy only) | nothing |
| core-admin#999 | clean | 59 passed, same as the head | nothing |
| core-admin#1000 | clean | 44 passed (head 40, plus upstream's 4 new tests) | nothing |
| core-admin#1006 | conflict in `qubes/qmemman/systemstate.py` | not run | rebase and new proof, see below |
| core-admin#1007 | clean | 15 passed | nothing |
| core-admin#1010 | clean | 5 passed | nothing |
| core-admin#1011 | clean | 30 passed, 1 skipped | nothing |
| core-admin#1014 | clean | 56 passed, 4 failed; the same 4 fail on the head (they need loop devices) | nothing |
| core-admin#1015 | clean | 52 passed (head 48) | nothing |
| core-admin#1016 | clean | 4 passed | nothing |
| core-admin#1017, #1019, #1022 | clean | 266 passed, 34 failed; the same 34 fail on the heads and on plain main in this container | nothing |
| core-admin#1018 (base `release4.3`) | clean, although `release4.3` moved by 62 commits | docstring only | nothing; the five table rows it restores are still missing at d092db8b |
| core-admin#1021 | clean | 57 passed | nothing |
| core-admin#1023 | clean | 23 passed | nothing |
| core-admin#1024 | clean | 17 passed | nothing |
| core-admin#1025 | clean | 58 passed (head 54) | nothing |
| core-admin#1029 | clean | 69 passed, 4 failed; the same 4 fail on the head | nothing |
| core-admin#1030 | opened at 05:39Z on e4f81ba1 | not run | nothing |
| core-vchan-xen#49 | conflict in `vchan/io.c`, `vchan/libvchan_private.h` | no automated tests in the repo | revise in place, `vchan-49/REVISION-BRIEF.md` |
| desktop-linux-manager#363, #365, #366 | clean | not run, no shared file | nothing |
| desktop-linux-manager#368 | already based on 364dc8a | not run | nothing |

No merge adds a second test method with an existing name (checked with an AST scan of every test file a PR touches).

### core-admin#1006

No rebase lane has started yet (no lane dir). The textual conflict is one hunk: upstream changed the debug line of `is_balance_req_significant()` and our PR reworks that function (`raw/pr1006-merge-conflict.diff`). The rebase also has three points that git doesn't flag.

Our PR sets `got_memory` only after a plain memory request (`qubes/tools/qmemmand.py`, the `isdigit()` branch). Upstream's new `claim` command also frees memory for a domain that is about to appear, so it needs the same flag, or the domain list isn't refreshed when that client disconnects.

Upstream calls `release_unclaimed_mem()` at the start of `do_balance()` (`qubes/qmemman/systemstate.py:569`). Our PR can postpone a balance by up to 5 s. The release of an unclaimed reservation must not wait behind that postponement by more than that.

Our 996 lines of new tests build `SystemState` and `DomainState` objects by hand. They need a run on the rebased tree, since upstream's `refresh_mem_actual()` now skips reserved domains (`systemstate.py:188-189`).

The proof numbers were measured on old main. Upstream didn't change the hot path beyond log formatting and the release call, so they probably hold, but the pushed head needs its own run on a host without KSM.

## Queued items

| Item | State after the delta |
|---|---|
| `EXP-U27-expire-after-suspend-pr` (core-admin, on hold, not before 14 Dec 21:00Z) | The manifest names main d6f47cb4. The patch applies cleanly on e4f81ba1, and the variant on top of #999 applies on e4f81ba1 plus #999 (`raw/queued-apply.txt`). No file overlaps with the delta. Its live proof ran on qubes-core-dom0 4.3.53; `release4.3` is now 4.3.55 and the patch still applies there (`raw/release43-checks.txt`). The verification lane should record the installed version before its live run. |
| `IF7-9855-pr-v2-spaced` (core-admin, held for pacing) | Names main d6f47cb4. Applies cleanly on e4f81ba1, no file overlap. On `release4.3` it applies with a 3-way merge, before and after 4.3.55, which changed `qubes/storage/zfs.py` (933fbe7e). The judge's own re-run of `TC_10_ZFSPool` before posting covers the rest. |
| `IF4-dlm-missing-device-rules-10896-spaced` (desktop-linux-manager) | Already based on 364dc8a. Nothing to do. |
| mirage firewall items | All posted or held earlier; none pending. |
| core-vchan-xen | No queue item exists. The brief in `vchan-49/` is the input for a revision lane. |

## Other branches that moved

`release4.3` of qubes-core-admin moved from a1bc31ab89 to d092db8bd9 on 12 Dec (62 commits, tags v4.3.54 and v4.3.55). It is not a default branch, so it is not in the table. 43 commits are patch-identical to commits on main. Of the 14 adapted backports, 8 add and remove the same lines as their main originals, and 5 differ only in tests, packaging or a type annotation (`raw/release43-backport-compare.txt`). One differs in behaviour: bf614886 escapes two of the five `domain-start-failed` sites that carry exception text, while main escapes all of them in one helper. The same batch runs qubesd in the C.UTF-8 locale (9b1eb9ec), which makes non-ASCII text at the other three sites unlikely. Two of our fixes are in this batch: core-admin#1005 (merged into `release4.3` on 12 Dec 18:13Z) and the cherry-pick of core-admin#1009. Labs need qubes-core-dom0 4.3.55 before the next live claim on core-admin code.

`main-staging` of qubes-desktop-linux-menu holds one new commit (3ecbd21, "Fix arguments to do_activate()") that is not on main yet. We have no open PR there.

## Tests that back these judgements

| What ran | Where | Result |
|---|---|---|
| qubes-core-admin unit tests (`qubes/tests/vm`, `app.py`, `api_admin.py`, `ext_admin.py`, `qmemman.py`) on d6f47cb4 and on e4f81ba1 | aws2, container from the Qubes CI image (digest sha256:01037ac4..., Fedora 45, Python 3.15.2, pytest 9.1.1) | Base 540 passed, 38 failed. Tip 548 passed, 38 failed. The same 38 fail on both: 34 device tests find no `testclass` device class in this container (for example `no such method: 'admin.vm.device.testclass.Available'`), and 4 need loop devices. The 8 new upstream tests pass. |
| Each PR's own test files on the PR head and on the merge into e4f81ba1 (16 PRs) | same | Identical failures on head and merge for every PR. |
| Scratch tests of the stop path and of `SystemState.save_mem()` at e4f81ba1, on the repo's own test helpers | same | 8 passed; they assert the behaviour described in the lead (`raw/aws2/scripts/scratch/`). |
| Build of upstream vchan 866285a and of the #49 candidate | aws, Fedora 44 container, gcc 16.2.1 and clang 22.1.8, xencontrol 4.21.0, the repo's `-Wall -Wextra -Werror` | All build (`vchan-49/candidate-build.log`). Nothing was run on Xen. |

Upstream's own Codecov status on e4f81ba1 says 29.56% of the merged diff is covered by unit tests, which fits: no unit test reaches the reboot branch or the qmemman commands.

## What this lane did not do

Nothing ran on a live Qubes or Xen system, and no integration test ran. KSM was on at aws2; no timing or memory figure is claimed. The 62 `release4.3` commits were compared with their main originals, not reviewed line by line. The mirage firewall and manager changes were read, not executed: neither repository has a test that covers the changed lines. lore.kernel.org sits behind a bot check, so replies to our xen-devel patch for #49 were not read here.

aws2 refused our ssh key for about a quarter of an hour (roughly 05:31Z to 05:46Z) and then accepted it again. I don't know why; my last commands there before that were read-only.

Nothing was posted, pushed or commented. The audited clones under `/srv/qubes-lab/repos` were only read. Scratch on aws2 (`/srv/qubes-lab/runs/UPSTREAM-DELTA-REVIEW-20261214/`) is down to its logs and scripts, which are also copied to `raw/aws2/`.

## Files

- `leads/qubes-core-admin-56b3b9414f65.md`, `leads/qubes-core-vchan-xen-4a64dca06b52.md`
- `vchan-49/REVISION-BRIEF.md`, `vchan-49/candidate-rebase-on-866285a.patch`, `vchan-49/resolved/`, `vchan-49/candidate-build.log`, `vchan-49/rebase-conflict.diff`
- `raw/diffs/` (the 16 commits), `raw/delta.txt`, `raw/activity.json`, `raw/freshness-recheck.txt`
- `raw/aws2/logs/` (merge checks, test logs), `raw/aws2/scripts/` (drivers and scratch tests)
- `raw/pr1006-merge-conflict.diff`, `raw/queued-apply.txt`, `raw/release43-checks.txt`, `raw/release43-backport-compare.txt`
- `scripts/` (everything that produced the above)
