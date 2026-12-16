# RESUBMIT-V3-gui-daemon: summary

Both open PRs of ours in QubesOS/qubes-gui-daemon are brought to the 15 Dec standards and queued as `pr-revision` items. Nothing was pushed or posted. Writer of record: Claude Opus 5.5 (the writer gate moved this lane off Fable 5.2; `PI_MODEL=claude-opus-5-5` in both sessions).

| PR | keep or rewrite | commits | diff before and after (`git diff --shortstat`) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-gui-daemon#198](https://github.com/QubesOS/qubes-gui-daemon/pull/198) `[sec:mid]` | rewrite, reusing the 14 Dec rework's commit unchanged | 1 (`a6e4c06b`, tree `8d6de2cc`); no test commit: the repository has no C test harness | head: 2 files, 178+ 38-; revision: 2 files, 41+ 33- (18+ 10- with `-w`) | build with `-Werror` (0 warnings), black and the microphone tests (9 of 9) on `main` and on the commit (16 Dec). End to end on bare-metal Qubes OS 4.3.2 (14 Dec, same tree), bytes the qube got after detach for `main`, revision, `main` again: slow reader 881,852 / 0 / 881,850; detach took 64,178 / 24 / 64,043 ms; no reads across detach and reattach 529,052 / 0 / 529,052 | `proof-for-publish/QubesOS__qubes-gui-daemon__198-revision/` (the published tracker folder of `a1ef3c18`, plus `logs/build/`, the 16 Dec checks and the model line) | `JUDGE-QUEUE/items/RESUBMIT-V3-gui-daemon-PR-198-revision.json` |
| [QubesOS/qubes-gui-daemon#190](https://github.com/QubesOS/qubes-gui-daemon/pull/190) `[bug:mid]` | rewrite to the limit change alone (`#define` plus the protocol header include) | 1 (`a1ecf0e9`, tree `c1befca7`); no test commit: no C test harness | head: 1 file, 33+ 19-; revision: 1 file, 2+ 1- | build with `-Werror`, black, microphone tests 9 of 9 on `main` and the commit. End to end on Qubes OS 4.3.2 in a KVM VM (16 Dec, `t190v3e.sh`, each case checked to run the installed binary): a 2560x1600 paste ends the target's `qubes-guid` on `main` and on `main` again and arrives with the revision; with the revision text, 400x300 and 4096x4096 (67,108,864 bytes) arrive; a target that stops reading ends `qubes-guid` on paste 2 on `main` and on paste 13 with the revision; full-screen screenshots of each case | `proof-for-publish/QubesOS__qubes-gui-daemon__190-revision/` (new) | `JUDGE-QUEUE/items/RESUBMIT-V3-gui-daemon-PR-190-revision.json` |

Neither PR has a review or a request from a maintainer, so neither item has a `reply_file`. The one comment on #198 (DemiMarie, 14 Dec: "pacat-simple-vchan certainly should not block") asks for nothing.

## Councils

- #198 code: COUNCIL/RESUBMIT-gui-daemon-198 rounds 1 to 5 (14 Dec: plan, patch, shape on this tree) and COUNCIL/RESUBMIT-V3-gui-daemon-PR-198 round 1 (16 Dec: shape on tree `8d6de2cc`, GPT 6.3 Astra, ship, 0 blocking points).
- #198 text: COUNCIL/RESUBMIT-V3-gui-daemon-PR-198-body round 1 (cut-only and reader, GPT 6.3 Astra, clean).
- #190 code: COUNCIL/RESUBMIT-V3-gui-daemon-PR-190 round 1 (plan, GPT 6.3 Astra: 3 blocking points on accuracy, fixed in the text, CHOICE C), round 2 (patch, GPT 6.3 Astra: 2 blocking points asking for the 64 MiB case, the stop-reading limit before and after, and a screenshot pair, answered by the 16 Dec run) and round 3 (shape on tree `c1befca7`, GPT 6.3 Astra, ship, 0 blocking points, TREE recorded).
- #190 text: COUNCIL/RESUBMIT-V3-gui-daemon-PR-190-body rounds 1 to 3 (cut-only and reader, GPT 6.3 Astra, clean). In round 2, `council.py` didn't pass the request to shorten the testing fold to the cut critic, because prose rounds ignore `--question`. So the writer wrote a second draft from the fact sheet, with five sentence slots for the fold, and round 3 cut it. body.md is round 3's cut text minus one sentence the reader skimmed.

## Model record (from the transcripts: this session 163 assistant messages, first attempt 243, all `claude-opus-5-5`, no refusal fallback)

| Step | #198 | #190 |
|---|---|---|
| Finding | an earlier AI audit session, model not recorded | an earlier AI audit session, model not recorded |
| Code and commit message | Claude Opus 5.5 (record path) and Claude Fable 5.2 (playback flag, comments, commit message), 14 Dec, lane RESUBMIT-CODE-gui-daemon (its transcript: Fable 5.2 and Opus 5.5, plus Gemini 4 Neon for internal notes only) | Claude Opus 5.5 (chosen and lab-tested on 15 Dec, lane RESUBMIT-CODE-gui-daemon-w2a; commit recreated and message rewritten on 16 Dec, this lane) |
| Verification | Claude Opus 5.5 and Claude Fable 5.2 (14 Dec, bare metal); Claude Opus 5.5 (16 Dec checks) | Claude Opus 5.5 (12 Dec bare-metal record, 15 Dec runs, 16 Dec run) |
| Reviews | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 (14 Dec); GPT 6.3 Astra (16 Dec shape) | GPT 6.3 Astra (plan, patch, shape, 16 Dec) |
| PR text | Claude Opus 5.5 in a clean writer context; cuts and reader test by GPT 6.3 Astra; two restored security grounds and the disclosure sentence by Claude Opus 5.5 | Claude Opus 5.5 in a clean writer context (two drafts); cuts and reader tests by GPT 6.3 Astra; one sentence deleted and the disclosure sentence added by Claude Opus 5.5 |
| Decision, facts, push notes, queue item, proof README | Claude Opus 5.5 | Claude Opus 5.5 |

## Checker warnings, answered

- #198: as recorded in the earlier part of this lane. Commit message 0 WARN; shape 1 WARN (74 changed lines, 28 without whitespace: `send_rec_data()` is indented under the new loop); body 1 WARN (a semicolon the cut round left, joining one claim and its evidence scope); proof README 15 WARN, 12 of them in the 14 Dec text.
- #190 commit message, 1 WARN, prefix `gui-common:`: kept. It names the changed directory, and 8ab0f63 in this repository's history uses it.
- #190 shape: 0 WARN. Body: 0 WARN. Proof README: 31 WARN, all about long or dense method sentences on the proof page (identifiers, parentheticals, semicolons). They are kept because that page documents the commands and names a reader types; it isn't the PR text.

## Lab use

- e2e1-lab2 (shared nested Qubes OS 4.3.2, KSM off), under LOCK and LOCK.display, every swap in SWAP.log. Four runs on 16 Dec. `t190v3.sh` and `t190v3d.sh` were stopped before results. `t190v3b.sh` was stopped after its revision phase turned out to paste through a stale `qubes-guid`: its process match missed the self-restarted `qubes-guid -f` form. `t190v3e.sh` is the one used. After each run the official 4.3.20 packages were restored: header hashes OK, `rpm -V` clean, SELinux module count unchanged.
- The throwaway qubes paste-template, paste-source and paste-target and the RPM copies were removed at 03:57:14Z (`cleanup-v3.sh`, 0 left). Only logs and scripts stay in /root/e2e/RV3GD (636 KB).
- Two manual steps on lab2 are in SWAP.log and the proof page. At 02:19 the test program in paste-target was started by hand, and at 02:47 the target qube's GUI agent was restarted by hand. Both happened during t190v3b.sh, whose revision results aren't used.

## Tracker note (no PR, no issue)

`TRACKER-NOTES.md`: `qubes-guid`'s two send-buffer error dialogs never appear in dom0, because they run `/usr/bin/xmessage` and Qubes OS 4.3.2 dom0 doesn't have it. Same on `main` and with #190. Non-security and found by our own testing, so it stays in the tracker.

## For the judge

- #198 is `[sec:mid]`: security grounds are in the first lines of its body and in the queue item's notes. #190 is non-security, so the pipeline's one-open-PR-per-repository pacing applies to it.
- Both bundles need `4d8c2519ec70` and were checked against a clone of upstream: `a6e4c06b` with tree `8d6de2cc`, and `a1ecf0e9` with tree `c1befca7`.
- #190's body has three placeholders: PROOF_URL, SHOT_MAIN_URL and SHOT_REV_URL. push.md says what each one maps to.


## Hold fix, 16 Dec 08:07 UTC (Claude Opus 5.5)

The pre-judge held RESUBMIT-V3-gui-daemon-PR-190-revision because body.md still had SHOT_MAIN_URL and SHOT_REV_URL in it. Following the orchestrator decision of 07:18Z, both are now raw permalinks at proof commit e6bda3776427a7e9055fb846d404bca05c7996d2 (shots/190-main-2560x1600.png and shots/190-rev190-2560x1600.png). Both files exist at that commit as Git LFS objects, and each URL returned 200 image/png anonymously (69240 and 69222 bytes). Only those two lines changed, and the old body is kept as PR-190/body.before-shots-20261216.md. style-check --kind pr-body gave 0 failures and 0 warnings. The new body sha256 is 57f8d08f14f6e5df12f9088f1e451cfdf5b0fe5c7257e3e0b358faa4251d6687, and it is recorded in the item as body_sha256 and in proof_placeholders_replaced. This was a link change only, so there was no new prose round. No other item was held.
