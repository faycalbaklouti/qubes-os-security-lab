# QubesOS/qubes-core-admin#1006 rebased onto main: end-to-end record

#1006 ("qmemman: do not re-balance surplus on every meminfo update") conflicted with main after ben-grande's
`7b50ef36` "Reserve domain memory on reboot" and `4db39d6c` "Ease reading large numbers with separators".
This record covers the rebased branch on main `e4f81ba1`: commit 1 `d5ecd3e8` (tests) and commit 2 with tree
`1f3fc017`. Commit 2 was built and tested as `c8ec85a1`; the commit queued for the push is `556875ea`, which has
the same tree and only a shorter commit message (signing changes the commit id again, not the tree).

With four test qubes and 22-26 GiB of Xen memory free, main rebalanced on nearly every meminfo update and rewrote
every qube's memory target each time: 762 and 770 rebalances and 3,812 and 3,860 `memory/target` writes per 240 s,
none of which changed a value. The branch made 0 rebalances in the same setup. Starting a qube with 85% of the
available memory, memory pressure, a raised maxmem and the reboot memory reservation work as on main.

## Results

All runs on one bare-metal Qubes OS 4.3.2 host, same boot (boot_id `3b9fd373`), KSM off. "First rebased head" is
`2b7c0adc`, which differs from the final tree only in when an unclaimed reboot reservation is released.

| Check | main `e4f81ba1` | this branch (tree `1f3fc017`) |
|---|---|---|
| Rebalances per 240 s, 4 test qubes, `m1`-`m3` churning 85 MiB/s | 762, 770 (run 1) | 0 (run 4); first rebased head 1, 1 (run 1) |
| `memory/target` writes per 240 s | 3,812, 3,860 | 0; first rebased head 5, 5 |
| Writes that changed a target value | 0, 0 | none; 0, 0 |
| `memory/meminfo` updates in the same windows | 763, 772 | 779; 767, 768 |
| Raised maxmem 2000 -> 4000 MiB during the churn: `qvm-prefs` call to target above the old maximum | 0.27 s, 0.44 s | 0.38 s; 0.35 s, 0.25 s |
| `m1` alone allocates 3000 MiB at once | 2944 MiB in 1.40 s (run 3) | 2944 MiB in 1.39 s (run 4) |
| Start `s1` with 85% of `qmemman-avail-mem` while `p1`-`p4` hold memory | 3 of 3, 9.0-9.1 s | 3 of 3, 9.0-9.2 s |
| Start `s1` with 130% of `qmemman-avail-mem` | refused after 0.1 s, "Not enough memory" | refused after 0.1 s, "Not enough memory" |
| `qmemman-avail-mem` after each `s1` shutdown | 10,111-10,298 MiB (10,309 before) | 10,308-10,333 MiB (10,411 before) |
| Memory pressure: `p1`-`p4` allocate 6500 MiB each at once | all allocated, `p4`'s allocator OOM-killed once; 25 balances in 91 s | all allocated, no OOM kill; 21 balances in 91 s |
| `m4` runs `reboot now`, no patch | not restarted after 80 s: `AttributeError` for `_check_reboot_counter`, old domain left in Xen as `---sr-` (run 3) | the same on the first rebased head (run 3) |
| `m4` runs `reboot now`, test-only patch on both | restarted after 4.6 s (churn) and 4.0 s (idle); `save` and `claim` answered OK (run 3) | restarted after 4.1 s (churn) and 4.4 s (idle); `save` and `claim` answered OK (run 4) |
| Unclaimed reservation (`save`, then the qube is killed): released after | 26.4 s and 20.7 s idle, 15.4 s with churn | 15.0 s, 15.0 s idle, 15.0 s with churn |

The 85% and 130% starts use 85% and 130% of the `qmemman-avail-mem` value read just before, so the absolute
sizes differ slightly between builds (8,762 and 8,849 MiB for 85%). The OOM kill under pressure happened once in one
run on main; one run is not enough to call it a difference between the builds.

Without the release timer, the first rebased head kept an unclaimed reservation on an idle host until the journal
was captured about 75 s later, because no balance came after the 15 s expiry (`raw/run3/logs3/run3.log`,
`X rbprfix-idle-2`). The final tree releases it at the expiry in all three tries.

## Must keep working

Checked on the final tree, each against main on the same host:

1. A qube that needs memory fast still gets it at once (`m1` allocating 3000 MiB).
2. Starting a qube near the memory limit works, and a start beyond it is refused (`s1` at 85% and 130%).
3. Memory freed by a shutdown is counted in `qmemman-avail-mem` again (read after each `s1` shutdown).
4. Balancing under memory pressure (`p1`-`p4`, 6500 MiB each).
5. A raised maxmem on a running qube reaches it.
6. A qube rebooting itself keeps its memory and starts again, and an unclaimed reservation is released.

