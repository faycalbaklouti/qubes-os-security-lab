# REV-193-MARMAREK-A2 round 4 (prose: PR body, cut-only with a reader test): responses

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5), 2026-12-16 about 02:05 UTC. Round granted by the orchestrator (GRANT-ROUND-4, 2026-12-16T01:23Z: "round 4, writer card and the 15 Dec standard"). Cut critic and reader: GPT 6.3 Astra. RESULT: clean (0 open reader points).

## How the artifact was made

- The body was written again from scratch with `/srv/lanes/prose_writer.py --item REV-193-MARMAREK-A2-body --kind pr-body` (writer model claude-opus-5-5, MODEL.txt in /srv/prose-writer/REV-193-MARMAREK-A2-body). The writer saw only the writer card, FACTS.md (sha256 ea0f6066d46d295a6b41aa1e405c44c060a906c6e4953d3a6789a31f48b9548b), the patch with its commit message, and three merged bodies of qubes-gui-daemon by marmarek (#177, #173, #168). Its output: body-writer.md, sha256 32f22fa5c7ffc4e4af5470b3cd3e4aae5f00b6a92e461cde35086ed0078ff4b1.
- The four round-3 fixes went into FACTS.md as facts: the measured impact (the qube name and most of the frame, a thin strip stays visible), the real proof and screenshot links on the path the proof is published to (no placeholder tokens), the compatibility facts as the README now states them, and only decisive log lines.
- Before this round, four placement fixes that a cut-only round can't make (style-check on body-writer.md: 3 FAIL, 2 WARN): the three closing sentences became the one required sentence `Written with AI assistance: ...` (FAIL disclosure); `Fixes QubesOS/qubes-issues#11351` moved below the folds (D2.1 item 6, D2.6); the two screenshot links moved from the visible lead into the testing fold's sentence that names the screenshots (WARN testing-visible, D2.5: no proof links in visible text); "I reproduced this" added before the shown clause (FAIL security-grounds: no "what was shown"). The council artifact is body-r4-input.md, sha256 21a0b8d08a6cdee98cf443d4dd41ea8386d9b4e189c93c4e63968815889d07b4 (0 FAIL, 2 WARN).

## The cuts (10 applied, 0 not found)

All ten are taken as cut-body.md has them, with one restoration:

- Cut 2 removed "I reproduced this", the part of the security grounds that says the effect was demonstrated (D4.1; style-check security-grounds FAILs without it). Restored, keeping the rest of the cut: "I reproduced this on Qubes OS 4.3.2 with xfwm4: the qube covered its name and most of the frame without user action."
- The others keep the security grounds, both behaviour changes (the immediate remap; the restore case as the review request) and the testing facts. Checked against FACTS.md and the logs: "5/5 minimized tries and 88/105 races with xfwm4, and 101/105 races with i3" matches logs/run-1.log and logs/run-3.log; "while a window is mapped, framed or awaiting a possible response to its MapRequest" is the patch's condition (`is_mapped || map_request_pending || local_frame_winid`). Dropped by the cuts and not restored, because none is a required fact: "As you suggested" (the reply in marmarek's thread says it), the two identifiers in parentheses, and "A window that gets too big still loses override-redirect" (unchanged behaviour).

## The reader's answer 6 (sentences skimmed)

- "qubes-guid then maps the window as a managed window.": deleted, as the round's rule asks. The next paragraph states the behaviour ("it now opens as a managed window instead of a popup").
- The disclosure sentence: kept (always stays).

## Reader's other answers

- Answers 2 and 3 restate what goes wrong and what the change does, so the lead stands.
- Answer 5 asks whether the pending flag can stay set indefinitely and how the serial comparison handles wraparound. No text added (cut-only round). The flag clears at the next MapNotify of that window, and while it is set the window can only be refused override-redirect, which keeps it managed. The comparison `(long)(ev->serial - map_request_serial) >= 0` is the usual wraparound-safe form. If marmarek asks, the answer goes in the thread.
- Answer 7: the screenshots are linked in the testing fold.

## Final text

/srv/lanes/REV-193-MARMAREK-A2/body.md (lane copy on aws: /srv/qubes-lab/runs/completion-20261212/REV-193-MARMAREK-A2/body.md), sha256 05bfc48141ccad5a612cf4827bf4f64ec59cbbea2898727230a6684ee92e783e, 3,514 bytes, 295 visible words. It differs from cut-body.md (sha256 3a021c5cb88ad40d1ebace0b3eedb61413a1dbb47eb9d10afde67ac6b6cfbda9) only by the restored "I reproduced this", the deleted skimmed sentence and one trailing space that deletion left.

style-check --kind pr-body --repo QubesOS/qubes-gui-daemon --title "xside: do not change override-redirect of a managed window [sec:high]": 0 failures, 1 warning (S6 long sentence on the one required disclosure sentence, kept in that form). No placeholder tokens.

No code changed in this round: tree 1310f3d931f58919048412c6a993e728455a8cf7, `git diff --shortstat origin/main`: 2 files changed, 27 insertions(+), 5 deletions(-), before and after.
