# QubesOS/qubes-core-admin#1015: a preloaded disposable with outdated firewall rules is discarded, not handed out

Untrusted content or code in a disposable, such as a file or link the user opens there, controls what runs in that disposable. The net qube should enforce the firewall rules the user set on the disposable template. A preloaded disposable keeps the rules it copied when it was created. So after the user tightens the rules, the next disposable can still be the waiting one, and it can reach destinations the new rules block. I showed this on Qubes OS 4.3.2. The change in QubesOS/qubes-core-admin#1015 discards such a disposable instead of handing it out. For QubesOS/qubes-issues#11372.

**Result: the change stops the outdated disposable from being handed out, and the stock package hands it out again.** A `drop` rule was put first in the firewall of a disposable template that had one preloaded disposable waiting. With the signed package, the next `qvm-run --dispvm` ran in that waiting disposable. The firewall qube still treated it as `accept`, and 3 of 3 pings beyond the net qube were answered. With the change, qubesd discarded it and ran the request in a new disposable, and no ping was answered. The signed package again gave 3 of 3.

This page replaces the earlier record of this PR, `proofs/QubesOS__qubes-core-admin__1015` of 12 Dec, which describes a commit that no longer ships.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Discard preloaded disposables with outdated firewall rules` |
| Commit 2 | `tests: discard a preload whose firewall is outdated` |
| Tree of commit 2 | `e5f5982c9f76e4bcc771abc1b3c15f988cb38728` |

Commit 1 changes 3 lines of `qubes/vm/dispvm.py`. Commit 2 extends a unit test by 6 lines and adds an integration test of 23 lines. Signing the commits changes their hashes but not the tree. The packages of the live runs were built from a commit with this tree. Both commits are in `commits.patch`.

## The live runs of 14 Dec

Three packages were installed in turn in dom0 of a nested Qubes OS 4.3.2 system, not real hardware. First the signed `qubes-core-dom0-4.3.53-1`, then 4.3.53 with the change, then the signed package again. The changed package was built with `rpmbuild` from the spec file of the repository, and `raw/package-swaps.txt` lists every swap. The system had Xen 4.19.6 and 14 GiB of memory, with KSM on in the host and off in dom0. No result here depends on timing or memory. The disposable template `test-dvm` had `preload-dispvm-max=1`. Each request was `qvm-run --dispvm=test-dvm` with three pings to 10.0.2.2, beyond the net qube.

| Case | Signed 4.3.53 (runs 1 and 3) | With the change (run 2) |
|---|---|---|
| Nothing changed | the waiting disposable answers, 3 of 3 | the same |
| A `drop` rule is put first, a disposable is requested 5 s later | runs in the waiting disposable, still `accept` in the firewall qube; 3 of 3 | the waiting disposable is discarded; runs in a new one; 0 of 3 |
| The next preloaded disposable | has the new rules; 0 of 3 | the same |

The decisive lines come from `raw/live-01-stock.log` and `raw/live-02-with-commit.log`:

```
# signed 4.3.53
    disp3490 (10.138.13.188) in the QubesDB of sys-firewall: 0000 = action=accept policy = drop 
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp3490 3 packets transmitted, 3 received, 0% packet loss, time 2007ms 
# with the change
    $ qvm-run --dispvm=test-dvm 'ping -c 3 -W 2 10.0.2.2' -> ran-in-disp9475 3 packets transmitted, 0 received, +3 errors, 100% packet loss, time 2022ms 
      qubesd: WARNING: vm.disp3103: Discarding preloaded disposable as it has firewall: rules
      qubesd: WARNING: vm.test-dvm: Found only outdated preloaded qube(s), falling back to normal disposable