## Unit tests and lint

| Check | Result |
|---|---|
| `pytest qubes/tests/qmemman.py`, commit 1 on main | 15 passed |
| ... final head | 48 passed |
| ... final head's tests with main's `qubes/qmemman` and `qmemmand.py` | 33 failed, 15 passed |
| ... final head's tests with the first rebased head's code | 2 failed (`test_024_reservation_expiry_does_not_delay_postponed_balance`, `test_003_unclaimed_reserved_memory_released_on_time`), 46 passed |
| ... final head without `got_memory = True` after a successful `claim` | 1 failed (`test_020_domain_list_refresh_only_after_memory_for_new_domain`), 47 passed |
| Full suite (`pytest qubes/tests`, no `integ`) | main 415 passed, final head 456 passed; 790 failures and errors on both, identical lists |
| pylint 4.0.5, CI command | 10.00/10, 0 messages, on main and on the final head |
| `black -l80 --check` 26.5.1 | 134 files would be left unchanged |
| mypy 1.18.2, CI flags | no issues found in 63 source files |

The 790 failures come from the container (no dom0, no LVM pool); the lists are the same on main, commit 1 and both
heads (`unit/full-suite/`). Output: `unit/unit-recheck.log` (latest run), `unit/unit-arms-v2.log` (full suite,
pylint, black, mypy), `unit/pylint-ci.log` (main). In file names, `v2` is the final head and `c2` the first rebased
head.

## Tested builds

`qubes-core-dom0` RPMs built with `rpm_spec/core-dom0.spec.in` in a Fedora 41 container (`build/build-core-dom0.sh`),
installed with `rpm -Uvh --oldpackage --replacepkgs`, then qubesd restarted. SHA-256 of each RPM:
`build/core-dom0-rpms.txt`.

| Release tag | Source | Used in |
|---|---|---|
| `rbmain` | main `e4f81ba1` | runs 1 and 3 |
| `rbmainfix` | main + `build/test-only-reboot-fixes.patch` (`90e20c50`) | run 3, reboot |
| `rbpr` | first rebased head `2b7c0adc` | runs 1 and 3 |
| `rbprfix` | `2b7c0adc` + the same patch (`d3ca60ca`) | run 3, reboot |
| `rbpr2` | final tree `1f3fc017` (`c8ec85a1`) | run 4 |
| `rbprfix2` | `c8ec85a1` + `build/test-only-reboot-fixes-on-branch.patch` (`9c5adc6b`) | run 4, reboot |

Each run logs the SHA-256 prefix of the installed `systemstate.py`, `qmemmand.py` and `qubesvm.py`. They match the
files of the source commits:

| Commit | `systemstate.py` | `qmemmand.py` | `qubesvm.py` |
|---|---|---|---|
| `e4f81ba1` main | `a541854a8dd2` | `5c0d580d3414` | `610d8cf35822` |
| `90e20c50` main + patch | `e650fef14ed6` | `5c0d580d3414` | `d54921ea0c16` |
| `2b7c0adc` first rebased head | `79e84aeb8922` | `f3f81c7db0e2` | `610d8cf35822` |
| `c8ec85a1` final tree | `8af07b933d25` | `f3f81c7db0e2` | `610d8cf35822` |
| `9c5adc6b` final tree + patch | `0ddf8226b037` | `f3f81c7db0e2` | `d54921ea0c16` |

Two things in main needed work-arounds to test it on R4.3:

- main's qubesd uses `libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT`, which R4.3's libvirt 10.5.0-3 doesn't have. All
  builds ran on R4.3's libvirt 10.5.0-3 rebuilt from the signed SRPMs with qubes-core-libvirt patch
  `0020-libxl-Propagate-reboot-stopped-reason.patch` (`build/libvirt-build.sh`, `build/libvirt-rb1006-rpms.sha256`).
- main's reboot path doesn't reach qmemman. `_domain_stopped_coro()` calls `self._check_reboot_counter()`, which
  doesn't exist (the method is `_check_and_increment_reboot_counter()`). `SystemState.save_mem()` compares the int
  domid from Xen with the str domid from the qmemman socket, then indexes the result list as a dict. The check is
  `unit/check-main-reboot-bugs.py` with output `unit/main-reboot-bugs-unit.txt`. The `*fix` builds add the same
  3-line test-only patch to main and to the branch, so the reboot checks compare like with like. The patch is not part
  of #1006. With it, qmemman logs a "Logging error" on every release (`releasing reserved domain %d` gets a str); that
  line is the same on main and on the branch.

