# REV-193-MARMAREK-A2: summary

Status: blocked, held for the orchestrator (STATUS starts with `blocked:`, the form the lane runner reads). The revision of QubesOS/qubes-gui-daemon#193 (marmarek's rule, tested live) and the inline reply to his comment 4928925920 are ready, but the council for the PR text ended blocking at round 3. That is the last round `council.py` allows without a grant, so nothing was queued. Both queue items are written as drafts in `queue-drafts/`.

## What is ready

| Part | State | Where (lane dir on aws: /srv/qubes-lab/runs/completion-20261212/REV-193-MARMAREK-A2/) |
|---|---|---|
| Patch | marmarek's condition `map_request_pending \|\| local_frame_winid` in `validate_override_redirect()`, with the request serial; +27/-5 in 2 files; one commit 73b5b928 on main 4d8c2519, tree 1310f3d9, unsigned, noreply author and committer, no trailers | qubes-gui-daemon-193-rev.bundle, 0001-xside-do-not-change-override-redirect-of-a-managed-window.patch |
| Patch council | plan round 1, patch rounds 2-3, shape round 4 clean: `ship` from GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon on tree 1310f3d9 | COUNCIL/REV-193-MARMAREK |
| Live test | bare-metal Qubes OS 4.3.2 (run 1) and a Qubes OS 4.3.2 dom0 in a KVM virtual machine (runs 3-5), RPMs built as shipped. Overridden frames: stock 5/5 and 87/105, main 5/5 and 88/105, this tree 0/5 and 0/105 (xfwm4); i3 main 101/105, this tree 0/105; main again 5/5 and 30/30. Must-keep list passes on this tree (runs 4 and 5), main baseline 13/13 on bare metal. Stock restored with rpm -V clean after every run | proof-for-publish/QubesOS__qubes-gui-daemon__193/ (README 0 FAIL) |
| PR text | body-assembled.md and title.txt, revised after round 3 | body-assembled.md, title.txt, commit-msg.txt |
| Prose council | REV-193-MARMAREK-A2 round 1 (plan), rounds 2 and 3 (prose): round 3 blocking, every point answered | COUNCIL/REV-193-MARMAREK-A2/round-3/RESPONSES.md |
| Reply | reply.md, council clean at round 4, byte-identical to that round's artifact | reply.md, COUNCIL/REV-193-MARMAREK-A2-reply |
| Queue items | drafts only, not in JUDGE-QUEUE | queue-drafts/REV-193-MARMAREK-A2-revision.json, queue-drafts/REV-193-MARMAREK-A2-reply.json |

## Open points of round 3 (the reason for the hold), with their answers

1. The opening overstated the effect ("the decoration no longer shows which qube"). Fixed: "the qube name in the title bar ... and most of the colored frame", which is what run 3 measured (70.8% of the title band covered, its upper 7 rows uncovered) and what the screenshot shows. The same fix is in the commit message, the screenshot caption and the proof README.
2. Proof and screenshot links were placeholders. Fixed in part: full permalinks with one `TRACKER_SHA` token, which post_apply.py refuses to post unreplaced. The rest is a judge step, because the tracker commit exists only after publishing: publish the proof, fill the token, check that both images render.
3. The trace folds omitted evidence. Fixed in part: exact build commands for both refs (re-run on 16 Dec), no duplicate RPM list, and decisive trial lines for each claim. Rejected: complete output in the body, because the user's 15 Dec rule is "Decisive lines only"; the full logs are on the proof page. Body 52,697 -> 28,959 characters.
4. The proof README contradicted the compatibility table. Fixed.

The 9 non-blocking points are answered in the same file. One of them corrects an earlier rejection: the Qubes glossary calls "GUI domain" an outdated term, so the text now says "an interface qube other than dom0".

## To unblock

1. The orchestrator writes `GRANT-ROUND-4` in /srv/lanes/council/REV-193-MARMAREK-A2/ on aws2.
2. Run `python3 /srv/lanes/council.py --item REV-193-MARMAREK-A2 --round 4 --kind prose --repo QubesOS/qubes-gui-daemon --author anthropic/claude-opus-5-5 --context FACTS.md --context council-a2-round-3-RESPONSES.md --context proof-for-publish/QubesOS__qubes-gui-daemon__193/README.md --context 0001-xside-do-not-change-override-redirect-of-a-managed-window.patch body-assembled.md title.txt commit-msg.txt` from /srv/lanes/REV-193-MARMAREK-A2 on aws2.
3. If it is clean, refresh `planned_sha256` in both drafts (and the bundle, if the commit message changes again) and move them to JUDGE-QUEUE/items/. The revision goes first; the reply follows in marmarek's thread (`in_reply_to` 4928925920) after the push.

## Rewritten after the fallback span (resume note of the orchestrator)

The off-Claude span ran from 2026-12-15T23:58:55Z to 23:59:38Z on openai/gpt-6.3-astra (attempt-1/out.jsonl lines 108417-110159). Its 7 tool calls read files, listed folders on aws and updated the session's task list; they wrote no file. `find -newermt '2026-12-15 23:58:55'` lists only runner files on aws2 (attempt-1/, prompt.md, family.note, started.at, err.log, out.jsonl) and nothing on aws. So there was nothing to rewrite. The last Claude-written state was NOTES.md at 23:24:30Z, right after council round 3; that turn then died on a gateway ECONNRESET.

Everything below was written in this session by Claude Opus 5.5 (anthropic/claude-opus-5-5, from 2026-12-15T23:59:58Z): commit-msg.txt and the amended commit 73b5b928 (message only), the bundle and both patch copies, body.md, body-assembled.md, assemble_body.py, the proof README, the proof's build/check-rerun.sh and build/check-rerun.log, FACTS.md, NOTES.md (16 Dec section and updated rows), COUNCIL/REV-193-MARMAREK-A2/round-3/RESPONSES.md and its lane copy, queue-drafts/*.json, this SUMMARY.md and STATUS. reply.md, title.txt and the screenshots are unchanged.

## Models

- This lane: Claude Opus 5.5 wrote the commit message, the texts, the proof README and the notes (Fable 5.2 was unavailable at start: family.note). The patch code is the old lane's Claude Opus 5.5 revision of a first version by Gemini 4 Carbon (attribution.json).
- Critics: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (councils REV-193-MARMAREK, REV-193-MARMAREK-A2, REV-193-MARMAREK-A2-reply).
- Not kept: the GPT 6.3 Astra fallback turns of 23:58:55-23:59:38Z wrote nothing.

## Follow-ups for the orchestrator (not part of this item)

- OPS-POST-APPLY/post_apply.py: the placeholder check `\b(?:TRACKER_SHA|TRACKER_PROOF_URL|PROOF_URL)\b` doesn't match tokens such as `<PROOF_URL_RAW>`, because `PROOF_URL` is followed by `_`, a word character. A body with such a token left in it would pass. This item no longer uses one; other lanes may.
- perf2bm: on 15 Dec about 21:40Z its /root/e2e/LOCK and LOCK.display were held by RESUBMIT-CODE-core-admin-client-w2a's leftover `qvm-start-daemon --all --watch`. Not re-checked since.
