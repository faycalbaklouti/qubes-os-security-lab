# Facts for QubesOS/qubes-core-admin#1029

Input for the prose step, not a text to post. Written 14 Dec 2026 by Claude Fable 5.2 from the final diff (commit bb91b99f, tree 655b64f8) and the proof folder of this revision. Placement marks: V visible, F fold, P proof folder only, X drop.

## The item

- PR https://github.com/QubesOS/qubes-core-admin/pull/1029, branch `faycalbaklouti:fix/hvm-stubdom-netvm-change`, base `main`. One commit replaces the PR's one commit.
- Title today: `vm/net: refuse netvm change while an HVM's emulated NIC is in use [sec:mid]`. The new commit subject is `Refuse netvm change while the stubdomain has a vif`, so the title becomes that subject plus the tag.
- Issue: QubesOS/qubes-issues#6829, reported by a user in 2021, open, labelled `security` and `waiting for upstream` by the maintainers. Its duplicate #10459 has the maintainers' discussion. The commit references #6829 with a bare line: it is a stopgap and does not close the issue.
- No review and no comment by a person on the PR (read 14 Dec 19:03 UTC).

## Security grounds (first lines of the text, D4.1)

- Who: software in a qube that runs as an HVM and whose guest uses the emulated network card, because it has no Xen PV network driver. It controls only its own traffic.
- Boundary: the user's choice of net qube. After the user sets netvm to another qube or to none while the qube runs, `qvm-prefs` shows the new value, but the traffic still leaves through the old net qube.
- Precondition: an HVM without a PV network driver (the reports name Windows; the test uses the Linux reproducer marmarek described) and a netvm change while it runs. Default settings otherwise.
- Shown, on Qubes OS 4.3.2: after `qvm-prefs <hvm> netvm <other>` and after `qvm-prefs <hvm> netvm ''`, both exit 0, 19 of the HVM's UDP packets arrived in the old net qube in 20 s and none in the new one; an HTTP request from the guest still got its answer with netvm none.
- What the commit does about it: it refuses the change. It does not make a live change work.

## Facts

