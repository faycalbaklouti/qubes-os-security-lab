# RESUBMIT-V3-core-admin-linux-2: summary (Claude Opus 5.5, 16 Dec 2026)

Lane run by Claude Opus 5.5 (the writer gate's model at the start; one turn went through the ai-gateway-anthropic route of the same model). The three final texts were written by Claude Fable 5.1 through prose_writer.py. Critic in every council round: GPT 6.3 Astra. Nothing was pushed, posted or mailed.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255) `[sec:mid]` | keep the code and the commit (Claude Fable 5.2, lane REV-255-FABLE); new body only | 1, unchanged: 42fdf229, tree f35a6e23 (no test commit: no unit tests for dracut modules) | 2 files, 32+ before and after | none re-run (tree unchanged): 14 Dec boots of this commit, 18 of 18 dom0 and 26 of 26 direct boots as expected, CI 45 passed | published page da82577fa (`QubesOS__qubes-core-admin-linux__255-no-hostonly`) | `JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-linux-2-PR-255.json` (pr-keep) |
| [QubesOS/qubes-core-admin-linux#251](https://github.com/QubesOS/qubes-core-admin-linux/pull/251) `[bug:mid]` | same code written again (earlier author transcript not on aws2), new commit message without the tool trailer | 1: d6baf43a on a2ff2c3, tree 5ba87bf2 (= PR head tree; no test commit: no unit tests for dracut hooks) | 1 file, 4+ 1- before and after | 12 Dec dom0 reboot (same tree): stock left 00:1f.2 on ahci, the change bound both to pciback; 16 Dec dracut 103 harness, 3 arms, 10 command lines, on this tree | new: `proof-for-publish/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/` | `JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-linux-2-PR-251.json` (pr-revision) |
| [QubesOS/qubes-core-admin-linux#253](https://github.com/QubesOS/qubes-core-admin-linux/pull/253) `[bug:mid]` | withdraw: close with one comment, push nothing | none ship | 4 files, 150+ before; no diff after | none needed (no tree ships) | 12 Dec page 98143e223 stays | `JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-linux-2-PR-253.json` (pr-withdraw) |

## Decisions, in short
- #255: the code is Fable 5.2's (checked in its transcript on aws2) and the shape round said ship for tree f35a6e23. marmarek's design question (are the LUKS devices enough for the signed UKI, or an explicit list too?) is open in the thread since our reply of 15 Dec, so the code waits for him. The new body keeps the one limitation visible (a no-hostonly initramfs no longer boots a root LV that needs a PV outside the LUKS devices on the command line) and ends with that question. No reply is owed.
- #251: the trailer had to go, and the code's earlier author can't be checked on aws2, so this lane wrote the four lines again; the tree is byte-identical. The plan round found a second behaviour change; a new harness run showed that dracut's `getargs` can't tell a bare option from the literal value `rd.qubes.hide_pci`, and that an invalid earlier value is ignored on stock and checked with the change. The commit message now states both.
- #253: a symptom fix (the cause has its own PR, QubesOS/qubes-core-admin#1016), no user report, code mostly by Gemini 4 Carbon, and defects found on 15 Dec. Both councils (15 and 16 Dec) chose withdrawal.

## Shape rounds
- #255: council `RESUBMIT-V3-core-admin-linux-2-PR-255` round 2, ship, tree `f35a6e23e7554513029fef6bdf44459b9eaecf7e` (code author Claude Fable 5.2, critic GPT 6.3 Astra).
- #251: council `RESUBMIT-V3-core-admin-linux-2-PR-251` round 3, ship, tree `5ba87bf29a6b247b952da9ad8ce27f3449c25af9` (author Claude Opus 5.5, critic GPT 6.3 Astra).
- #253: none, no tree ships (recorded reason).

## Councils (folders under COUNCIL/ on the lab host, each round with SUMMARY.md and RESPONSES.md)
- `-PR-255`: r1 plan blocking (3 points, answered), r2 shape ship. `-PR-255-prose`: r1 clean.
- `-PR-251`: r1 plan blocking (4 points, answered), r2 patch clean, r3 shape ship. `-PR-251-prose`: r1 clean.
- `-PR-253`: r1 plan clean (withdraw), r2 reply clean.

## Models, per step (from this lane's transcript, the council records and RESUBMIT-ATTRIB/attribution.json)
- #255: finding Claude Fable 5.2; verification Gemini 4 Carbon (first reproduction), Claude Fable 5.2 and Claude Opus 5.5 (tests of this commit); code Claude Fable 5.2 (REV-255-FABLE attempt 1); review Claude Opus 5.5 (12 Dec judge), GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (REV-255-FABLE councils), GPT 6.3 Astra (this lane); text Claude Fable 5.1, cuts GPT 6.3 Astra, edits and disclosure Claude Opus 5.5; kind judgement Claude Opus 5.5 and GPT 6.3 Astra.
- #251: finding unknown; verification Claude Opus 5.5 (12 Dec reboot, 15 and 16 Dec harnesses), Claude Fable 5.2 (advisory review field); code Claude Opus 5.5 (this lane, written again); review Gemini 4 Carbon and Claude Opus 5.5 (10 Dec), GPT 6.3 Astra and Gemini 4 Neon (15 Dec), GPT 6.3 Astra (this lane); text Claude Fable 5.1, cuts GPT 6.3 Astra, one scope fix and disclosure Claude Opus 5.5; proof README Claude Opus 5.5; kind judgement Claude Opus 5.5 and GPT 6.3 Astra.
- #253: finding unknown; verification Claude Opus 5.5 (12 Dec); code on the PR Gemini 4 Carbon (not kept); review Claude Fable 5.2 and Gemini 4 Carbon (11 Dec), GPT 6.3 Astra and Gemini 4 Neon (15 Dec), GPT 6.3 Astra (this lane); decision Claude Opus 5.5; comment Claude Fable 5.1, cuts GPT 6.3 Astra, disclosure Claude Opus 5.5.

## Style-check WARN answers
- #255 body: W12, two possessives in one sentence of the cut text ("the second disk's system ... dom0's LUKS container"), the project's own phrasing; kept.
- #255 shape: WARN size, 32 changed lines; reason in PR-255/DECISION.md (two image kinds need two paths; the option-based design was 87 lines more).
- #251 body: lead names `rd.qubes.hide_pci`, the option users type and search for; S6 on the disclosure sentence, its fixed one-sentence form.
- #251 proof README: lead names the option, the page's subject.
- #251 commit message, shape, #253 comment: 0 warnings.

## For the orchestrator
1. Kind `pr-withdraw` (#253) isn't in the executors' list; a judge or you carry it out (one comment, then close), as for the held w2a-1007/1010 withdraw items. It replaces the held RESUBMIT-CODE-core-admin-linux-w2-253-withdraw; the new #251 item replaces the held RESUBMIT-CODE-core-admin-linux-w2-251.
2. The bodies end with the one-sentence disclosure of 15 Dec and have no `Models used:` line. `resubmit_apply.py` of 14 Dec on the lab host (both copies) still requires the older form, so the executor must be the version that accepted RESUBMIT-V3-core-admin-linux-PR-250.
3. Proof to publish: `proof-for-publish/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/` (README.md, harness.sh, harness.log; `git check-ignore` clean: the .log file matches the tracker's `!proofs/**/*.log` exception). Replace PROOF_URL in PR-251/body.md with its permalink.
4. #255: if marmarek answers before the body edit goes out, hold the item; his answer may change the design.
5. The GitHub API was rate-limited from about 04:15 UTC; the issue search for #253 had run before that, and #11059 was read from its web page.

## Lab use
No VM, qube, lab lock or dom0 package change on any host. One throwaway container on aws2 (`podman run --rm`) for the #251 dracut harness.
