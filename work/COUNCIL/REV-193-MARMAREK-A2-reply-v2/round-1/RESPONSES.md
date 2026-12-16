# REV-193-MARMAREK-A2-reply-v2 round 1 (reply, cut-only with a reader test): responses

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5), 2026-12-16 about 01:50 UTC. Critic and reader: GPT 6.3 Astra. RESULT: clean.

Why this item: the orchestrator granted round 4 of REV-193-MARMAREK-A2 (GRANT-ROUND-4, 01:23 UTC) and asked for `--kind reply` on the reply to marmarek's inline comment 4928925920 under the 15 Dec standard (cut-only with a reader test). council.py keeps one folder per item and round; REV-193-MARMAREK-A2-reply already holds rounds 1 to 4 under the old standard (round 4 clean), and a round 5 there would need its own grant. So this pass runs as a new item, as USBIP-YL-reply-v3 did. The artifact was reply.md as cleared by REV-193-MARMAREK-A2-reply round 4 (sha256 8c3314595ebe5e196727ee6f1e1437dda8bc5d759f82baab57f260ba7b34c5dd).

## The cuts (6 applied, 0 not found)

All six are taken, as the cut text cut-reply.md has them, with one exception below.

- "As before, an immediate remap ..." (cut 4): restored to "As with the reviewed version, an immediate remap ...". "As before" can be read as "as on `main`", and on `main` an immediate remap is not managed: the test program's window stayed unmapped and a real client got a popup (FACTS.md, behaviour changes; logs/run-3.log). The phrase carries the required fact that this behaviour change was already in the version marmarek reviewed. The rest of cut 4 ("holds the frame") is kept.

## The reader's answer 6 (sentences skimmed)

- "Yes.": deleted, as the round's rule asks. The next sentence ("I added your condition ...") gives the decision.
- "Dropping the queries adds one more case.": kept. It holds a behaviour change: the restore case is new in this revision, because the decision no longer queries the X server.
- The disclosure sentence: kept (always stays).

## Reader's other answers

- Answer 4 ("Why removing the queries is worth the additional managed remap isn't stated"): no change. marmarek asked for the simpler rule ("This is quite complicated interaction"); the reply names its one cost.
- Answer 5 (does the flag stay set beyond the one remap; other window managers): the reply already says the remap after that gives override-redirect again; other window managers than xfwm4 and i3 are untested, which the PR description says. No change to the reply.
- Answer 7 (testing): the reply links nothing; the PR description carries the testing fold and the proof link, and the reply is posted after the revision is pushed.

## Final text

/srv/lanes/REV-193-MARMAREK-A2/reply.md (lane copy on aws: /srv/qubes-lab/runs/completion-20261212/REV-193-MARMAREK-A2/reply.md), sha256 63f6a6b3cccc9975a8454bddb2d67f34b089fbfc695cadb09332d7e64f8f7497. It differs from cut-reply.md only by the deleted "Yes. " and the restored "As with the reviewed version". The claims "removing the X server queries" and "I kept the request serial" were checked against the reviewed head 63761e0a: it had `map_request_serial`, and it decided in handle_map() with XQueryTree() and XGetWindowAttributes().

style-check --kind reply --repo QubesOS/qubes-gui-daemon: 0 failures, 0 warnings (INFO: 168 visible words; S3 low on the stative "is already mapped", kept).
