# An integration test for the Xen deferred-grant race

The new test in qubes-core-admin's integration tests failed in every run on kernels without the fix from [QubesOS/qubes-linux-kernel#1438](https://github.com/QubesOS/qubes-linux-kernel/pull/1438), and passed in every run with it. All runs used one bare-metal Qubes OS 4.3.2 machine. The test ran from the RPM built from the branch, with the runner of the repository. The maintainer asked on that PR for a test in the repository. [QubesOS/qubes-core-admin#1048](https://github.com/QubesOS/qubes-core-admin/pull/1048) adds it.

| Kernel in the test qubes | Runs | Test | Warnings in the first qube | Frees with a timer run in them, per run |
|---|---|---|---|---|
| 7.3.9-1, without the fix | 5 | failed in 5 | 85 in 794 cycles | 150 to 157 |
| 7.3.9-104, with the fix | 5 | passed in 5 | 0 in 800 cycles | 151 to 159 |
| 6.18.66-2, without the fix | 5 | failed in 5 | 38 in 792 cycles | 152 to 157 |

A run takes a little over three minutes, 195 to 203 s in these runs, of which three minutes are load.

## What the test does

The new test, `test_020_free_grants_still_mapped`, is in the class of `misc.py` that runs once with the default template. It starts two qubes without a net qube. The program `tests-data/free-mapped-grants` runs as root in both. In the first qube it allocates 16384 grants to the second qube, which maps them. Then it frees them with one `IOCTL_GNTALLOC_DEALLOC_GREF` call that starts 20 ms before the kernel's reclaim timer expires, while the second qube unmaps them from 0.2 ms after the expiry. It follows the timer through its `timer_start` and `timer_expire_entry` trace events, and repeats this for three minutes, once per timer run. dom0 caps the first qube at 5% of a CPU through libvirt, so that Xen can deschedule it between adding a grant to the deferred list and counting it.

The test fails when:

- either program exits with an error, with both programs' error output in the message;
- the timer never ran during a free, so the load never reached the window;
- the first qube's kernel log has a `WARNING` line in `gnttab_handle_deferred`, the regression itself.

A timer run during a free shows only that the load reached the window. Only the warning shows that the race happened. The test skips when a qube lacks the grant devices or the timer trace events. It also skips when `kernel.kptr_restrict` is 2, which hides the address of the timer function even from root. Whonix and Kicksecure templates set it.

## How it was run

The machine has an Intel Xeon E-2386G with 6 CPUs and SMT off, and 32 GiB of RAM. It runs Qubes OS 4.3.2 with Xen 4.19.6 (`xen-hypervisor` 4.19.6-7, credit2 scheduler), dom0 kernel 6.18.66-2, libvirt 10.5.0 and `qubes-core-dom0` 4.3.53. KSM is off (`ksm_run=0` in every `run.log`), so page merging doesn't change the timing. The dom0 boot ID was 7824a2b8-eb42-41a8-83e8-a7c58072aefd in every run. The test qubes are app qubes based on `fedora-44-xfce`, the host's default template.

- qubes-core-admin: commit 5dea2d7dc86c4971605de394f77ba008f77c7647 (tree 7ad3a99c1be148e4a95beef3f5f8f19aafd3cc15) on `main` fb2b66d8a11b8d11ded97decce978ce9b18c6f28. Built as the `qubes-core-dom0` RPM in a Fedora 41 container (`scripts/build.sh`). The test file and the helper in its payload have the same sha256 as the commit's blobs (`logs/build/rpm-payload.txt`, `scripts/expected.sha256`), and each run checked them before it started.
- The dom0 has `qubes-core-dom0` 4.3.53, so the test ran on the 4.3.53 source tree with the branch's `misc.py`. The tree also has two lines that `main` has or that this host needs (`scripts/harness-changes.diff`). One is the `qubes.tests.integ.misc` entry in `load_tests`. The other is a guard in the cleanup of the harness, which reads the name of the default net qube. This host has none, and without the guard the harness fails to clean up after every test (`logs/preliminary/noguard-base-020`).
- For each run, `scripts/window.sh` stopped qubesd, ran the test through `scripts/e2e_run.py`, and started qubesd again. The wrapper calls the main function of `qubes.tests.run` with the test name, as in `E2E_KERNEL=7.3.9-1.fc41 python3 e2e_run.py -v <test>`. It sets the VM kernel in the copy of `qubes.xml` that the test uses, so the default kernel of the host stayed at 6.18.66-2. It also puts the API sockets of the test in a folder of its own. So other programs that call qubesd while it is stopped get an error, instead of reaching the copy of `qubes.xml` in the test.
- The test qubes ran three kernels. 6.18.66-2 is the default one. 7.3.9-1 is the official `kernel-latest` package, whose signatures were checked before the install. 7.3.9-104 is our build of the PR head da2c23d0, with the same source and configuration as 7.3.9-1 apart from the patch and the release string ([its build record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d9837d689c013d09cf083ab45e4704e5642a6034/proofs/QubesOS__qubes-linux-kernel__gnttab-deferred-test/README.md)). The two 7.3.9 package sets were added for the runs and removed afterwards, and no installed package was replaced (`logs/host-changes.log`).
- Order: 7.3.9-1 and 7.3.9-104 alternated, five runs each, then five runs on 6.18.66-2, then the checks below. During each run a dom0 loop recorded the kernel image and the CPU cap of the first qube in `monitor.log`. The console log of that qube is in `vm1-console.log`.

