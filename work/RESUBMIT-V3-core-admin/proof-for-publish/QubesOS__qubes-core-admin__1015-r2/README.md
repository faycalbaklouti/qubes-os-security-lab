# QubesOS/qubes-core-admin#1015: a preloaded disposable with outdated firewall rules is discarded, not handed out

Record of the revised pull request, 16 Dec 2026. For QubesOS/qubes-issues#11372. The live runs of 14 Dec ran on the code that ships. This page replaces the earlier record of this PR (`proofs/QubesOS__qubes-core-admin__1015`, 12 Dec), which describes a commit that no longer ships.

**Result: on Qubes OS 4.3.2 a preloaded disposable keeps the firewall rules it copied, so a request after the rules change can still get it, and the change stops that.** A `drop` rule was put first in the firewall of a disposable template that had one preloaded disposable waiting. With the signed package, the next `qvm-run --dispvm` ran in that waiting disposable, which the firewall qube still treated as `accept`, and 3 of 3 pings beyond the net qube were answered. With the change qubesd discarded it, the request ran in a new disposable, and none was answered. The signed package again gave 3 of 3.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Discard preloaded disposables with outdated firewall rules` (`qubes/vm/dispvm.py`, 3 lines) |
| Commit 2 | `tests: discard a preload whose firewall is outdated` (`qubes/tests/vm/dispvm.py` 6 lines, `qubes/tests/integ/dispvm.py` 23 lines) |
| Tree of commit 2 | `e5f5982c9f76e4bcc771abc1b3c15f988cb38728` |

Signing the commits changes their hashes but not the tree. The packages of the live runs were built from a commit with this tree. Both commits are in `commits.patch`.

## The live runs of 14 Dec

Three packages were installed in turn in dom0 of a nested Qubes OS 4.3.2 system (Xen 4.19.6, dom0 kernel 6.18.64-1, 14 GiB, KSM on in the host and off in dom0), not real hardware: the signed `qubes-core-dom0-4.3.53-1`, then 4.3.53 with the change (`4.3.53-1.pr1015`, built with `rpmbuild` from the repository's spec), then the signed package again (`raw/package-swaps.txt`). The disposable template `test-dvm` had `preload-dispvm-max=1`. Each request was `qvm-run --dispvm=test-dvm` with three pings to 10.0.2.2, beyond the net qube.

| Case | Signed 4.3.53 (runs 1 and 3) | With the change (run 2) |
|---|---|---|
| Nothing changed | the waiting disposable answers, 3 of 3 | the same |
| A `drop` rule is put first, a disposable is requested 5 s later | runs in the waiting disposable, still `accept` in the firewall qube; 3 of 3 | the waiting disposable is discarded; runs in a new one; 0 of 3 |
| The next preloaded disposable | has the new rules; 0 of 3 | the same |

The decisive lines (`raw/live-01-stock.log` and `raw/live-02-with-commit.log`):

```
# signed 4.3.53
    disp3490 (10.138.13.188) in the QubesDB of sys-firewall: 0000 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp3490 3 packets transmitted, 3 received, 0% packet loss, time 2007ms 
# with the change
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp9475 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2022ms 
      qubesd: WARNING: vm.disp3103: Discarding preloaded disposable as it has firewall: rules
      qubesd: WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
