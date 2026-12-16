# How the PR #102 body was written

Writer: `/srv/lanes/prose_writer.py --item RESUBMIT-V3-qvm-create-windows-qube-PR-102 --kind pr-body --repo
QubesOS/qvm-create-windows-qube --facts FACTS.md --diff 0001-...patch --example ex1.md --example ex2.md --example ex3.md`
(examples: the bodies of the merged maintainer PRs #86 and #58 by marmarek and #87 by fepitre, `EXAMPLES-SOURCES.md`).
Model of both runs: `claude-opus-5-5` (writer gate state `up ... anthropic/claude-opus-5-5`; every assistant message
in both session files is `claude-opus-5-5`).

## Run 1 (02:14:57 UTC): text not used

The writer session ended its reply at 02:15:46 (stopReason `stop`), but the `omo` process did not exit, and
prose_writer.py raised `TimeoutExpired` after 1800 s (`prose-writer.log`), so it never saved the text. Reading that text
(`body-writer.md`, recovered from the session file) against the logs showed three errors that came from this lane's
FACTS.md: "once with a Fedora 44 and once with a Debian 13 default template" (there were six runs), test-script lines
in the folds that were reworded instead of copied, and "Debian 13 gives the same lines" (Debian prints dates in another
format). FACTS.md was corrected and the writer run again; run 1's text is kept only as a record.

## Run 2 (02:49:50 UTC): the text used

Same command with the corrected FACTS.md (byte-identical to the copy in the writer's folder). The session ended its
reply at 02:50:37 (stopReason `stop`). Again `omo` did not exit: after the reply it started a child
`memory-run-supervisor.mjs` (its memory run, in its own session) and waits for it. On aws2 dozens of these supervisors
from many lanes were running at 02:58 UTC, some for 40 minutes, and the one from run 1 was still alive as an orphan. So
the text was taken from the session file with the same rule prose_writer.py applies (the last assistant message that
has text and no error stop):

- session `/srv/lanes/writer-agent/sessions/--srv-prose-writer-RESUBMIT-V3-qvm-create-windows-qube-PR-102--/2026-12-16T02-49-50-206Z_01a27cc1-917e-759a-a5b8-b63f49221857.jsonl`
- text saved as `body-writer-2.md`, sha256 `a6394baf1713e3c369f9c4b6168af32cf86b4469725fa020cb624277a92196c6`
- extraction script: `scratch/extract.py` on aws2 (lane scratch)

## Changes after the writer, before the prose round

1. The disclosure sentence after `Fixes QubesOS/qubes-issues#11392`, written by this lane from its records (the writer
   is told not to write it).
2. Two one-word replacements in the first paragraph, so that the security grounds are in the project's form (D4.1, and
   the `security-grounds` FAIL of `style-check --sec`): "Someone who controls" -> "An attacker who controls", and
   "I saw" -> "I observed". Nothing else was changed.

The prose rounds work on that `body.md`; their records are in `COUNCIL/RESUBMIT-V3-qvm-create-windows-qube-PR-102-body/`.

Follow-up for the orchestrator (tooling, not this PR): prose_writer.py waits for `omo` to exit, and `omo` waits for its
memory-run supervisor after the reply, so a finished text can be lost to the 1800 s timeout.
