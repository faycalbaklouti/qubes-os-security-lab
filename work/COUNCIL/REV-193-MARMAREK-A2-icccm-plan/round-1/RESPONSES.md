# Responses, REV-193-MARMAREK-A2-icccm-plan round 1 (critic GPT 6.3 Astra; author Claude Opus 5.5)

Correction, 16 Dec 2026 ~15:05Z (Claude Opus 5.5, session 01a27f47): the author of this round's input and of this record was Claude Fable 5.1 (session 01a27ef5, all 173 assistant messages anthropic/claude-fable-5-1), not Claude Opus 5.5 as the heading and council.py's SUMMARY.md (started with --author anthropic/claude-opus-5-5) say. The critic's model is unaffected.

## Blocking

1. The planned reply predicts a test result ("the override-redirect results unchanged"). Accepted. The plan's text section no longer predicts: the reply and the body are written after the live run from what it measured, through prose_writer.py, and FACTS.md carries only measured results. The reuse checks run on the new tree in two forms, an immediate unmap-and-map-with-override-redirect and the same after 1.5 s (m193wd.py), classified as popup on the root window (legitimate), managed in a frame, or override-redirect inside a frame (the bug), and the earlier reuse and quick cases of m193a2.py run again on the new tree too.

2. FACTS.md mixes two revisions. Accepted. After the live run FACTS.md is written again for the new tree: the symptom, cause and security grounds stay, the result tables, behaviour claims, log excerpts and screenshots come from this run on the new tree, and the one earlier run kept as evidence (run 1 on bare metal, stock and main) is named as such. Proof and screenshot links use the tracker commit once published, as the earlier item did (pinned to a commit by the hold fix).

3. The live test lacks the control that isolates the withdraw change. Accepted, with one correction. The run compares main (4d8c2519), the PR head (e8336df4, tree acc76afa) and the new tree on the same host in one session: the withdraw check (5 tries each: window state, parent, WM_STATE and _NET_CLIENT_LIST after the unmap, then whether the qube's remap shows the window again), then on the PR head again after the new tree ("reverted": the PR head is the new tree without the withdraw commit, since the move commit changes no behaviour), then stock. Whole-screen captures of each step on each build. The build and lint commands ran on each commit (check-icccm-20261216.log: 0 warnings, black clean on both). The override-redirect reproducer of the earlier rounds (5 minimized, 105 race, 5 reuse, 5 quick tries) and the must-keep list run on the new tree; main's result for the reproducer is on the proof page from run 6 and run 1 and isn't repeated here, because this change doesn't touch that path.

4. The publication sequence omits the review and evidence gates. Accepted. The two commits are rebased onto the signed PR head e8336df4 (tree unchanged, 04b30a80), so the push extends the remote head and needs no force; the queue item says so. The order is the judge's (JUDGE-QUEUE/README.md): shape verdict on tree 04b30a80, style checks, the published proof, then the push, the body, then the reply. The plan's order section is corrected.

## Non-blocking

5. Prefer XWithdrawWindow(). Accepted; option A. The comment names ICCCM 4.1.4 and says why: the window manager may already have unmapped the window.
6. Keep the extraction local. Accepted; option A: handle_unmap() beside handle_map(), CHECK_LEN kept in the dispatcher, the docked exclusion, is_mapped and the whole-screen exception unchanged, the other two unmaps, invisible mode and the pending flag untouched.
7. Separate commits. Accepted; option A, two commits, the ICCCM rationale in the second.
8. Attribution of the API preference. Accepted: #362 and #484 are other maintainers' reviews in other repositories; the plan now cites only this file's XIconifyWindow() idiom and the repository guide.
9. Keep the live RPM run, captures and restoration. Accepted (t193wd.sh does all of it and logs KSM run=0). i3 isn't run on this tree, so the body won't claim it for this tree.
10. Fact placement for the body. Accepted: the pending-map protection and the withdraw are explained separately in FACTS.md; the testing goes into the bold spoiler, decisive lines into plain folds, Fixes and the disclosure last.
11. One direct reply. Accepted: the reply is written by prose_writer.py from the measured facts; "I moved the unmap handling to handle_unmap() and used XWithdrawWindow()" is the shape it starts from.
