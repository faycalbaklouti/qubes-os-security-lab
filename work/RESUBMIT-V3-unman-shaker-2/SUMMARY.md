# RESUBMIT-V3-unman-shaker-2: SUMMARY

This lane brought our open PR unman/shaker#38 up to the standards of 15 Dec 2026, as its code author. The plan was
to keep the posted commit, but the removal-only shape round on that tree said `shrink`. Its `</dev/null` left the
logging line's `exec cat` as dead code, and deleting that reader fixes the bug with less code. I applied only that
removal, re-ran the live proof with three arms, and got a clean shape round on the new tree. The item is queued as
`pr-revision`.

The lane ran on Claude Opus 5.5 (the writer gate's model while Fable 5.2 access is constrained; `PI_MODEL=claude-opus-5-5`,
354 of 354 assistant messages in `out.jsonl`).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T06:59Z
guide read: no `references/repos/shaker.md` and no `STYLE-*/repos/shaker.md` exists, 2026-12-16T06:59Z. The
conventions come from the repository (unman's `<Component> - <summary>` subjects, no tests, no CI) and from the
earlier lane RESUBMIT-V3-unman-shaker.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [unman/shaker#38](https://github.com/unman/shaker/pull/38) `[bug:mid]` | rewrite by removal: abb38d4 (tree 2e22e0cf) becomes 3f3ae124 (tree 3ba53389). The logging line drops `exec cat` and its subshell instead of getting `</dev/null`. New subject in unman's form, new title, new body | 1 commit, no test; the repository has no tests or CI, so nothing to split | `1 file changed, 1 insertion(+), 1 deletion(-)` before and after (the line is shorter) | `sh -n`, `dash -n`, `bash -n` pass; `shellcheck -s sh` gives the same 8 SC2086 notes as main. Reproducer on the real file: main bash 0/20, patched 20/20, reverted 1/20; dash 20/20 everywhere. Live on Qubes OS 4.3.2 bare metal with the formula's states, Fedora 44 client: main 0 of 16 operations and 4 of 30 loop clones; patched 16 of 16 and 30 of 30; reverted 2 of 16 and 0 of 30. Debian 13 client: 16 of 16 in all three arms | `proof-for-publish/unman__shaker__git-qrexec-stdin/` (same tracker path as the 12 Dec page: new README, `rerun-d516f94/` and the new patch added, 12 Dec files unchanged) | `JUDGE-QUEUE/items/RESUBMIT-V3-unman-shaker-2-PR-38.json` (`pr-revision`, head 3f3ae124, tree 3ba53389, pr_head_seen abb38d4) |

## Council record

| Item | Round | Critic | Result |
|---|---|---|---|
| `COUNCIL/RESUBMIT-V3-unman-shaker-2-PR-38` | 1, plan | GPT 6.3 Astra | 3 blocking points (revert arm, regression fold, duplicate-check record), all answered; choice keep |
| same | 2, shape, tree 2e22e0cf | Gemini 4 Neon (GPT 6.3 Astra failed after 9 s, not counted) | shrink: drop the dead `exec cat`; applied by removal only |
| same | 3, shape, tree 3ba53389 | GPT 6.3 Astra | clean, ship (`round-3/TREE`) |
| `COUNCIL/RESUBMIT-V3-unman-shaker-2-PR-38-body` | 1, prose (cut and reader), body and title | GPT 6.3 Astra | clean; the final body and title are the cut files byte for byte |

The shrink came in round 2 of the item's three rounds, so the new tree's shape review was round 3, within the
budget. No round 4 was needed. After round 3 only the commit message changed, to drop an "every client" overclaim the
critic flagged; the tree stayed 3ba53389 (`round-3/RESPONSES.md`).

## Model record (from this transcript and the council records)

| Step | Model |
|---|---|
| finding | unknown (DEEP-ATTRIB: no record names the finder) |
| code (3f3ae124) | Claude Opus 5.5, this lane; it replaces abb38d4, whose line Claude Opus 5.5 wrote on 12 Dec |
| verification | Claude Opus 5.5, this lane (live three-arm run, reproducer). The 12 Dec run of abb38d4: models not recorded; reviewed by Claude Fable 5.2 and Gemini 4 Carbon |
| review | plan: GPT 6.3 Astra; shape on 2e22e0cf: Gemini 4 Neon; shape on 3ba53389: GPT 6.3 Astra; prose: GPT 6.3 Astra; pre-posting review on 12 Dec: unknown |
| text | body: Claude Opus 5.5 via `prose_writer.py`, cut by GPT 6.3 Astra; facts, commit message, title, disclosure, proof README: Claude Opus 5.5 |
| kind judgement | `bug:mid` from 12 Dec (model not recorded), kept by Claude Opus 5.5 |

## Lab

perf2bm (KSM-free bare metal, Qubes OS 4.3.2), 07:17Z to 08:06Z. Throwaway qubes `e2e-rv3sg2-git`, `-fc` and `-deb`,
with no netvm and no dom0 package change. LOCK was not taken: the run swapped no package, and another lane held the
LOCK for a dom0 swap. qubesd kept one start time through the run. START and END lines are in `/root/e2e/SWAP.log`.
The END check showed 0 qubes left, no `/srv/salt/git`, no policy file, and `/root/e2e/RV3SG2` removed. During the
reverted arm's loop, another lane's broken policy file (07:49:11Z to 07:49:41Z) made dom0 refuse 3 calls. The loop
was run again (0 of 30), and the proof page says so.

## style-check answers

| Text | Result |
|---|---|
| `PR-38/body.md`, `--kind pr-body --title "Sys-git - fix clone and push hanging on Fedora clients [bug:mid]"` | 0 failures, 1 warning. `lead`: the first sentence names `/bin/sh`. Kept: Fedora comes first, and `/bin/sh` is what decides which clients are affected. Changing it would leave a body that was in no round |
| commit 3f3ae124, `--kind commit-msg` | 0 failures, 0 warnings |
| branch, `--kind shape --git <checkout> --base 963a992` | 0 failures, 0 warnings, tree 3ba53389 |
| proof README, `--kind issue` | 0 failures, 20 warnings. 18 are W11 (identifier density): a proof page has to name the log files, commands and hashes a reader looks up. `lead` names code for the same reason. One S6 long sentence is the policy-refusal caveat, kept in one sentence so the count and its cause stay together |

## Not done

- No reply: no maintainer asked for anything on #38.
- Duplicate check: our only item for this bug is #38 (submissions.md row 258; anonymous search finds no other issue
  or PR about it).