- [V] Symptom: changing the net qube of a running HVM that uses its emulated network card doesn't move its traffic. The property shows the new value, and the qube keeps using the old net qube, even with netvm set to none.
- [V] Cause: the stubdomain backs the emulated card with a network interface of its own, and a netvm change moves only the guest's interface.
- [V] Change: qubesd refuses a netvm change while the qube's stubdomain has a network interface, with an error that says to shut the qube down first. It reads the interface from xenstore. The Linux stubdomain removes its interface when the guest's PV driver unplugs the emulated card, so such an HVM still switches while running. A `default_netvm` change asks every qube that uses the default before it detaches any of them.
- [V] Why this and not more: it is the temporary measure andrewdavidwong proposed on #10459 (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3746907171). The real fix belongs in libxl and the stubdomain, as marmarek wrote there (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3649631895).
- [V, one clause] Why xenstore and not the virtualization mode: ben-grande wrote that "checking for HVM virt_mode is not enough reason to enable the warning sign" (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181). The stubdomain's interface tells affected qubes from the others. In the same thread he offered to write such a check once someone reproduced the bug with marmarek's instructions (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3750183572); the verification below is that reproducer.
- [V] Verification: live on a nested Qubes OS 4.3.2 lab with the Linux reproducer (`xen_emul_unplug=ide-disks module_blacklist=xen_netfront`), signed `qubes-core-dom0` 4.3.55-1, then the package built from `release4.3` plus this change, then the signed package again. With the signed package both changes succeed and 19 packets per 20 s keep arriving in the old net qube. With the change both are refused. Running PV, PVH and PV-driver HVM qubes still switch.
- [F] Which commit the package had: it was built from the commit as it was before council round 3 (7dfe222f, tree fdbe8d38). The commit that ships differs from that one in one line of a unit test and in one sentence of its message. The two changed files outside the tests are the same git blobs in both (`checks/tested-tree-vs-final.txt` in the proof folder), so the text should say "plus this change", not "plus this commit". The live run was not repeated.
- [V] Proof link: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cafd141346b528083e7e7a6fbba526a71ab3a654/proofs/QubesOS__qubes-core-admin__1029-r2/README.md` (the judge publishes `proof-for-publish/QubesOS__qubes-core-admin__1029-r2/` and puts its README permalink here).
- [V, the one limit] Not tested with a Windows guest or with the MiniOS stubdomain.
- [F] The table of the three arms (proof README): netvm to another net qube, netvm to none, the change while halted, `default_netvm` changed and reset while the HVM and three other qubes use it.
- [F] Must keep working, with the patched package: running PV, PVH and PV-driver HVM qubes change to another net qube, to none and back, and their packets follow; `default_netvm` changes and changes back with such qubes running; a refused `default_netvm` change leaves the other qubes connected (their packets keep arriving in the old net qube); setting the netvm the HVM already has and resetting it to the default both work; the change works while the HVM is halted; no unhandled exception in qubesd's journal in any step.
- [F] Unit tests and CI on the final tree: `test_147_netvm_change_emulated_nic` and `test_210_default_netvm_change_emulated_nic` fail on the base with only the tests added, pass on the commit, fail with the two changed files reverted. With only `qubes/app.py` reverted the second fails because other qubes were detached. The repository's CI commands in a Fedora 41 container: 1074 passed against 1072 on `main`, the same 50 failing or erroring test ids as `main` (storage and pool tests the container can't run), pylint 10.00/10, mypy clean, black unchanged.
- [F] Release 4.3 is affected (shown on 4.3.55-1). The commit cherry-picks onto `release4.3` without conflict. The package of the live run is the cherry-pick of the commit as it was before round 3, with the same added and removed lines outside the tests.
- [F] What a first live run found: an earlier form of the check read `VMMConnection.is_xen`, which `main` has and `release4.3` doesn't. Its package raised `AttributeError` on every netvm change of a running qube. The final check uses only what both branches have. The PR text needs at most one clause of this; the proof README has it.
- [V, one clause each] Two behaviour changes beyond the symptom (D2.3; the shape round asked for both to be named). A `default_netvm` change or reset is refused as long as one affected HVM runs on the default net qube, and the error names that qube. A paused HVM on its emulated card is refused at once, where the change used to be deferred until the qube resumed. The second is read from the code (the check runs before the paused branch of the handler) and was not run.
- [F] The lab: nested Qubes OS 4.3.2 under KVM, KSM on in the host and off in dom0 (a functional test, no timing claim), Xen 4.19.6-7, Linux stubdomain 4.3.4-1, dom0 kernel 6.18.66-2. The signed 4.3.55-1 is from `current-testing`.
- [X] Lab qube names, lane names, the names of the scripts.

## What changed in this revision

- `qubes/vm/mix/net.py`: a new method that holds only the new check, called first in the netvm handler. The PR's old head moved the existing "new netvm is halted" check into a new method too; that check now stays where it is. 23 added lines instead of 37 added and 12 removed.
- `qubes/app.py`: the `default_netvm` handler builds the list of qubes once, asks each, then fires the existing event for each. The filter line is not written a third time.
- Tests: one test per behaviour in the two existing classes, 67 lines instead of 127.
- Commit message: new subject without the `vm/net:` prefix, a bare `QubesOS/qubes-issues#6829` line.
- `git diff --shortstat` against the base: 169 insertions and 12 deletions before, 109 insertions and 12 deletions after.

## The commit that ships

- Commit bb91b99fe13b995c6ddff41e3ebbc2a924550fec on `main` 54618967. Tree 655b64f80aa12ca887177435cf811490ce41c748.
- It merges into `main` a9419362 without conflict, and its two test modules pass on the merged tree.
- Council: plan round 1, patch round 2 (2 blocking points, answered), patch round 3 (clean, on the commit before its last change; two Gemini critiques, because the GPT and Opus critics ended with provider errors), shape round 4 on tree 655b64f8, commit bb91b99f (clean, three `ship`: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5).

## Models, for the disclosure line (from the lane records and transcripts)

- Finding: users (the issue is theirs). Reproduction and the PR's earlier head: Claude Opus 5.5 (lanes IF10 and IF10-6829-REWORK, every step on `anthropic/claude-opus-5-5`). Nothing of that head ships.
- Patch of this revision: Claude Fable 5.2 wrote the design, `qubes/app.py`, the check and the commit message. Claude Opus 5.5 wrote about 14 of the test lines (the path-specific xenstore mock, the bytes value, the step for a stopped qube) and the docstring word "Linux" while the session ran on a fallback; Fable read them and kept them.
- Verification: Claude Opus 5.5 wrote the live run's scripts and ran the first run (17:03 to 18:51 UTC); that run failed because of Opus's own form of the check. Claude Fable 5.2 found the cause in qubesd's journal, ran the second run on the final code and wrote the proof README. Unit arms and CI on the final tree: Claude Fable 5.2.
- Review: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 in the council rounds; Gemini (lane IF10-gemrev) reviewed the earlier head.
- Text: to be written by the prose step.