```

These gave the same result in every run (must keep working): an unchanged template hands out its preloaded disposable, the list refills after each use, a property change (`vcpus`) replaces the waiting disposable, a normal disposable follows the current rules (0 of 3 with `drop` first, 3 of 3 without it), and an ordinary qube's firewall works (3, 0, 3).

Rules changed while a preloaded disposable is still starting (runs 1 and 2, cases L1 and L2): with the change, a preloaded disposable that was still starting when the rules changed is discarded at the next request. A request made before the change keeps the disposable it had taken, in about the same time as with the signed package (38 s against 37 s), like a disposable that isn't preloaded.

## The integration test

The new `test_022_preload_discard_outdated_firewall` ran in dom0 with the repository's runner (`python3 -m qubes.tests.run`, `QUBES_TEST_TEMPLATES=fedora-44-xfce`) next to its sibling `test_021` (`raw/integ-three-arms.log`):

| Run | Package | `test_021` | `test_022` |
|---|---|---|---|
| 1 | 4.3.53 with the new tests and the signed `qubes/vm/dispvm.py` | ok | FAIL: `'disp4368' unexpectedly found in ['disp4368']` |
| 2 | 4.3.53 with the change | ok | ok |
| 3 | as run 1 | not run | FAIL |

The failures show the request got the preloaded disposable that was created before the rule change. The tests of this class need a logged-in session in dom0 (`scripts/gui-session.sh`).

## After a qubesd restart

A disposable's copied firewall isn't saved with it (QubesOS/qubes-core-admin#1000 fixes that), so after `systemctl restart qubesd` qubesd reads a waiting preloaded disposable's rules as `accept`, while the firewall qube still has the copied `drop`, `accept` (`raw/restart-two-arms.log`). With the signed package the next request ran in that disposable and got 0 of 3, because the firewall qube kept the copied rules. With the change the request discarded it and ran in a new disposable, also 0 of 3. So once per qubesd restart, a template with its own rules gets a normal disposable instead of its preloaded one.

## Checks on each commit, 16 Dec

CI's commands (`./run-tests`, pylint, mypy, black `-l80`) ran in the Fedora 41 test container on the base and on each commit (`ci.md`):

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error (`failed-ids-base.txt`) | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1072 passed; the same 50 ids | clean |

The count stays at 1072 because the unit check extends the existing `test_024_is_preload_outdated` and the integration test runs only in dom0. The 50 ids are storage and pool tests that need loop devices, LVM or ZFS, which the container lacks.

The three arms of `test_024_is_preload_outdated` (`arms.txt`): it fails on the base with the extended test, passes on commit 2, and fails with `qubes/vm/dispvm.py` reverted. The branch merges into `main` fb2b66d8 without conflict, and `qubes/tests/vm/dispvm.py` passes on the merged tree (36 passed).

## Not covered

- Real hardware.
- The integration test with templates other than `fedora-44-xfce`.
- Tags of the disposable template are not compared, the other half of the issue: a disposable can carry tags its template doesn't have, so a plain comparison would call every new preloaded disposable outdated.
- A rule that expires on the template while a preloaded disposable waits is not noticed (`raw/expiry-scratch.txt`): copied firewalls have no expiry timer.
- A comment-only change of a template rule also marks preloaded disposables outdated, because the comparison is the firewall's own.

## Models used for each step

| Step | Model |
|---|---|
| Finding | not named in the records; the issue QubesOS/qubes-issues#11372 comes from the audit |
| The PR's first commit (replaced) | not named in the records |
| Patch: the code and the fix commit message (14 Dec) | Claude Fable 5.2 |
| Split into a fix commit and a tests commit, the tests commit message (16 Dec) | Claude Opus 5.5 |
| Live runs, integration tests, unit arms and CI (14 Dec) | Claude Fable 5.2; the qubesd-restart case: Claude Opus 5.5, with Fable's script |
| CI on each commit (16 Dec) | Claude Opus 5.5 |
| Kind check (`sec:mid`) | Claude Opus 5.5 |
| Code review | 14 Dec, six rounds: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5; 16 Dec, shape round on the final tree: GPT 6.3 Astra |
| PR text | Claude Opus 5.5, written in a clean context from the fact sheet; cut-only review: PROSE_CRITIC |
| This page | Claude Opus 5.5, written from the raw logs |

No person checked these steps by hand.

## Files

- `commits.patch`: the two commits, as `git format-patch` writes them.
- `raw/live-00-setup.log` and the three run logs with their journal lines, `raw/live-01-stock-first-run.log` (a first run of the script, replaced by run 1), `raw/integ-*.log`, `raw/restart-two-arms.log`, `raw/package-swaps.txt` (every package change, with checksums), `raw/cleanup.txt` (the test qubes removed, dom0 back to the signed package), `raw/unit-arms.txt` and `raw/ci.txt` (14 Dec).
- `ci.md`, `failed-ids-base.txt`, `arms.txt`: the checks of 16 Dec.
- `scripts/`: the scripts as they ran.