`scripts/summarize.py` reads the records of each run. The console log gives the kernel that the first qube booted and the warnings. The log of the test gives the cycles and the frees with a timer run in them, and the dom0 loop gives the cap it saw first and last. A run counts only if its records are complete, it ran the files of the commit and it left no qube behind.

```text
$ scripts/summarize.py logs scripts/expected.sha256
ok  c618-1         6.18.66-2.fc41   booted 6.18.66-2.qubes.fc41.x86_64  195.084s cap 5 then 0 cycles  159 timer during free  154 warnings   6  FAILED (failures=1)  (Lists differ: ['[   12.625784] WARNING: CPU: 0 PID: 759 [619 chars]320)
ok  c618-2         6.18.66-2.fc41   booted 6.18.66-2.qubes.fc41.x86_64  195.250s cap 5 then 5 cycles  159 timer during free  155 warnings   5  FAILED (failures=1)  (Lists differ: ['[   33.110471] WARNING: CPU: 0 PID: 760 [508 chars]320)
ok  c618-3         6.18.66-2.fc41   booted 6.18.66-2.qubes.fc41.x86_64  195.758s cap 5 then 0 cycles  159 timer during free  157 warnings   7  FAILED (failures=1)  (Lists differ: ['[   39.521787] WARNING: CPU: 0 PID: 758 [730 chars]320)
ok  c618-4         6.18.66-2.fc41   booted 6.18.66-2.qubes.fc41.x86_64  195.156s cap 5 then 5 cycles  157 timer during free  153 warnings   9  FAILED (failures=1)  (Lists differ: ['[   20.221433] WARNING: CPU: 0 PID: 758 [952 chars]320)
ok  c618-5         6.18.66-2.fc41   booted 6.18.66-2.qubes.fc41.x86_64  195.686s cap 5 then 5 cycles  158 timer during free  152 warnings  11  FAILED (failures=1)  (Lists differ: ['[   21.268216] WARNING: CPU: 0 PID: 759 [1173 chars]32)
ok  c739-1         7.3.9-1.fc41     booted 7.3.9-1.qubes.fc41.x86_64    202.661s cap 5 then 5 cycles  158 timer during free  155 warnings  17  FAILED (failures=1)  (Lists differ: ['[   15.441516] WARNING: drivers/xen/gran[2039 chars]74)
ok  c739-2         7.3.9-1.fc41     booted 7.3.9-1.qubes.fc41.x86_64    195.445s cap 5 then 0 cycles  160 timer during free  150 warnings  17  FAILED (failures=1)  (Lists differ: ['[   20.253641] WARNING: drivers/xen/gran[2044 chars]75)
ok  c739-3         7.3.9-1.fc41     booted 7.3.9-1.qubes.fc41.x86_64    195.743s cap 5 then 5 cycles  159 timer during free  157 warnings  10  FAILED (failures=1)  (Lists differ: ['[   24.776177] WARNING: drivers/xen/gran[1178 chars]75)
ok  c739-4         7.3.9-1.fc41     booted 7.3.9-1.qubes.fc41.x86_64    194.709s cap 5 then 5 cycles  159 timer during free  156 warnings  19  FAILED (failures=1)  (Lists differ: ['[    9.788759] WARNING: drivers/xen/gran[2285 chars]75)
ok  c739-5         7.3.9-1.fc41     booted 7.3.9-1.qubes.fc41.x86_64    194.687s cap 5 then 5 cycles  158 timer during free  155 warnings  22  FAILED (failures=1)  (Lists differ: ['[    7.850455] WARNING: drivers/xen/gran[2654 chars]75)
ok  cfix-1         7.3.9-104.fc41   booted 7.3.9-104.qubes.fc41.x86_64  194.637s cap 5 then 5 cycles  160 timer during free  154 warnings   0  OK
ok  cfix-2         7.3.9-104.fc41   booted 7.3.9-104.qubes.fc41.x86_64  195.028s cap 5 then 5 cycles  160 timer during free  153 warnings   0  OK
ok  cfix-3         7.3.9-104.fc41   booted 7.3.9-104.qubes.fc41.x86_64  195.210s cap 5 then 5 cycles  160 timer during free  152 warnings   0  OK
ok  cfix-4         7.3.9-104.fc41   booted 7.3.9-104.qubes.fc41.x86_64  194.904s cap 5 then 5 cycles  159 timer during free  151 warnings   0  OK
ok  cfix-5         7.3.9-104.fc41   booted 7.3.9-104.qubes.fc41.x86_64  195.153s cap 5 then 0 cycles  161 timer during free  159 warnings   0  OK
ok  reg-base-020   6.18.66-2.fc41   booted -                             19.205s cap - then - cycles    - timer during free    - warnings   0  OK
ok  reg-head-020   6.18.66-2.fc41   booted -                             19.361s cap - then - cycles    - timer during free    - warnings   0  OK
ok  teardown-fix   7.3.9-104.fc41   booted 7.3.9-104.qubes.fc41.x86_64   62.690s cap 5 then 5 cycles    - timer during free    - warnings   0  FAILED (failures=1)  (Tuples differ: (1, 255) != (0, 0))
6.18.66-2 (no fix): 5 runs, test failed in 5, 38 warnings in 792 cycles
7.3.9-1 (no fix): 5 runs, test failed in 5, 85 warnings in 794 cycles
7.3.9-104 (#1438 build): 5 runs, test failed in 0, 0 warnings in 800 cycles
```

