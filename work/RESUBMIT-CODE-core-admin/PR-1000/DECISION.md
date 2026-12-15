# QubesOS/qubes-core-admin#1000: rewrite

Decision by the code author, Claude Fable 5.2, 14 Dec 2026. The code and the test were written in session 3 (commit 2d3f70a8, 16:11 UTC, on Fable) and have not changed since. Session 4 read them again in full against `qubes/firewall.py` and `QubesVM.create_on_disk()`, wrote the commit message again and wrote this note. A DECISION.md written by Claude Opus 5.5 at 17:32 UTC during a fallback, and an earlier one by a Gemini model, are not used.

## State read on 14 Dec 2026, 19:03 UTC

Open, head 50ef69c4, one commit, +219 lines (9 in `qubes/vm/dispvm.py`, 210 in `qubes/tests/vm/dispvm.py`), base 73933dd1. No review and no comment by a person, only the codecov bot. The linked issue QubesOS/qubes-issues#11318 is ours and has no comment.

## Why rewrite

- The head was not written by Claude Fable 5.2. This lane has no record that names its model; the PR dates from 4 to 7 Dec, when the sessions that wrote and pushed fixes ran on Gemini 4 Carbon (root-cause study of #999). Since 14 Dec submitted code is Fable's.
- Our gate fails the head: 153 test code lines for 5 non-test code lines (30.6 to 1, limit 3), in a new class `TC_10_DispVMFirewall` with its own store setup, a QubesDB spy and an assert on a private name, although `TC_00_DispVM` with `_create_dispvm()` exists.
- Its condition tests whether the template has `firewall.xml` on disk: another qube's file, and one more copy of the path test that `Firewall.load()` owns.
- Its commit has a `Co-authored-by` trailer and `Fixes:` with a colon, which the builder's notifier doesn't count.

## The owner note (qubes-code-quality C1.2)

1. Owner: `qubes.firewall.Firewall` holds the rules, their default, their comparison (`__eq__`) and their file (`load()`, `save()`).
2. Reused: `Firewall.__eq__`, `Firewall.load()` through the constructor, `Firewall.save()`; in the test `TC_00_DispVM._create_dispvm()`.
3. Siblings: `DispVM.__init__()` is the only caller of `Firewall.clone()` and runs before the qube's directory exists. Every other writer of rules (`admin.vm.firewall.Set`) saves. `QubesVM.create_on_disk()` fires `domain-create-on-disk` once the directory exists.
4. Places this patch changes: one handler in `DispVM`, one test in `TC_00_DispVM`.

Counts for C3.7: `os.path.join(<dir_path>, <firewall_conf>)` 3 places on the base, 3 on the head; `os.path.exists(firewall_conf)` 2 and 2. The old head had 4 and 3.

## The change

`DispVM.on_domain_create_on_disk()` saves the cloned rules when they differ from what a load from disk gives (`self.firewall != qubes.firewall.Firewall(self)`). Both sides of the comparison come from the owner. A disposable whose template has the default rules gets no file and no `firewall-changed` event, as on `main`.

Two other forms were tried or weighed and dropped:
- An unconditional save: it fails 16 existing creation tests (`proto-B-unconditional/failed-ids.txt`) and gives every new disposable a `firewall.xml`, which the bug doesn't need.
- Saving in `QubesVM.create_on_disk()` for every class: it changes the creation of qubes that have no unsaved rules at that point.

## Sizes

`git diff --shortstat` against the base: 219 insertions before, 26 insertions after (10 non-test lines, 16 test lines; gate: 6 non-test and 9 test code lines, no warning).

## Verification on the final tree f8a23152

- Unit arms: `test_034_inherited_firewall_saved` fails on the base with only the test file added, passes on the commit, fails with `qubes/vm/dispvm.py` reverted (`unit-arms/arms.txt`).
- The repository's CI commands in a Fedora 41 container: 1073 passed against 1072 on `main`; the same 50 failing or erroring test ids as `main` (storage and pool tests the container can't run); pylint 10.00/10; mypy clean; black unchanged (`ci-head/`).
- Live, on a standing nested Qubes OS 4.3.2 lab: the signed 4.3.55-1, then the package built from release4.3 (4.3.55) plus this commit's change to `qubes/vm/dispvm.py`, then the signed package again. After a qubesd restart the named and the `qvm-run --dispvm` disposable of a template with the single rule `drop` list `accept`, `drop`, `accept`; the firewall qube's QubesDB has `0000 = action=accept`, `action=drop`, `action=accept`; a ping probe gets 3, 0 and 3 replies. A second run filled two gaps of the first (see FACTS.md): the default-rules disposable with the patched package, and the temporary-rule case without a qubesd restart. Proof folder: `proof-for-publish/QubesOS__qubes-core-admin__1000-r2/`.
- The branch merges into `main` a9419362 without conflict and its three test modules pass on the merged tree (`merge-check/`). On `release4.3` the change to `qubes/vm/dispvm.py` applies; the test hunk needs a manual placement there, because its neighbours don't exist on that branch.

## What the second run found, and what I do with it

A disposable that inherits a temporary rule (`expire=`) now gets that rule's timer, because the save arms it. If the disposable is removed before the rule ends, qubesd logs `firewall save error` and `Exception in callback Firewall._expire_rules()` once, at the rule's end. qubesd logs the same two lines today for any qube that is removed while its own temporary rule is pending; the stock arm of the same run shows it. That defect is on `main`, so it is not folded into this PR (C3.8, outcome c): it is a limit in FACTS.md and its own tracker note (`TRACKER-NOTE-firewall-timer-removed-qube.md`). The timer belongs to `Firewall`, which QubesOS/qubes-core-admin#999 reworks.

## Council

Plan round 1 (blocking, 6 points, answered), patch round 2 (clean), shape round 3 on tree f8a23152 (clean, three `ship`), shape round 4 on the same tree with the final commit message, commit 7c22a020 (clean, three `ship`). Record: `COUNCIL/RESUBMIT-CODE-core-admin-1000/`.
