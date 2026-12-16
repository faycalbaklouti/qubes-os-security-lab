# REPLY-11352-RYRONA2-1216: summary

The reply to ryrona2's comment 7762330926 on QubesOS/qubes-issues#11352 is written, has two clean council rounds, and is queued as `JUDGE-QUEUE/items/REPLY-11352-RYRONA2-1216.json` (kind `comment`). Nothing was posted, pushed or published, and no VM was started.

## The reply

File: `/srv/qubes-lab/runs/completion-20261212/REPLY-11352-RYRONA2-1216/reply.md`, sha256 `6cae378c2a62f5b655f7dbbf5346ac448f1b14ad6b234cc02a099dd3f17378ce`. It is byte-identical to the council's round 2 cut text. It answers the three questions in order:

1. The order comes from `Before=qubes-network.service` in `qubes-firewall.service` (permalink to lines 5-8 at qubes-core-agent-linux main `573c5c05`), and systemd reverses it at shutdown. Forwarding stays off until `qubes-network` turns it on, and its stop script turns it off.
2. Neither unit has `Requires=` or `BindsTo=` on the other (link to `qubes-network.service` at main). A failed start still enables forwarding, with a link to our comment 7752658628 instead of repeating it.
3. With nothing failing, the reply says "I think" forwarding is never on while the tables are missing. `qubes-network` waits for the ready signal, which comes after the tables exist (`firewall.py` lines 350-354). A qube whose rules haven't loaded hits the default drop. In the IPv4 tests, a SIGKILL or a crash after startup kept the tables and let nothing through (rows 11 and 12 of the linked test record). A real system shutdown wasn't tested. The one case where blocked packets pass with nothing failing is older rules for a qube's address, which is linked to our open PR QubesOS/qubes-core-admin#1042.

There is no PR promise, no design proposal (nothing about adding `Requires=`), and no security claim. It doesn't answer emanruse or andrewdavidwong.

The facts behind every sentence, each with its source line or run, are in `FACTS.md`. Every cited file is byte-identical between main `573c5c05` and v4.3.48, the version the tests ran (blob hashes compared). Two side paths were checked and don't change the answer. The NAT namespace for `net.fake-ip` keeps the vif name in the qube's own stack. Package upgrades don't restart `qubes-firewall` in the RPM, Debian or Arch packaging.

## Deviations from the brief, with reasons

- No `in_reply_to` in the queue item. `post_apply.py` (lines 127-132) refuses `in_reply_to` unless the item is a `reply` carrying a PR review comment id, and the queue format says the same. 7762330926 is an issue comment, and GitHub has no threads on issues. So the item is a top-level `comment` that opens with @ryrona2, and the answered comment is in `answers_comment_id` and `answers_comment_url`.
- The last line is `Written with AI assistance (code reading and reply by Claude Opus 5.5, tests by Claude Opus 5.5 and Gemini 4 Neon, review by GPT 6.3 Astra).`, not the colon form the brief gave. `style-check --kind reply` FAILs the colon form, and the standing rule for comments asks for the parenthesised steps and models.
- Two council rounds instead of one. Round 1 was clean. After taking its cuts, I made four changes that go beyond restoring a fact: the crash wording, the stale-rules case in its own paragraph, the IPv4 limit moved so it doesn't read as #1042's scope, and the `qubes-network.service` link. So round 2 judged the result, and it was clean with nothing restored. Both rounds used one critic.

## Council

| Round | Kind | Critic (actual model) | Result | Responses |
|---|---|---|---|---|
| 1 | reply | openai/gpt-6.3-astra: cut pass, 8 cuts; reader test | clean, 0 open reader points | `COUNCIL/REPLY-11352-RYRONA2-1216/round-1/RESPONSES.md` |
| 2 | reply | openai/gpt-6.3-astra: cut pass, 8 cuts; reader test | clean, 0 open reader points | `COUNCIL/REPLY-11352-RYRONA2-1216/round-2/RESPONSES.md` |

The plan, with its options and the maintainers' preference, is in `PLAN.md`. The records are on the lab host under `/srv/qubes-lab/runs/completion-20261212/COUNCIL/REPLY-11352-RYRONA2-1216/` and on aws2 under `/srv/lanes/council/REPLY-11352-RYRONA2-1216/`.

## Style check (D6)

`style-check --kind reply --repo QubesOS/qubes-issues reply.md` gives 0 failures and 0 warnings, also with `--all-linguistics`. The output is in `style-check-final.txt`. Earlier drafts had two low INFO items, W7 on "It applies those" and S2 on a 12-word subject. Neither phrase is in the final text. The visible word count is 187, against a median of 13 for replies maintainers approved. That is information only. The reply answers three separate questions, one or two sentences each.

## Models (from this lane's transcripts)

| Step | Model |
|---|---|
| Thread reading, code reading, facts sheet, plan, revision v2, responses, queue item, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; all 69 assistant messages in the session file and all 206 in `out.jsonl`; no refusal fallback) |
| Draft text (`prose_writer.py`, clean context with the writer card, the facts and three qubes-issues replies by marmarek and HW42 as examples) | Claude Opus 5.5 (`MODEL.txt`: claude-opus-5-5; the writer gate's model, because Fable was unavailable at start per `family.note`) |
| Council review, rounds 1 and 2 | GPT 6.3 Astra (`openai/gpt-6.3-astra`, actual model matched) |
| Tests the reply cites (the linked test record) | Claude Opus 5.5 and Gemini 4 Neon, as that page's model line says |
| Verification of those tests | Gemini 4 Neon and Claude Fable 5.2, as that page's model line says |

No Gemini model wrote any part of the text.

## Checks before queueing (16 Dec, about 07:49 UTC)

- Duplicates: no queue item in items, claimed, done or held mentions 7762330926. The other items that mention #11352 were all written before ryrona2's comment, and none of them answers it. They are our earlier comments and comment edits, the #1042 PR and its rework, the #6733 comment, a forwarding PR and an older held item. `docs/submissions.md` lists #1042 as our PR.
- Thread: the issue page shows no comment after 7762330926. The anonymous API quota ran out for the final check, so I read the public issue page instead. #1042 is open.
- The user has no manual post in the thread: every faycalbaklouti comment there carries the AI disclosure. The reply contradicts none of them.
- All five links in the text answer 200.

## Files

- Lab host, `/srv/qubes-lab/runs/completion-20261212/REPLY-11352-RYRONA2-1216/` holds:
  - `reply.md` (final), `reply.round1-input.md`, `reply.round2-input.md`
  - `FACTS.md`, `PLAN.md`, `NOTES.md`, `examples/`, `queue-item.json`
  - `style-check-final.txt`, the writer and council logs, and the small read-only scripts used to read the code
- Queue: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/REPLY-11352-RYRONA2-1216.json`
- aws2, `/srv/lanes/REPLY-11352-RYRONA2-1216/`: the same files and `work/`, which holds the thread JSON and copies of the source pages read.