```

These gave the same result in every run. An unchanged template hands out its preloaded disposable, and the list refills after each use. A property change replaces the waiting disposable. A normal disposable follows the current rules, and so does an ordinary qube.

Two more cases change the rules while a preloaded disposable is still starting. With the change, such a disposable is discarded at the next request. A request made before the change keeps the disposable it had taken, like a disposable that isn't preloaded. It took about the same time as with the signed package, 38 s against 37 s.

## The integration test

The new `test_022_preload_discard_outdated_firewall` ran in dom0 next to its sibling `test_021`. It used the repository's runner, `python3 -m qubes.tests.run`, with the template `fedora-44-xfce`. The log is `raw/integ-three-arms.log`.

| Run | Package | `test_021` | `test_022` |
|---|---|---|---|
| 1 | 4.3.53 with the new tests, without the fix | ok | FAIL: `'disp4368' unexpectedly found in ['disp4368']` |
| 2 | 4.3.53 with the change | ok | ok |
| 3 | as run 1 | not run | FAIL |

The failures show that the request got the preloaded disposable created before the rule change. The tests of this class need a logged-in session in dom0, which `scripts/gui-session.sh` starts.

## After a qubesd restart

A disposable doesn't save the firewall it copied, which QubesOS/qubes-core-admin#1000 fixes. So after `systemctl restart qubesd`, qubesd reads the rules of a waiting preloaded disposable as `accept`. The firewall qube still has the copied rules `drop` and `accept` for it. The log is `raw/restart-two-arms.log`. With the signed package the next request ran in that disposable and got 0 of 3, because the firewall qube kept the copied rules. With the change the request discarded it and ran in a new disposable, also 0 of 3. So once per qubesd restart, a template with its own rules gets a normal disposable instead of its preloaded one.

## Checks on each commit, 16 Dec

The commands of the repository's CI ran in a Fedora 41 container on the base and on each commit. They are the test suite, pylint, mypy and black. The results are in `ci.md`.

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1072 passed; the same 50 ids | clean |

The count stays at 1072, because the unit check extends an existing test and the integration test runs only in dom0. The 50 ids are storage and pool tests. They need loop devices, LVM or ZFS, which the container lacks. Their list is in `failed-ids-base.txt`.

The extended unit test fails on the base, passes on commit 2 and fails again with the fix reverted, as `arms.txt` shows. The branch merges into `main` fb2b66d8 without conflict, and its unit test module passes on the merged tree.

## Not covered

- Real hardware.
- The integration test with templates other than `fedora-44-xfce`.
- Tags of the disposable template are not compared, the other half of the issue. A disposable can carry tags its template doesn't have, so a plain comparison would call every new preloaded disposable outdated.
- A rule that expires on the template while a preloaded disposable waits is not noticed, because copied firewalls have no expiry timer. The check is in `raw/expiry-scratch.txt`.
- A change of only the comment of a template rule also marks preloaded disposables outdated, because the comparison is the firewall's own.

## Files

- `commits.patch`: the two commits, as `git format-patch` writes them.
- `raw/`: the setup log, the three run logs with their journal lines, the integration tests, the restart case, the package swaps with checksums, the cleanup, and the unit arms and CI of 14 Dec.
- `raw/live-01-stock-first-run.log`: a first run of the script, replaced by run 1.
- `ci.md`: the CI commands on the base and on each commit, 16 Dec.
- `failed-ids-base.txt`: the test ids that fail or error on the base in the container.
- `arms.txt`: the three arms of the extended unit test, 16 Dec.
- `scripts/`: the scripts as they ran.

Models used: finding by a model the records don't name, the replaced first commit by a model the records don't name, patch by Claude Fable 5.2, split into two commits and the tests commit message by Claude Opus 5.5, verification by Claude Fable 5.2 with the qubesd-restart case by Claude Opus 5.5, CI on each commit by Claude Opus 5.5, kind check by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text and this page by Claude Opus 5.5, cut-only text review and reader test by GPT 6.3 Astra.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1015 -->
## Models used for each step of QubesOS/qubes-core-admin#1015

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not named in the records for this PR (issue QubesOS/qubes-issues#11372 is ours, from the audit) |
| first head replaced | not named in the records; nothing of it ships |
| patch | Claude Fable 5.2 (code, tests, fix commit message; lane RESUBMIT-CODE-core-admin-w2b, 14 Dec) |
| split and tests message | Claude Opus 5.5 (this lane, 16 Dec) |
| live test | Claude Fable 5.2 (live runs of 14 Dec) and Claude Opus 5.5 (the qubesd-restart case) |
| unit arms ci | Claude Opus 5.5 (16 Dec, per commit) |
| kind check | Claude Opus 5.5 |
| review | 14 Dec council: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5; 16 Dec shape round: GPT 6.3 Astra |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, claude-opus-5-5); cut-only rounds: GPT 6.3 Astra (cuts and the fresh-reader test, rounds 1 and 2 clean) |
| proof readme | Claude Opus 5.5 (this lane, from the raw logs of the earlier lane) |
| decision facts push item | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin#1015 -->