The qubesd tracebacks in the run logs are all `admin.vm.device.webcam.Attached` "no such method" errors from the R4.3
GUI tools talking to main's qubesd: 8 in the regression checks on main and 8 on the branch, 1 per reboot check.

Restored afterwards: the signed `qubes-core-dom0-4.3.53-1.fc41` and stock libvirt 10.5.0-3 (`build/stock-rpms.sha256`);
`rpm -V` shows the same two pre-existing lines as before the first install, `/etc/qubes/qmemman.conf` matches its
backup, and `qubes.xml` has no property names the stock version didn't have (`raw/run4/rpmV4.after`,
`raw/run4/props4.after`, end of `raw/run4/logs4/run4.log`).

## Environment

Bare-metal Qubes OS 4.3.2 (R4.3), Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.66-2, 6 CPUs,
32,658 MiB, KSM off (`/sys/kernel/mm/ksm/run` = 0), dom0 4,080 MiB, stock `qmemman.conf` (log level DEBUG only in
the reboot checks). Throwaway AppVMs on `fedora-44-xfce` with no net qube (`scripts/setup.sh`): `m1`-`m3`
400/4000 MiB run `churn.py` (allocate and free 85 MiB every second), `m4` 400/2000 MiB is the qube for the raised
maxmem and reboot checks, `p1`-`p4` 400/8000 MiB hold memory, `s1` is the qube started near the limit. On the shared
host their names are `e2e-rebase-1006-<name>`. Other lanes' qubes may have been running on the host.

Excerpts of these logs in the PR use short names: the qube prefix `e2e-rebase-1006-` is dropped, the release tags
are shortened (`rbmain` to `main`, `rbmainfix` to `mainfix`, `rbpr` to `pr-first`, `rbprfix` to `pr-first-fix`,
`rbpr2` to `pr`, `rbprfix2` to `prfix`, libvirt's `rb1006` to `p0020`) and the host name is removed. The raw logs here
keep the original names.

## Runs

- Run 1 (06:31-06:52 UTC): four 240 s windows alternating main and the first rebased head, a raised maxmem after each
  (`raw/run1/logs/run.log`, xenstore records `rec-C-*.txt`, value check `raw/run1/target-value-changes.txt`).
- Run 3 (10:03-10:39 UTC): regression checks on main and the first rebased head, the reboot checks with and without
  the test-only patch, unclaimed reservations (`raw/run3/logs3/run3.log`, journals and records next to it).
- Run 4 (10:49-11:08 UTC): the same checks and one 240 s window on the final tree (`raw/run4/logs4/run4.log`).

Run 2 was a second script queued for the host lock; it timed out without running anything.

Run 1 stalled at 06:52 UTC, after its four windows. The rpm scriptlet of the next package swap restarted qubesd 2 s
after `qvm-shutdown --wait` had returned for the test qubes, while qubesd was still committing their volumes
(`raw/run1/logs/qubesd-journal-0652-stall.txt`). The new qubesd then waited in its startup clean-up: the `vm-pool`
thin pool had been left suspended, and the next `lvrename` blocked in `dm_suspend`. `dmsetup resume` of the pool at
09:59 let the renames and the qubesd startup finish within 5 s (`raw/run1/logs/recovery.log`). Runs 3 and 4 wait for
the volume commits to finish before every package swap. The stall is not related to the change.

## Not covered

Laptops, suspend, PCI qubes, HVM qubes with a stub domain. R4.3's own qubesd: release4.3 (`d092db8b`) has no reboot
reservation, so commit 1 cherry-picks onto it cleanly and commit 2 conflicts in `systemstate.py` and `qmemmand.py`.
R4.3's stock qmemman rebalances the same way; an earlier bare-metal run measured 1,203-1,283 rebalances per 240 s for
`qubes-core-dom0-4.3.53` ([results](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/c233182a59e0bd79dc2979fceb0cf6233b946b89/bare-metal/qmemman/RESULTS.md)).
The reboot reservation could only be exercised with the test-only patch. The final tree's rebalance count comes from
one 240 s window; the first rebased head, identical on that path, gave the two windows that alternated with main.

## Files

`scripts/` (`setup.sh`, `run.sh` for run 1, `run3.sh`, `run4.sh`, helpers in `bin/`), `build/`, `unit/`,
`raw/run1/`, `raw/run3/`, `raw/run4/`. `traces.md` holds the folded traces planned for the PR body (with the short
names above), `tested-paragraph.md` its verification paragraph.
