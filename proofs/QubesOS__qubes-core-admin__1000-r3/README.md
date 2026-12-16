# QubesOS/qubes-core-admin#1000: a disposable keeps the firewall rules of its disposable template after a qubesd restart

Untrusted software in a named disposable, for example a document opened there, controls only that disposable. The net qube should still enforce the firewall rules the user set on the disposable template. With the signed package, the named disposable loses those rules at the next qubesd restart and gets the default rule, which accepts everything. A named disposable goes through a qubesd restart at every reboot and at every update of `qubes-core-dom0`. I showed this on Qubes OS 4.3.2. The change in QubesOS/qubes-core-admin#1000 keeps the rules. For QubesOS/qubes-issues#11318.

**Result: the bug reproduces on Qubes OS 4.3.2, the change fixes it, and it comes back when the change is taken out.** The live test of 14 Dec ran the earlier form of the change, which differs in one comparison line (see What ships). A disposable template had the single firewall rule `drop`. With the signed package, its disposables had no `firewall.xml`, and after a qubesd restart they listed `accept`. The named one then started with `accept` in its firewall qube, and its pings got out. With the change, they kept `drop`.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Save firewall rules cloned from the disposable template` |
| Commit 2 | `tests: firewall rules cloned for a disposable are saved` |
| Tree of commit 2 | `4a031e1883fe1fc82abddb701e2534179a0dd2a3` |

Commit 1 changes 10 lines of `qubes/vm/dispvm.py`. Commit 2 adds one test of 16 lines. Signing the commits changes their hashes but not the tree. Both commits are in `commits.patch`.

The live test of 14 Dec used the earlier form of commit 1, which had `self.firewall != qubes.firewall.Firewall(self)`. After review, commit 1 compares the rule lists directly: `self.firewall.rules != qubes.firewall.Firewall(self).rules`. Two firewalls are equal when their rules are equal ([`Firewall.__eq__`](https://github.com/QubesOS/qubes-core-admin/blob/54618967645f712a6cab3f412b29584d8a2a75d1/qubes/firewall.py#L460-L463)), so both forms decide the same way. That comes from the source, not from a new live run. The new unit test runs the line that ships (`ci.md`).

## The live test of 14 Dec

The full record with scripts and logs is [proofs/QubesOS__qubes-core-admin__1000-r2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/README.md).

| Disposable template with the single rule `drop` | Signed 4.3.55-1 | With the change, earlier form | Signed 4.3.55-1 again |
|---|---|---|---|
| `firewall.xml` of the named disposable and of a `qvm-run --dispvm` disposable | none, none | 166 bytes, 166 bytes | none, none |
| `qvm-firewall <disposable> list` for both after a qubesd restart | `accept` | `drop` | `accept` |
| The firewall qube's QubesDB for the named disposable once it starts | `0000 = action=accept` | `0000 = action=drop` | `0000 = action=accept` |
| Ping from the named disposable to the upstream qube, 3 sent | 3 received | 0 received | 3 received |

The test ran on a nested Qubes OS 4.3.2 system with Xen 4.19.6-7, not on real hardware. It is a functional test, so KSM, which was on in the host and off in dom0, doesn't matter: no result here depends on timing or memory. The patched package is the 4.3 branch, version 4.3.55, plus the change to `qubes/vm/dispvm.py`. It was built with `rpmbuild` from the spec file of the repository. The signed package came from the `current-testing` repository.

The decisive lines come from `logs/run1/` of that record, after `systemctl restart qubesd` and the start of the named disposable:

```
# signed 4.3.55-1
  test-named:
0   accept  -     -         -        -               -          -       -
      0000 = action=accept
# with the change, earlier form
  test-named:
0   drop    -     -         -        -               -          -       -
      0000 = action=drop
```

These kept working with the change. A template with the default rules and its disposables got no `firewall.xml`, and pings passed. A rule change on a disposable was saved and enforced. Backup and restore of the named disposable kept `drop` before and after a qubesd restart.

## Checks on each commit, 16 Dec

The commands of the repository's CI ran in a Fedora 41 container on the base and on each commit of the tree that ships. They are the test suite, pylint, mypy and black. The results are in `ci.md`.

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1073 passed; the same 50 ids | clean |

The 50 ids are storage and pool tests. They need loop devices, LVM or ZFS, which the container lacks. Their list is in `failed-ids-base.txt`.

The new test fails on the base with only the test added. It passes on commit 2 and fails again with the fix reverted, as `arms.txt` shows for the earlier form of commit 1. The arms without the fix have the same tree for both forms. With the fix that ships, the test passes on commit 2 (`ci.md`). The branch that ships merges into `main` fb2b66d8 without conflict. On the merged tree, the disposable and firewall test modules give the results of `main` plus the new test (`merge-tests.txt`).

## Not covered

- Real hardware.
- The traffic of a disposable that keeps running across the qubesd restart. Its listed rule changes the same way, but its traffic was not probed.
- `main` itself was not run live, because it needs a 4.4 dom0. The unit test and the CI commands ran on `main`.
- A disposable that inherits a temporary rule now gets that rule's timer. If the disposable is removed before the rule ends, qubesd logs `firewall save error` once at the rule's end. qubesd already logs this for any qube that is removed with a pending temporary rule.

## Files

- [`commits.patch`](commits.patch): the two commits, as `git format-patch` writes them.
- [`ci.md`](ci.md) and [`failed-ids-base.txt`](failed-ids-base.txt): the CI commands on the base and on each commit.
- [`arms.txt`](arms.txt): the three arms of the new test, for the earlier form of commit 1.
- [`merge-tests.txt`](merge-tests.txt): the merge into `main` and the two test modules on the merged tree.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.

<!-- models: QubesOS/qubes-core-admin#1000 -->
## Models used for each step of QubesOS/qubes-core-admin#1000

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (audit session of 1 Dec; the finding is shared with QubesOS/qubes-issues#11318) |
| verification | Kimi K3 (verifier session, 1 Dec) and Claude Opus 5.5 (first end-to-end proof, 12 Dec) |
| replaced first commit | Claude Opus 5.5 and Gemini 4 Carbon (2-3 Dec; replaced by the current commits) |
| replaced first PR text | Gemini 4 Carbon (4 Dec), edited by Claude Opus 5.5 (12 and 14 Dec); replaced by the current text |
| patch | Claude Fable 5.2 (fix, test, fix commit message, 14 Dec); the .rules line of this revision by Claude Opus 5.5 (16 Dec) |
| commit split and tests commit message | Claude Opus 5.5 |
| analysis of Firewall.save() and its test run | Claude Opus 5.5 (16 Dec) |
| live test | Claude Opus 5.5 and Claude Fable 5.2 (14 Dec) |
| unit arms and CI per commit | Claude Fable 5.2 and Claude Opus 5.5 (14 Dec); CI of the revision and the merge test by Claude Opus 5.5 (16 Dec) |
| reviews before the revision | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 |
| review of the revision's code | GPT 6.3 Astra |
| kind and priority | judge on Claude Opus 5.5 |
| PR text | Claude Fable 5.1; cut-only review and reader test by GPT 6.3 Astra |
| proof page | Claude Opus 5.5 |
| plan critique for the proof page update | GPT 6.3 Astra |
| correction of the PR text (decision of 18:13Z) | Claude Fable 5.1 (text, prose_writer.py); plan and fact sheet by Claude Opus 5.5; plan rounds and cut-only round by GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-core-admin#1000 -->
