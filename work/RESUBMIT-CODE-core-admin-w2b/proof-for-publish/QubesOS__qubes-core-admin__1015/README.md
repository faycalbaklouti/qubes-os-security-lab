# QubesOS/qubes-core-admin#1015: live test of the revision

PR: https://github.com/QubesOS/qubes-core-admin/pull/1015. Tested on 14 Dec 2026: the commit "Discard
preloaded disposables with outdated firewall rules" (`cc29073e`, tree
`e5f5982c9f76e4bcc771abc1b3c15f988cb38728`), cherry-picked onto v4.3.53. It replaces the earlier commit of
the PR.

Result: after a `drop` rule is put first in the firewall of a disposable template, the stock package hands
out the preloaded disposable that was already waiting. It still has the old rules, and all 3 pings to an
outside address are answered. With the commit qubesd discards that disposable when one is requested. The
request runs in a new disposable with the new rules, and no ping is answered. The third run, on the stock
package again, gives the result of the first. The integration test added by the commit fails on the stock
code and passes with the commit.

## What was run

Three packages were installed in turn on a Qubes OS 4.3.2 dom0. The same script ran after each one.

| Run | Package | Built from |
|---|---|---|
| 1 and 3 | `qubes-core-dom0-4.3.53-1.fc41` | the signed stock package |
| 2 | `qubes-core-dom0-4.3.53-1.pr1015.fc41` | v4.3.53 with the commit cherry-picked |

The packages were built from an earlier commit with the same tree (`5b05328b`). Only the commit message has
changed since.

The PR targets `main`. The live run uses the 4.3 package because the problem exists there and that is what
the test system runs. The change in `qubes/vm/dispvm.py` is the same three lines on both branches.

The disposable template `test-dvm` has `preload-dispvm-max=1` and uses the default firewall qube. Each
request is `qvm-run --dispvm=test-dvm` with three pings to 10.0.2.2, the gateway beyond the net qube. The
script shows which disposable answered and which rules the waiting preloaded disposable has.

## Results

| Case | Stock 4.3.53 (runs 1 and 3) | With the commit (run 2) |
|---|---|---|
| 3. A `drop` rule is put first; a disposable is requested 5 s later | runs in the waiting preloaded disposable, which has only `accept`; 3 of 3 pings answered | the waiting disposable is discarded; runs in a new one; 0 of 3 answered |
| 4. The next preloaded disposable | has `drop`, `accept`; 0 of 3 | has `drop`, `accept`; 0 of 3 |

With the commit, qubesd logs for case 3:

```
vm.disp3103: Discarding preloaded disposable as it has firewall: rules
vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
```

On the stock package, the firewall qube still had `0000 = action=accept` for the waiting disposable after
the rule change.

Two more cases change the rules while a preloaded disposable is still starting. Run 3 leaves them out.

| Case | Stock 4.3.53 (run 1) | With the commit (run 2) |
|---|---|---|
| L1. The `drop` rule is removed while a preloaded disposable starts; a disposable is requested once it is ready | runs in that disposable, which still has `drop`; 0 of 3 | that disposable is discarded at the request; runs in a new one; 3 of 3 |
| L2. A `drop` rule is added while a request waits for a starting preloaded disposable | the request completes in that disposable after 37 s; 3 of 3 | the same, after 38 s; 3 of 3 |

In case L2 the request was made before the rules changed. That request keeps the disposable it had taken,
like a disposable that isn't preloaded. The next preloaded disposable has the new rules in both runs.

## Integration test

The commit adds an integration test for this case, `test_022_preload_discard_outdated_firewall`, next to the
one for an outdated property. Both ran in dom0 with the repository's runner (`python3 -m qubes.tests.run`,
`QUBES_TEST_TEMPLATES=fedora-44-xfce`), three times:

| Run | Package | `test_021` | `test_022` |
|---|---|---|---|
| 1 | `tests1015`: v4.3.53 with the commit's tests and the stock `qubes/vm/dispvm.py` | ok | FAIL |
| 2 | `pr1015`: v4.3.53 with the commit | ok | ok |
| 3 | `tests1015` again | not run | FAIL |

Both failures are `AssertionError: 'disp4368' unexpectedly found in ['disp4368']` (`disp8593` in run 3): the
request got the preloaded disposable that was created before the rule change. The tests of this class need a
logged-in session in dom0, which the test system got by automatic login for the test
(`scripts/gui-session.sh`). A first try without a session failed in `setUp` for both tests
(`raw/integ-00-no-gui-session.log`).

## After a qubesd restart

