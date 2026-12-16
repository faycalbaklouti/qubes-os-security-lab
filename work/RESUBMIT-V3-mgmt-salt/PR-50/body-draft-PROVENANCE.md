# Provenance of body-draft.md

`prose_writer.py --item RESUBMIT-V3-mgmt-salt-PR-50 --kind pr-body` started at 02:12:29 UTC on 16 Dec 2026 and timed out after 1800 s without writing its output (`subprocess.TimeoutExpired` on the `omo` run).
The writer session itself had finished: its record `/srv/lanes/writer-agent/sessions/--srv-prose-writer-RESUBMIT-V3-mgmt-salt-PR-50--/2026-12-16T02-12-29-969Z_01a27c9f-6290-76a7-83fa-65c3150cb053.jsonl` ends with an assistant message by `claude-opus-5-5` with stop reason `stop` at 02:13:35 UTC and the lifecycle state `done`. The `omo` process then did not exit, so the tool never read its stdout.
body-draft.md is that session's final assistant text, extracted by the rule `prose_writer.py` uses (the last assistant message with text whose stop reason isn't an error; every model in the session is Claude: claude-opus-5-5). Nothing in it was changed.
The writer saw only the writer card, FACTS.md, the final patch and three merged PR bodies by marmarek (#47, #46, #44), as PROMPT.md in `/srv/prose-writer/RESUBMIT-V3-mgmt-salt-PR-50/` lists.
Other writer runs on this host show the same exit delay: 21 of 55 writer folders have no MODEL.txt, and most finished runs took 13 to 29 minutes from prompt to MODEL.txt.
