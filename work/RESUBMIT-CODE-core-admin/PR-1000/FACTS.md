# Facts for QubesOS/qubes-core-admin#1000

Input for the prose step, not a text to post. Written 14 Dec 2026 by Claude Fable 5.2 from the final diff (commit 7c22a020, tree f8a23152) and the proof folder of this revision. Placement marks: V visible, F fold, P proof folder only, X drop.

## The item

- PR https://github.com/QubesOS/qubes-core-admin/pull/1000, branch `faycalbaklouti:fix/dispvm-persist-firewall`, base `main`. One commit replaces the PR's one commit.
- Title today: `dispvm: save inherited firewall on domain-create-on-disk [sec:high]`. The new commit subject is `Save firewall rules cloned from the disposable template`, so the title becomes that subject plus the tag.
- Issue: QubesOS/qubes-issues#11318 (ours, no comment by anyone). Its title carries `[sec:high]`; the maintainers labelled it `P: default`. The priority judge should look at that difference before the title is set again.
- No review and no comment by a person on the PR (read 14 Dec 19:03 UTC).

## Security grounds (first lines of the text, D4.1)

- Who: software in a disposable whose disposable template the user restricted with firewall rules. It controls only its own traffic.
- Boundary: the firewall qube stops enforcing those rules for the disposable. After a qubesd restart the disposable has the default rule, which accepts everything.
- Precondition: the disposable template has firewall rules other than the default, and the disposable outlives a qubesd restart. A named disposable does at every reboot and at every update of `qubes-core-dom0`.
- Shown, on Qubes OS 4.3.2: the template had the single rule `drop`. After `systemctl restart qubesd` its named disposable listed `accept`, the firewall qube's QubesDB had `0000 = action=accept` for it, and 3 of 3 pings to the upstream qube got replies. Before the restart a disposable of the same template got 0 of 3.
- Not shown: what the firewall qube enforces for a disposable that keeps running across the restart. Its listed rule changed to `accept` too; its traffic was not probed after the restart.

## Facts