The firewall rules a disposable copies aren't saved with it. Our open #1000 is about that. So after
`systemctl restart qubesd`, qubesd reads a waiting preloaded disposable's firewall as the default, while the
firewall qube still has the copied rules. This case ran on the stock package and with the commit, with a
`drop` rule first in the firewall of `test-dvm`:

| | Stock 4.3.53 | With the commit |
|---|---|---|
| Rules of the waiting disposable, as qubesd reads them after the restart | `accept` | `accept` |
| Its entries in the firewall qube | `drop`, `accept` | `drop`, `accept` |
| The next request | runs in the waiting disposable; 0 of 3 | discards it ("as it has firewall: rules"); runs in a new one; 0 of 3 |
| The request after that | runs in the next preloaded disposable; 0 of 3 | the same |

So with the commit, after each qubesd restart, the next request discards a waiting preloaded disposable of a
disposable template that has its own rules, and starts a normal one instead. On the stock package no ping got
through in this case either, because the firewall qube kept the copied rules.

## Must keep working

These checks gave the same result in all runs:

- Nothing changed: the request runs in the preloaded disposable, and 3 of 3 pings are answered.
- The list of preloaded disposables refills after each use.
- A property change of the disposable template (`vcpus`) replaces the waiting disposable.
- Without preloaded disposables, a normal disposable follows the current rules: 0 of 3 with `drop` first, 3
  of 3 without it.
- The firewall of an ordinary qube: 3 of 3, then 0 of 3 with a `drop` rule, then 3 of 3 again.
- The qubesd journal has no "unhandled exception" line.

In each of runs 1 and 2 the journal has "Start failed" and "Task exception was never retrieved" twice. Both
times the script had set `preload-dispvm-max` to 0 while a preloaded disposable was still starting. The stock
package does that too, and the commit doesn't change it.

## Environment

- Qubes OS 4.3.2 in a nested KVM guest, with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and 14 GiB of
  memory. KSM is on in the KVM host and off in dom0. The test doesn't depend on timing or memory.
- python3-qubesadmin 4.3.36, qubes-core-qrexec-dom0 4.3.15. The qubes run Fedora 44 with qubes-core-agent
  4.3.48.
- The packages were built with `rpmbuild` from the repository's own spec in a Fedora 41 container. A control
  build of v4.3.53 made the same way has the same number of files as the official package (625). Where the
  paths match, only compiled `.pyc` files and one man page differ.
- After the test the signed stock package was put back and the test qubes were removed.

## Unit tests and CI

The unit test passes with the commit. It fails with the source file from `main`
(`{} != {'firewall': ['rules']}`) and passes again with the commit. On `release4.3` the commit applies without
a conflict, and the test gives the same three results there (`raw/unit-arms.txt`).

black, pylint and mypy give the same result as on `main`: pylint rates the code 10.00/10 with no message. The
full unit suite fails only in tests that also fail on `main` in this container. Those are storage tests that
need loop devices, LVM or sudo. The output is in `raw/ci.txt`.

## Not covered

- `main` wasn't installed. The three changed lines are the same there, and the unit test covers them on
  `main`.
- The integration tests ran with one template, `fedora-44-xfce`.
- Tags of the disposable template aren't compared. A preloaded disposable still keeps the tags it copied.
- A rule that expires while a preloaded disposable waits isn't noticed (`raw/expiry-scratch.txt`).

## An earlier run of the stock package

`raw/live-01-stock-first-run.log` is a first run of the script. Its cases L2 and L4 change a property instead
of the firewall while a preloaded disposable is still starting. The stock package then discards that
disposable and logs "Start failed" and "Task exception was never retrieved". A request that was waiting for
it returned only after 333 s, from another disposable. This is why the commit doesn't replace preloaded
disposables at the moment the rules change. In that run, case 5 shows no replacement because `vcpus` wasn't
set on the disposable template before. The script was corrected and run again.

## Files

- `raw/live-00-setup.log` and the run logs next to it, each with the journal lines of its run.
- `raw/integ-three-arms.log`: the three integration test runs.
- `raw/integ-00-gui-session.log` and `raw/integ-00-no-gui-session.log`: the session set-up, and the first try
  without a session.
- `raw/restart-two-arms.log`: the qubesd restart case on both packages.
- `raw/package-swaps.txt`: every package change in dom0 during the test, with checksums.
- `raw/cleanup.txt`: the removal of the test qubes and the final state check of dom0.
- `scripts/`: the scripts as they ran. The published copies give the working directories and the test
  container neutral names. Nothing else was changed.
- `traces.md`: the runs as folds for the PR text.

Models used: patch by Claude Fable 5.2, verification by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
