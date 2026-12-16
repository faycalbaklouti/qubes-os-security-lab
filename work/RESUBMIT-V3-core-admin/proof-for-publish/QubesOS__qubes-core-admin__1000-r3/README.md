# QubesOS/qubes-core-admin#1000: a disposable keeps the firewall rules of its disposable template after a qubesd restart

Record of the revised pull request, 16 Dec 2026. The live test of 14 Dec ran on the code that ships. This page names the two commits that replace the PR's commit, the checks run on each of them, and the model behind each step.

**Result: the bug reproduces on Qubes OS 4.3.2, the change fixes it, and it comes back when the change is taken out.** A disposable template had the single firewall rule `drop`. With the signed package, its disposables had no `firewall.xml`, and after a qubesd restart they listed `accept`. The named one then started with `accept` in its firewall qube, and its pings got out. With the change they kept `drop`.

## What ships

| | |
|---|---|
| Base | qubes-core-admin `main` 54618967 |
| Commit 1 | `Save firewall rules cloned from the disposable template` (`qubes/vm/dispvm.py`, 10 lines) |
| Commit 2 | `tests: firewall rules cloned for a disposable are saved` (`qubes/tests/vm/dispvm.py`, 16 lines) |
| Tree of commit 2 | `f8a23152675d8f26384a7054a3f8053ad809068f` |

Signing the commits changes their hashes but not the tree. The tree is the one of the live test of 14 Dec, so that run covers this code. Both commits are in `commits.patch`.

## The live test of 14 Dec

Full record, scripts and logs: [proofs/QubesOS__qubes-core-admin__1000-r2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/README.md).

| Disposable template with the single rule `drop` | Signed 4.3.55-1 | With the change | Signed 4.3.55-1 again |
|---|---|---|---|
| `firewall.xml` of the named disposable and of a `qvm-run --dispvm` disposable | none, none | 166 bytes, 166 bytes | none, none |
| `qvm-firewall <disposable> list` for both after a qubesd restart | `accept` | `drop` | `accept` |
| The firewall qube's QubesDB for the named disposable once it starts | `0000 = action=accept` | `0000 = action=drop` | `0000 = action=accept` |
| Ping from the named disposable to the upstream qube, 3 sent | 3 received | 0 received | 3 received |

The system was a nested Qubes OS 4.3.2 (Xen 4.19.6-7, KSM on in the host and off in dom0), not real hardware. The patched package was the 4.3 branch (4.3.55) plus the change to `qubes/vm/dispvm.py`, built with `rpmbuild` from the repository's spec. The signed package came from `current-testing`.

The decisive lines, after `systemctl restart qubesd` and the start of the named disposable (`logs/run1/` of the record above):

```
# signed 4.3.55-1
  test-named:
0   accept  -     -         -        -               -          -       -
      0000 = action=accept
# with the change
  test-named:
0   drop    -     -         -        -               -          -       -
      0000 = action=drop
```

These kept working with the change: a template with the default rules and its disposables got no `firewall.xml` and pings passed. A rule change on a disposable was saved (278 bytes) and enforced. Backup and restore of the named disposable kept `drop` before and after a qubesd restart.

## Checks on each commit, 16 Dec

CI's commands (`./run-tests`, pylint, mypy, black `-l80`) ran in the Fedora 41 test container on the base and on each commit (`ci.md`):

| Commit | Tests | pylint, mypy, black |
|---|---|---|
| base 54618967 | 1072 passed; 50 ids fail or error (`failed-ids-base.txt`) | clean |
| 1, the fix | 1072 passed; the same 50 ids | clean |
| 2, the tests | 1073 passed; the same 50 ids | clean |

The 50 ids are storage and pool tests that need loop devices, LVM or ZFS, which the container lacks.

The three arms of `test_034_inherited_firewall_saved` (`arms.txt`): it fails on the base with only the test added, passes on commit 2, and fails with `qubes/vm/dispvm.py` reverted. The branch merges into `main` fb2b66d8 without conflict, and `qubes/tests/vm/dispvm.py` passes on the merged tree (37 passed).

## Not covered

- Real hardware.
- The traffic of a disposable that keeps running across the qubesd restart. Its listed rule changes the same way, but its traffic was not probed.
- `main` itself was not run live, because it needs a 4.4 dom0. The unit test and CI's commands ran on `main`.
- A disposable that inherits a temporary rule (`expire=`) now gets that rule's timer. If it is removed before the rule ends, qubesd logs `firewall save error` once at the rule's end, as it already does for any qube removed with a pending temporary rule (second run of the record above).

## Models used for each step

| Step | Model |
|---|---|
| Finding | not named in the records for this PR; the issue QubesOS/qubes-issues#11318 comes from the audit |
| The PR's first commit (replaced, nothing of it ships) | not named in the records |
| Patch: code, test and fix commit message (14 Dec) | Claude Fable 5.2 |
| Split into a fix commit and a tests commit, the tests commit message (16 Dec) | Claude Opus 5.5 |
| Live test (14 Dec) | first run: scripts and execution by Claude Opus 5.5; second run, reading every log and the record linked above: Claude Fable 5.2 |
| Unit arms and CI | Claude Fable 5.2 (14 Dec, the same tree); Claude Opus 5.5 (16 Dec, each commit) |
| Code review | 14 Dec, four rounds: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, and Gemini 4 Carbon in the first round; 16 Dec, shape round on the final tree: GPT 6.3 Astra |
| PR text | Claude Opus 5.5, written in a clean context from the fact sheet; cut-only review: PROSE_CRITIC |
| This page | Claude Opus 5.5 |

No person checked these steps by hand.

## Files

- `commits.patch`: the two commits, as `git format-patch` writes them.
- `ci.md`, `failed-ids-base.txt`: CI's commands on the base and on each commit.
- `arms.txt`: the three arms of the new test.