- [V] Symptom: a disposable loses the firewall rules of its disposable template when qubesd restarts and has the default rule instead, which accepts everything. A named disposable then starts without the restriction, and after a backup and restore it has no `firewall.xml` either.
- [V] Cause: `DispVM.__init__()` clones the template's rules in memory before the disposable's directory exists, and nothing writes `firewall.xml` later.
- [V] Change: once the directory exists (`domain-create-on-disk`), the disposable saves the cloned rules, unless loading them from disk already gives the same rules. So a disposable whose template has the default rules still gets no `firewall.xml`.
- [V, only if a reviewer would ask; else F] Why not always save: it would give every new disposable a `firewall.xml`, fire `firewall-changed` at creation, and it fails 16 existing creation tests. Why not test for the template's `firewall.xml` (the PR's old form): it reads another qube's file and repeats the path test that `Firewall.load()` owns.
- [V] Verification: live on a nested Qubes OS 4.3.2 lab with the signed `qubes-core-dom0` 4.3.55-1, then the package built from `release4.3` plus this change, then the signed package again. After a qubesd restart the named disposable listed `accept`, `drop`, `accept`, and its pings got 3, 0 and 3 replies.
- [V] Proof link: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/README.md` (the judge publishes `proof-for-publish/QubesOS__qubes-core-admin__1000-r2/` and puts its README permalink here).
- [V, the one limit] Disposables created before the fix are not repaired: they have no `firewall.xml`, so their rules have to be set again.
- [F] The table of the three arms (proof README): `firewall.xml` after creation (none, 166 bytes, none), rules listed after the restart for the named and for the running `qvm-run --dispvm` disposable (`accept`, `drop`, `accept`), the firewall qube's QubesDB entry (`0000 = action=accept`, `action=drop`, `action=accept`), ping replies (3, 0, 3).
- [F] Must keep working, with the patched package: a template with the default rules and its named and `qvm-run --dispvm` disposables have no `firewall.xml` and pings pass; a rule change on a disposable is saved and enforced; backup and restore of the named disposable give `drop` before and after a qubesd restart (signed package: `accept` after the restart).
- [F] Unit test and CI on the final tree: `test_034_inherited_firewall_saved` fails on the base with only the test added, passes on the commit, fails with `qubes/vm/dispvm.py` reverted. The repository's CI commands in a Fedora 41 container: 1073 passed against 1072 on `main`, the same 50 failing or erroring test ids as `main` (storage and pool tests the container can't run), pylint 10.00/10, mypy clean, black unchanged.
- [F, or V if the text has room for a second limit] A disposable that inherits a temporary rule (`expire=`) now gets that rule's timer. If the disposable is removed before the rule ends, qubesd logs `firewall save error` and `Exception in callback Firewall._expire_rules()` once, at the rule's end. qubesd logs the same today for any qube removed while its own temporary rule is pending (shown in the same run with the signed package). Nothing else was affected in the run. The timer belongs to `Firewall`; QubesOS/qubes-core-admin#999 reworks it.
- [F] Release 4.3 is affected (shown on 4.3.55-1). On `release4.3` the change to `qubes/vm/dispvm.py` applies as it is; the test hunk needs a manual placement because its neighbours don't exist there.
- [F] The lab: nested Qubes OS 4.3.2 under KVM, KSM on in the host and off in dom0 (a functional test, no timing claim), Xen 4.19.6-7, dom0 kernel 6.18.66-2, client 4.3.36-1, firewall qube on the Fedora 44 template with `qubes-core-agent-networking` 4.3.48-1. The signed 4.3.55-1 is from the `current-testing` repository; the lab's own package is 4.3.53-1 from `current` and was put back.
- [X] Lab qube names (`e2e-rcca-*`), lane names, the three defects of the first run's script (they are in the proof README, not in the PR text).

## What changed in this revision

- `qubes/vm/dispvm.py`: the handler's condition. It compares the disposable's rules with a fresh load from disk instead of testing for the template's `firewall.xml`. No `import os`.
- `qubes/tests/vm/dispvm.py`: one test in the existing class `TC_00_DispVM` instead of a new class with eight tests.
- Commit message: new subject without the `dispvm:` prefix, `Fixes QubesOS/qubes-issues#11318` in the form the builder's notifier counts, no `Co-authored-by` trailer.
- `git diff --shortstat` against the base: 219 insertions before, 26 insertions after.

## The commit that ships

- Commit 7c22a020d9249bc364e18b9a394d144057af4c23 on `main` 54618967. Tree f8a23152675d8f26384a7054a3f8053ad809068f.
- It merges into `main` a9419362 without conflict, and its test modules pass on the merged tree.
- Council: plan round 1, patch round 2 (clean), shape round 3 on tree f8a23152 (clean, three `ship`), shape round 4 on the same tree with the final commit message, commit 7c22a020 (clean, three `ship`: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5).

## Models, for the disclosure line (from the lane records and transcripts)

- Finding and the PR's earlier head: not named in this lane's records. The PR dates from 4 to 7 Dec, when the sessions that wrote and pushed fixes ran on Gemini 4 Carbon (root-cause study of #999), but no record here ties that to this PR. The judge reads both models from the tracker's records for QubesOS/qubes-issues#11318 before the line is written. Nothing of the earlier head ships.
- Patch of this revision (code, test, commit message): Claude Fable 5.2. Claude Opus 5.5 wrote two intermediate commit messages while the session ran on a fallback; they are replaced and nothing of them ships.
- Verification: Claude Opus 5.5 wrote the first live run's scripts and ran it (17:03 to 18:51 UTC, while the session ran on a fallback); Claude Fable 5.2 read every log, found the script's defects, wrote and ran the second run and wrote the proof README. Unit arms and CI: Claude Fable 5.2.
- Review: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in all four council rounds, plus Gemini 4 Carbon in round 1.
- Text: to be written by the prose step.
