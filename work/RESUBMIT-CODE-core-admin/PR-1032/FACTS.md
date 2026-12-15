# Facts for QubesOS/qubes-core-admin#1032

Input for the prose step, not a text to post. Written 14 Dec 2026 by Claude Fable 5.2 from the final diff (commit db5f38c6, tree a9842ffc) and the proof folder of this revision. Placement marks: V visible, F fold, P proof folder only, X drop.

## The item

- PR https://github.com/QubesOS/qubes-core-admin/pull/1032, branch `faycalbaklouti:fix/protect-backup-restore-tags`, base `main`. One commit replaces the PR's one commit.
- Title today: `ext/admin: let only dom0 change backup-restore-* tags [sec:low]`. The new commit subject is `Let only dom0 change backup-restore-* tags`, so the title becomes that subject plus the tag.
- Issue: QubesOS/qubes-issues#11358 (ours, no comment by anyone). The commit references it with a bare line, not `Fixes`: with this change alone the issue's restore no longer leaves the tag, but it fails (see the limit below).
- The issue's title carries `[bug:mid]`, this PR `[sec:low]`. An issue and its fix PRs share one tag, so the judge has one of them set again.
- No review and no comment by a person on the PR (read 14 Dec 19:03 UTC).

## Security grounds (first lines of the text, D4.1)

- Who: someone who gives the user a crafted backup, which the user restores with `qvm-backup-restore --paranoid-mode` because they don't trust it. The attacker controls the backup's content, including the list of tags of each qube in it.
- Boundary: the restored qube ends up with Admin API rights that no restored qube should have. The tag `backup-restore-mgmt` stays on it after the restore and selects the rights of `85-admin-backup-restore.policy`.
- Precondition: a paranoid restore of such a backup. The policy is installed by default; paranoid mode is opt-in and rarely used, which is what keeps the priority low.
- Shown, on Qubes OS 4.3.2 with the signed 4.3.55-1: after the restore (exit 0) the restored qube carried `backup-restore-mgmt`, listed every qube of the system through the Admin API (27) and created a new qube. The backup was made from a qube that already carried the tag, so the unmodified restore code in the disposable set it; no modified disposable was used.
- Not shown: anything beyond listing and creating qubes.

## Facts

