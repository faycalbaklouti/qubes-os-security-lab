# RESUBMIT-V3-BawdyAnarchist-quBSD: summary

Lane work by Claude Opus 5.5 on 16 Dec 2026, host `qubes-lab-aws2`. The writer gate chose Opus 5.5 because Fable 5.2 access is constrained (`family.note`). The session ran on the `anthropic` route until 03:58Z and on `ai-gateway-anthropic` after a provider failure. Both routes serve the same model, and the transcript `/srv/lanes/RESUBMIT-V3-BawdyAnarchist-quBSD/out.jsonl` names it on every assistant message.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [BawdyAnarchist/quBSD#14](https://github.com/BawdyAnarchist/quBSD/pull/14) | Keep the fix. No earlier writer left a transcript on aws2, so the two lines and the commit message were written again here on the same parent `ff1a077`. | 1: `2887993` "Reset Ctrl/Shift state on key release in xephyr-xclip", replacing `286891d`; same tree `30ed3291` | `1 file changed, 2 insertions(+), 2 deletions(-)` before (`286891d`) and after (`2887993`) | The repository has no tests and no CI, so the PR stays one fix commit. The shipped file is byte-identical to the one built with `-Wall -Wextra -Werror` and tested on 12 Dec (`PR-14/logs/rewrite.txt`). `style-check`: commit-msg and shape 0/0, final body 0 failures and 2 warnings. Council: plan round 1 blocking (answered); shape round 2 `ship`, clean, on tree `30ed3291`; prose round 1 blocking only on the title reader (answered); prose round 2 clean | The 12 Dec FreeBSD 14.5 run of the real broker still holds, because every tested source file is unchanged: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6a2a079081ef079de218e89360f808d807e937a5/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md). No new run and no proof-for-publish folder. | `JUDGE-QUEUE/items/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14.json` (`pr-revision`) |

## Decision (PR-14/DECISION.md)

The bug is two wrong constants in the key-release branch of `process_x_events()`, the only code that writes the Ctrl and Shift flags. The fix sets them back to 0, as the broker's first version (`605900a`) did. That is the change I would write, and the shape critic found nothing to remove. `g_clip.ctrl_dn =` has 2 places on base and 2 on head, and `g_clip.shift_dn =` has 2 and 2.

Why a new commit, although the tree is the same: the brief accepts reused code only from a lane whose transcript a judge can read on aws2. QUBSD-14 (12 Dec cut-down), JQ10 (12 Dec re-sign) and RESUBMIT-CODE-BawdyAnarchist-quBSD (15 Dec) left none there, and the 11 Dec writer is unknown. So I wrote the two lines and the message again in this session. The file came out blob `b9da3c19`, the tested one. The new subject drops the `xephyr-xclip:` component prefix, which none of the repository's 1,774 non-merge commits uses. The PR has no review, so the force-push displaces nothing. I didn't rebase: `main` `19a380f` hasn't touched `c_code/` since `ff1a077`, and `git merge-tree` exits 0.

Security grounds (tag `[sec:low]`, unchanged, same as #13's queued title): a malicious program in a jail whose Xephyr display has the focus can read text copied in another jail's display without a paste. The broker's spec promises to prevent exactly that (line 123). The precondition is the opt-in broker, one Ctrl press since it started (any Ctrl+C counts), a copy under 20 seconds old, and a plain `v` typed into that window. It was shown on FreeBSD 14.5 with the real broker and two Xephyr displays: served 3 of 3 before, denied 3 of 3 after. Those test clients were `xclip` on the host; the jail boundary comes from the design.

## Model record (each step, from this lane's transcript, the council records and RESUBMIT-ATTRIB/attribution.json)

| Step | Model |
|---|---|
| finding | unknown (attribution record after DEEP-ATTRIB: no record names the session that found it) |
| verification | Claude Opus 5.5 (lane QUBSD-14, 12 Dec, the FreeBSD 14.5 runs); Claude Opus 5.5 (this lane, the tested patch applied to `ff1a077` gives the shipped blob) |
| code (two lines, commit message) | Claude Opus 5.5, this lane |
| decision, plan, facts, push.md, bundle, queue item | Claude Opus 5.5, this lane |
| review | Claude Opus 5.5 (JQ10, 12 Dec); GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (shape round, 15 Dec, same tree); GPT 6.3 Astra (plan round, shape round and prose rounds 1 and 2, 16 Dec). Each council critic answered on its own model (`actual:` column in each SUMMARY.md) |
| text | Claude Opus 5.5 (`prose_writer.py` in a clean context, run 4; `MODEL.txt`), cut-only edits by GPT 6.3 Astra; one restored phrase and the disclosure sentence by Claude Opus 5.5, this lane |
| kind judgement | Claude Opus 5.5 (JQ10, 12 Dec: `sec:low`); Claude Opus 5.5 (PRIORITY-REJUDGE-20261215 of #13: same tag) |

No refusal fallback answered any step. The only route change was the provider failure at 03:58Z, which kept the same model.

## Style-check warnings answered

- Commit message (`--kind commit-msg`): 0 failures, 0 warnings.
- Branch (`--kind shape --git`): 0 failures, 0 warnings; tree `30ed3291` recorded in the shape round's `TREE.txt`.
- Body (`--kind pr-body`), 0 failures and 2 warnings:
  - W12, two possessives in the first sentence ("a jail's focused Xephyr display ... another jail's display"): kept, because the two possessives name the two jails the boundary separates, and an `of` phrase would make the lead longer. The cut critic left them in both rounds.
  - S11, a quote and a link in the spec sentence: kept, because it is the project's own wording of the isolation promise with its source, which carries the security grounds. Both readers skimmed it, so it is answered in RESPONSES.md.
- The INFO items (S2 heavy subject, visible words 219) are information. The repository has no merged PR with a description to compare against.

## What the writer and the council changed, and what I didn't take

- Writer runs 1 to 3 were discarded before any council round. Run 1 had the precondition outside the first paragraph and seven testing sentences, because my fact sheet didn't place them. Run 2 failed `security-grounds` ("what was shown"). Run 3 named no attacker and put `Related to #13` above the folds. I fixed FACTS.md each time; run 4 met every rule. All runs are kept in `PR-14/logs/`.
- Prose round 1: I took 10 cuts. I restored "I reproduced this" (security grounds), rejoined one sentence the cut had split (testing fold back to five sentences), and dropped "`main` hasn't changed the broker since". I rejected the title reader's point 2, because a PR title is the commit subject plus the tag (D2.1), as RESUBMIT-V3-core-admin-linux-PR-250 did.
- Prose round 2: clean. I took 6 of the 7 cuts and restored "I reproduced this" again (round-2 RESPONSES.md). The final body is the cut text plus that phrase.

## Not part of this PR, nothing queued

- The spec says the copy lease lasts 10 seconds, but `COPY_LEASE_MS 20` gives 20. That is a documentation mismatch with no user impact.
- Both Ctrl keys share one flag, and so do both Shift keys. With the fix, releasing one while the other is held denies the next paste. That fails closed, the first version behaved the same, and it is answered in DECISION.md if the maintainer asks.
- No reply is owed: nobody commented on, reviewed or labelled #14. So the item has no `reply_file`.
- Duplicates checked: `docs/submissions.md` lists only our #14 and #13, and the only open PR on the repository is ours. The sibling item `RESUBMIT-V3-ISSUES-other-1-quBSD-13` edits #13 and points to #14. This item supersedes the held `RESUBMIT-CODE-BawdyAnarchist-quBSD-14`, which is never posted.
- VMs, labs, locks: none started. The local clone and worktree are scratch under `/srv/lanes/RESUBMIT-V3-BawdyAnarchist-quBSD/scratch/` on aws2 and are removed at the end.

## Records

- Lane: `NOTES.md` (skills and guide lines, timeline, counts), `PR-14/` (DECISION, PLAN, FACTS, push.md, body.md, title.txt, commit-msg.txt, the format-patch, `quBSD-14-v3.bundle`, ex1-3, TREE.txt, HEAD.txt, `logs/`).
- Council: `COUNCIL/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14/round-1` (plan) and `round-2` (shape, with TREE.txt), and `COUNCIL/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14-body/round-1` and `round-2` (prose). Every round has SUMMARY.md and RESPONSES.md.