Every failure on the two kernels without the fix is the warning check. Its message lists the warning lines, at `gnttab_handle_deferred+0x2db/0x310` on 7.3.9-1, the offset of the crash reported on 17 December, and at `+0x2f0/0x320` on 6.18.66-2. These are the decisive lines of the first 7.3.9-1 run (`logs/c739-1/runner.out`):

```text
  Free grants that another qube still maps while the kernel's grant ... FAIL
AssertionError: Lists differ: ['[   15.441516] WARNING: drivers/xen/gran[2039 chars]749'] != []
First list contains 17 additional elements.
First extra element 0:
'[   15.441516] WARNING: drivers/xen/grant-table.c:546 at gnttab_handle_deferred+0x2db/0x310, CPU#0: xen-balloon/38'
Ran 1 test in 202.661s
FAILED (failures=1)
```

And of the first 7.3.9-104 run (`logs/cfix-1/runner.out`):

```text
  Free grants that another qube still maps while the kernel's grant ... ok
Ran 1 test in 194.637s
OK
```

## Other checks

- Another test in the same file, `test_020_custom_persist`, creates and restarts a qube. It passed on 6.18.66-2 with the file from `main` in 19.2 s and with the file from this commit in 19.4 s. Its records are in `logs/reg-base-020` and `logs/reg-head-020`.
- Teardown: in one run on 7.3.9-104 the dom0 loop destroyed the second qube 20 s into the load. The test failed on the exit-status check after 62.7 s, with both programs' error output in the message, and left no qube, volume or qrexec client behind (`logs/teardown-fix`):

  ```text
  AssertionError: Tuples differ: (1, 255) != (0, 0)
  [...]
  + (0, 0) : test-inst-vm1: b'no answer to command 51\n' test-inst-vm2: b'2026-12-18 10:38:30.744 qrexec-client[2417382]: process_io.c:251:qrexec_process_io: vchan connection closed early (fds: 1 -1 -1, status: -1 -1)\n'
  ```

- The cap: the test removes it in `finally` and logs a warning if that fails, and no run logged one. In the runs with the 0.2 s loop (all after `cfix-1`), the loop saw the cap back at 0 in four. In the others, cleanup destroyed the qube within one sampling interval, and the cap ends with the qube anyway.
- CI's checks on the commit, compared with `main` (`logs/ci`): black with 80 columns and pylint report nothing on either. mypy reports the same 3 errors on both, in files the commit doesn't touch. The unit tests ran in a Fedora 41 container the way CI's `checks:tests` job runs them, but without root, so the LVM and loop-device tests can't work. Both trees gave the same results: 1067 passed, 19 failed and 36 errors, all in storage and pool tests.