- [V] Symptom: after a paranoid restore of a crafted backup, a restored qube can keep the tag `backup-restore-mgmt`. It can then list all qubes and create new ones through the Admin API.
- [V] Cause: the restore disposable, which parses the untrusted backup, may set tags on the qubes it restores, and nothing stops it from setting the restore tags themselves.
- [V] Change: `backup-restore-` joins the tag prefixes that only dom0 may set or remove, next to `created-by-`, `guivm-`, `audiovm-` and `relayvm-`. `qvm-backup-restore` in dom0 still sets and removes these tags, and qubesd still adds `backup-restore-in-progress` itself.
- [V, the limit that changes the merge decision] With the current client, a paranoid restore of a backup that carries such a tag now stops with "Request refused" (exit 1) at that tag: the restored qube exists without the tag and without its data. The client's restore code skips the four prefixes that are protected today and has to skip this one too. That client change is not part of QubesOS/qubes-core-admin-client#543.
- [V, one clause] A paranoid restore started from a qube other than dom0 is refused by qubesd now, even where local policy allows its calls. Under the default policy such a qube is already refused the calls it needs first.
- [V, one clause] QubesOS/qubes-core-admin#1010 as posted must not be merged unchanged together with this change: it would stop qubesd from adding `backup-restore-in-progress` to the qubes a paranoid restore creates.
- [V] Verification: live on a nested Qubes OS 4.3.2 lab with the signed `qubes-core-dom0` 4.3.55-1, then the package built from `release4.3` plus this change, then the signed package again. A qube tagged like the restore disposable could add `backup-restore-mgmt` to a qube under restore with the signed package and was refused with the commit. A paranoid restore of an ordinary backup still completes with the commit.
- [V] Proof link: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/README.md` (the judge publishes `proof-for-publish/QubesOS__qubes-core-admin__1032-r2/` and puts its README permalink here).
- [F] The table of the three arms (proof README): the tag calls from a qube tagged `backup-restore-mgmt` (exit 0, refused, exit 0); the same qube adding `work` and `backup` (exit 0 in all three); the paranoid restore of the tagged backup (exit 0 with the tag, exit 1 without it, exit 0 with the tag); what the restored qube can do (lists all qubes; nothing; lists all qubes and creates one); the ordinary paranoid restore with the commit (exit 0, `work` restored, no restore tag).
- [F] The four journal lines that show why the tagged restore stops (proof README): qubesd refuses `admin.vm.tag.Set+backup-restore-mgmt`, then the policy denies the client's `admin.vm.tag.Get`.
- [F] Unit test and CI on the final tree: `test_002_backup_restore_tags_permission` fails on the base with only the test added, passes on the commit, fails with `qubes/ext/admin.py` reverted. The repository's CI commands in a Fedora 41 container: 1073 passed against 1072 on `main`, the same 50 failing or erroring test ids as `main` (storage and pool tests the container can't run), pylint 10.00/10, mypy clean, black unchanged.
- [F] Release 4.3 is affected (shown on 4.3.55-1). The commit cherry-picks onto `release4.3` without conflict.
- [F] The earlier published proof (bare metal, 4.3.53) also showed a GUI domain limited to read-only global rights tagging itself. marmarek answered on QubesOS/qubes-issues#11323 that the shipped GUI-domain setup already has full control, so the PR text should not lead with that case; it was not run again.
- [F] The lab: nested Qubes OS 4.3.2 under KVM, KSM on in the host and off in dom0 (a functional test, no timing claim), Xen 4.19.6-7, dom0 kernel 6.18.66-2, client 4.3.36-1, restore disposable from `default-mgmt-dvm` on the Fedora 44 template. The signed 4.3.55-1 is from `current-testing`.
- [X] Lab qube names, lane names, the names of the scripts, the first run's unusable third arm.

## What changed in this revision

- `qubes/ext/admin.py`: nothing. The one added prefix is the line the PR already has.
- `qubes/tests/ext_admin.py`: one test with one tag instead of a loop over three tag names plus a repeated check, 11 lines instead of 21.
- Commit message: new subject without the `ext/admin:` prefix; it names the qube that gains the rights, says what the change takes away, has no `Co-authored-by` trailer, and ends with a bare issue reference instead of `Fixes`.
- `git diff --shortstat` against the base: 28 insertions and 1 deletion before, 18 insertions and 1 deletion after.

## The commit that ships

- Commit db5f38c6dc5c3299f754ad155b752bc568c07217 on `main` 54618967. Tree a9842ffcd18a276c3b8606cc6e85fb6a8835e157.
- It merges into `main` a9419362 without conflict, and its test module passes on the merged tree.
- Council: plan round 1, patch round 2 (1 blocking point, answered by the live run), patch round 3 (clean), shape round 4 on tree a9842ffc, commit db5f38c6 (clean, three `ship`: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5).

## Models, for the disclosure line (from the lane records and transcripts)

- Finding: Claude Opus 5.5 and Gemini 4 Neon (lane EXP-U23, its model attribution: Opus for the investigation and the first patch, Gemini 4 Neon under a refusal fallback for the live verification and the reports).
- Earlier verification and the PR's earlier head: Gemini 4 Neon under a refusal fallback from Claude Fable 5.2 (lane EXP-U23-ver). Its test lines are replaced.
- Patch of this revision: Claude Fable 5.2 wrote the test and the commit message. The one changed line of `qubes/ext/admin.py` is the line Claude Opus 5.5 wrote for the first head; Fable kept it.
- Verification of this revision: Claude Opus 5.5 wrote the live run's scripts and ran the first run (17:03 to 18:51 UTC); Claude Fable 5.2 read every log, ran the second run (the third arm and the ordinary restore) and wrote the proof README. Unit arms and CI on the final tree: Claude Fable 5.2.
- Review: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in the council rounds.
- Text: to be written by the prose step.
