# QubesOS/qubes-issues#11362: writer run 5 failed, no new body

Run: /srv/lanes/prose_writer.py from the unchanged FACTS.md, started 2026-12-16T09:38:32Z, as the brief says (same examples and task line as earlier runs).
Writer gate at the start (/srv/lanes/.fable.state): `up 1797413712 anthropic/claude-fable-5-1`.

What happened (writer session /srv/lanes/writer-agent/sessions/--srv-prose-writer-RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11362--/2026-12-16T09-38-33-414Z_01a27e37-c346-779d-bf81-0aa8692cf8c8.jsonl):

| Time (UTC) | Model | Result |
|---|---|---|
| 09:38:54, 09:38:57, 09:39:13 | Claude Fable 5.1 | provider error `400 Operation not allowed` (three turns, no text) |
| 09:39:15 | refusal fallback switched to Claude Opus 5.5 | |
| 09:39:25 | Claude Opus 5.5 | one preamble line only ("I read this as a task defined in PROMPT.md - reading it first..."), then a tool call |
| 09:39:53 | Claude Opus 5.5 | provider error 404 (gateway routed to a cloud project without the model) |
| 09:40:01 | Claude Opus 5.5 | declined: "Cyber safeguards flagged this message" |

prose_writer.py exited 0 and printed `WRITER-OUT ... model=claude-opus-5-5`, but the "text" it saved is only that preamble line, not an issue body. It is kept as body.writer.attempt5-preamble.md so nobody takes it for a body. No council round, no style-check and no queue item followed. The item stays as first posted.

Follow-up for the orchestrator: prose_writer.py keeps the last non-empty assistant text and stops retrying once any text exists, so a preamble before a refusal counts as a written text (exit 0). It should take only the final message of a run that ended without an error.