## Limits

- One machine, Intel, with KSM off. Not tested: openQA's workers, nested virtualization, AMD CPUs, templates other than `fedora-44-xfce`.
- The test fails on every kernel without the fix, including the current 6.18 and 7.3 VM kernels, so it belongs after that fix reaches the kernels the tests run on.
- 7.3.9-104 is our build of the PR head, not a package from the Qubes builder.

## Runs that are not counted

These are in `logs/preliminary`, and none of them is in the table above.

- `cal618-1` and `m618-180` ran earlier versions of the test and the helper on 6.18.66-2, with 60 s and 180 s of load. They warned once in 52 cycles and 9 times in 158 cycles. The first one also showed the cleanup failure of the harness on a host without a default net qube.
- Two unchanged tests of the file from `main` ran on the 4.3.53 harness without the guard. The first one creates no qube and passed (`noguard-base-010`). The second one, `test_020_custom_persist`, failed in cleanup with `AttributeError: 'NoneType' object has no attribute 'name'` and left its qube (`noguard-base-020`). That is why the guard is there. The test log of that run isn't included, because it records another user's actions on the shared test host.
- Four windows ran no complete test of the final version. In `aborted-no-home` the runner stopped at once, because `HOME` wasn't set. In `oldtree-*` the previous version of the test ran after the harness had hung while removing the qube that `noguard-base-020` left, and it was stopped by hand. In `wrongfiles-*` stale copies of the test files started and were stopped after 9 s. In `stalesock-*` the runner refused to start because of sockets that a killed runner had left. Since then, `runset.sh` checks the test files against the blob hashes of the commit before the first run, and `e2e_run.py` removes stale sockets from its own folder.

## Names in these files

The run folder on the test host had a lab-internal name, and the copies here call it `/root/gnttab-integ`. The build folders are `/srv/build` here. The lane and unit names are `gnttab-integ`, and the name of the host was replaced too. Nothing else differs from the files that ran.

## Files

- `logs/c739-1/` and the other run folders: one folder per counted run, named as in the output of `scripts/summarize.py` above. `run.log` has the versions, the file hashes and the result. `runner.out` is the output of the runner and `test.log` the log of the test. `monitor.log` and `vm1-console.log` are described above.
- `logs/summary.txt`: the output of `scripts/summarize.py` above.
- `logs/runset.out` is the log of the run set, and `logs/host-changes.log` lists every change this test made on the host.
- `logs/build/`: the RPM build log and the hashes of the RPM and of the test files in it.
- `logs/ci/`: the checks of CI on `main` and on the commit.
- `logs/preliminary/`: the runs that are not counted.
- `scripts/0001-tests-check-freeing-grants-another-qube-still-maps.patch`: the commit.
- `scripts/window.sh` runs one test with `qubesd` stopped, and `scripts/runset.sh` runs them in order. `scripts/e2e_run.py` is the wrapper around `qubes.tests.run`. `scripts/window.v3.sh` is the earlier version that `c739-1` and `cfix-1` ran. It differs only in sampling the cap once a second.
- `scripts/setup.sh` and `scripts/final.sh` make and undo the host changes. `scripts/cleanup-leftovers.sh` removed the qubes that interrupted runs left.
- `scripts/harness-changes.diff`: the two harness lines that differ from 4.3.53.
- `scripts/build.sh` builds the RPM, and `scripts/ci-container.sh` runs the unit tests in a container. `scripts/expected.sha256` holds the file hashes each run checks.

## Models

Models used: Claude Opus 5.5 for the test and its helper, the run scripts, every run, the RPM build and this page, and every assistant message of its session came from claude-opus-5-5. GPT 6.3 Astra for the review of the plan, of the patch in its first and third rounds, and of the final tree in two shape rounds. Gemini 4 Neon for the second round of the patch review, after GPT 6.3 Astra returned no review. Claude Opus 5.5 in an earlier session for the 7.3.9-104 build and the reproducer the helper is based on. Claude Opus 5.5 in a separate session that saw only the facts for the text of the pull request and of the reply on QubesOS/qubes-linux-kernel#1438, with cuts and a reading check by GPT 6.3 Astra.

Written with AI assistance: AI models wrote the test, ran every run on a bare-metal Qubes OS 4.3.2 host and wrote this page, and nothing was checked by hand.
