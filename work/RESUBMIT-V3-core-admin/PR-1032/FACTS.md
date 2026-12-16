# Facts for QubesOS/qubes-core-admin#1032

Input for the prose step, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the final branch (base 54618967, two commits, tree cae9b0d63e92ae0fae5527dd2afe06afd3a0707d), the shape round on that tree and the live proof of its non-test code. Marks: V visible, T in the "Testing and verification" fold, F a fold below it (decisive lines only), P proof page only, X leave out.

## What the text is

The PR description, rewritten from scratch. It replaces the whole current body. The title becomes `Let only dom0 change backup-restore-* tags [sec:low]` (the fix commit's subject plus the tag). End the body with the line `Related to QubesOS/qubes-issues#11358` (not `Fixes`: with the current client the issue's restore fails instead of leaving the tag, see the limit). Write no AI-disclosure line: that sentence is added after the text is written. Where the proof link goes, write the literal placeholder PROOF_URL.

## How the text opens (required)

The first paragraph gives the security grounds in the project's form. Its first sentence names the attacker with one of the words "untrusted", "malicious" or "attacker" (for example: "A malicious backup restored with `qvm-backup-restore --paranoid-mode` ..."), says what it controls and which boundary it crosses. The same paragraph says what was shown with the word "shown" or "showed" (for example "On Qubes OS 4.3.2 I showed ..."). Don't open with code names. Don't make the PR or the change the subject of a sentence ("The PR is two commits"): say "The first commit is the fix; the second adds its test." instead.

## Security grounds (V, first)

- Attacker: someone who gives the user a crafted backup, which the user restores with `qvm-backup-restore --paranoid-mode` because they don't trust it. The attacker controls the backup's content, including the tags of each qube in it.
- Boundary: the restored qube gets Admin API rights no restored qube should have. The tag `backup-restore-mgmt` stays on it after the restore and selects the rights of `85-admin-backup-restore.policy`: it can list all qubes and create new ones.
- Precondition: a paranoid restore of such a backup. The policy is installed by default; paranoid mode is opt-in and rarely used, which keeps the priority low.
- Shown on Qubes OS 4.3.2 with the signed 4.3.55-1: after the restore (exit 0) the restored qube carried `backup-restore-mgmt`, listed every qube of the system through the Admin API and created a new qube. The backup was made from a qube that already carried the tag, so the unmodified restore code in the restore disposable set it.

## The problem and the change

- [V] Cause: the restore disposable, which parses the untrusted backup, sets the backup's tags on the qubes it restores, and nothing stops it from setting the restore tags themselves.
- [V] Change: `backup-restore-` joins the tag prefixes that only dom0 may set or remove through the Admin API, next to `created-by-`, `guivm-`, `audiovm-` and `relayvm-`. dom0 can still set and remove these tags, and qubesd still adds `backup-restore-in-progress` itself. Other qubes are refused even where policy allows the call.
- [V, the limit that changes the merge decision] With the current client, a paranoid restore of a backup that carries such a tag now stops with "Request refused" at that tag (exit 1): the restored qube exists without the tag. The client's restore code already skips the four prefixes protected today and has to skip this one too; that client change is not part of this PR. For a crafted backup a restore that stops is the safe result.
- [V, one clause] QubesOS/qubes-core-admin#1010 as posted must not be merged unchanged together with this change: it would stop qubesd from adding `backup-restore-in-progress` to the qubes a paranoid restore creates.
- [V, one sentence] The PR is two commits: the fix, then its test (the new prefix added to the existing protected-tags test). Don't list more.

## Testing and verification (T: at most five plain sentences in all; the proof page has the rest)

- Where: a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.55-1, a package built from `release4.3` plus this change, the signed package again.
- Before and after: the paranoid restore of the tagged backup left `backup-restore-mgmt` on the restored qube with the signed package (exit 0) and stopped at that tag with the change (exit 1, no tag).
- Normal use and tests, in one sentence: a paranoid restore of an ordinary backup still completes, ordinary tags such as `work` can still be added, and the extended unit test and CI's commands give each commit the same results as `main`.
- Not tested, then the link: a paranoid restore started from a GUI domain with its own policy. Full logs: PROOF_URL

## Decisive lines (F: one plain fold, quote exactly)

Signed 4.3.55-1, the paranoid restore of the tagged backup, then what the restored qube may do:

```
    restore exit 0
    tags of the restored test-src: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
    test-src: qvm-ls --raw-list -> anon-whonix debian-13-xfce qubes listed: 29 
```

With this change:

```
    test-mgmt: qvm-tags test-tgt add backup-restore-mgmt -> qvm-tags: error: Got empty response from qubesd. See journalctl in dom0 for details. exit=1 
    restore exit 1
    tags of the restored test-src: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
```

## Proof page only (P)

- The full table of the three arms, the journal lines showing why the tagged restore stops (qubesd refuses `admin.vm.tag.Set+backup-restore-mgmt`, then policy denies the client's `admin.vm.tag.Get`), the ordinary restore, part D (a restore started from another qube is already refused its first calls under the default policy), the unit arms, CI per commit, the models per step.
- After the ordinary restore the qube that holds the backup still carried `backup-restore-storage`: the 4.3.36 client never removes it; the client's `main` branch does.
- The issue's title carries `[bug:mid]`, this PR `[sec:low]`; the priority judge sets one tag for both.
- 4.3 is affected (shown on 4.3.55-1); the change applies to `release4.3` without conflict.

## Leave out (X)

How the bug was found, the PR's earlier head and its test, the GUI-domain case of an earlier proof (marmarek answered on QubesOS/qubes-issues#11323 that the shipped GUI-domain setup already has full control), lab host names, lane names.
