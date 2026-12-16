# PREJUDGE-20261216-0708-5 SUMMARY

skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council 2026-12-16T07:12Z (clear-human-communication rules applied via AGENTS.md; no compaction happened).
Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5, direct, no fallback; own transcript 60+ assistant messages, all claude-opus-5-5). I wrote and edited none of the submitted code or text, and ran no council round.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-gui-agent-linux-PR-280 | post | One commit +7/-1 on the clean shape tree b69eff53, clean prose cut round, no other activity on the PR | pr-body 0 FAIL, 1 WARN (T1 "In a Linux qube," names where the problem happens); commit-msg 0/0; shape 0/0 |
| RESUBMIT-V3-manager-PR-484 | post (with reply) | Code written again by Opus 5.5, +141/-3 instead of +286/-24, no ctypes as marmarta asked; tree 88d84766 clean shape r3; body and reply clean cut texts plus one documented fact correction and one pronoun fix | pr-body 0/0; reply 0/0; commit-msg 0 FAIL, WARN prefix "clipboard:" x2 (module-name prefix, which the repository guide lists); shape 0 FAIL, 5 WARN (size 50: 22 lines are the metadata record; prod-copy and same-stmt match record keys and the file's existing warning pattern) |
| RESUBMIT-V3-manager-PR-485 | post | Tree unchanged (8c730e3f), commits split; body is the 16 Dec readable rewrite, trimmed in a clean cut round. The executor's 24-hour person rule will hold the push until 2026-12-16T16:22:22Z (marmarta) | pr-body 0/0; commit-msg 0/0 x2; shape 0/0 |
| RESUBMIT-V3-manager-PR-486 | post | Tree unchanged (41c8d2aa), commits split; Fable 5.1 body from a clean cut round | pr-body 0/0; commit-msg 0/0 x2; shape 0/0 |
| RESUBMIT-V3-manager-PR-488 | hold | PR closed by marmarta (15 Dec 16:12Z: "rewrite this in normal, readable, concise manner"); the executor posts nothing to a closed PR, and asking her to reopen is the user's call. Before that, the RESUBMIT-V3-manager lane should cut the visible text again (257 words, about 2.5 times the repository's long reference). Code, tree 7373e724 and the four grounds pass | pr-body 0/0; commit-msg 0/0 x2; shape 0 FAIL, 1 WARN (size 35: five display sites, one helper and the progress dialog) |
| RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101 | hold | Order condition not met: qubes-issues#11389, edited at 07:21:34Z, still says #101 also replaces the 123456 empty-field hash, which this revision drops. Lane RESUBMIT-V3-ISSUES-qi-11 should queue an issue-edit cutting that sentence to "QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 quotes the hash."; then this item can post unchanged | pr-body 0 FAIL, 1 WARN (S6 on the one-sentence disclosure, which has to stay one sentence); commit-msg 0/0; shape 0/0 |

Full style-check output: style-check/ in this lane dir (one file per item, plus every commit message and the 484 reply).

## What was checked for every item
- Item JSON, lane DECISION/FACTS/PLAN, every council round (SUMMARY, RESPONSES, TREE), and a diff of the approved body against the last cut text.
- Bundles fetched into clones of the lab's upstream repos: head tree = tree_hash, base = current upstream main, commit split, author and committer faycalbaklouti noreply, no Co-authored-by trailer.
- Transcripts on aws2: RESUBMIT-V3-gui-agent-linux (attempt-1 and out.jsonl), RESUBMIT-V3-manager (03:50 run), RESUBMIT-V3-mgmt-salt-dom0-virtual-machines, MARTA-485-READABLE, EXP-U38, EXP-U38-ver and EXP-U38-FABLE-PATCH. lanes4 doesn't resolve, but none of these items depends on a lanes4 lane: IF3 (the 485 and 486 code) is an OpenCode session recorded in attribution.json.
- Proof pages at tracker 135db2a: numbers in the bodies are present, and the per-step model tables match the transcripts and attribution.json.
- Body and reply bytes re-hashed on the lab host just before the verdicts were written.

## Missing data
- The final anonymous API read was not possible: the shared quota was 0/60 at 07:22Z (resets about 07:58Z). The final read is the GitHub snapshot of 07:20:38Z plus the public PR web pages fetched at 07:23Z. Heads and newest activity match the items. The executor reads the live PR again before it posts.
- The RESUBMIT-V3-manager lane restarted at 07:19:35Z, for #487 only (GRANT-ROUND-4). The files of 484/485/486/488 were unchanged when the verdicts were written.

## Follow-ups for the orchestrator
- PR-101: queue the 11389 issue-edit described above (lane RESUBMIT-V3-ISSUES-qi-11), then re-judge PR-101.
- PR-488: the user decides whether to ask marmarta to reopen; shorten the visible text first.
- PR-485: if the executor's 24-hour person rule writes held/ before 16:22Z, re-queue after that time.
- JUDGE-QUEUE item hashes in `proof_placeholders_replaced` are stale for all six (the pipeline later repointed the proof links). The verdicts use the current bytes.

## Model record (this lane)
- Judging, all checks, verdicts and this summary: Claude Opus 5.5 (anthropic/claude-opus-5-5). No refusals, no fallback turns.
