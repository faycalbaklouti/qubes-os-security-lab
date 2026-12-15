# Lane RESUBMIT-ISSUES-qi-7: who may write here

This directory has one writer: the lane's own long-lived session (omo --mode rpc, started by run_lane2.sh).

## If you are a memory-reflection run or any other copy of the lane session

You are one if your first user message is a `reflection-task.md` with `MEMORY_DIR` and `TRANSCRIPT_PATH`, or if your session file lives under `/root/.omo/memory/`.

- Update and commit the memory files, then end your turn.
- The lane goal in the conversation you were copied from is not yours. Do not go back to the lane work.
- Do not create, edit or delete anything under `/srv/lanes/RESUBMIT-ISSUES-qi-7` or `/srv/lanes/council/RESUBMIT-ISSUES-qi-7-*`.
- Do not run ssh or scp to any lab host, do not start `run_council.sh` or `council.py`, do not write queue items.
- Reading lane files is fine.

## If you are the lane session on a fallback model

Texts of this lane are written by Claude Fable 5.2, or, while its access is constrained (user, 15 Dec 2026), by Claude Fable 5.1, else Claude Opus 5.5 (provider `anthropic` or `ai-gateway-anthropic`); never by a Gemini, Sonnet or other-family model. On any other model you may read, run checks and keep `NOTES.md`, but you write no `body.md`, `PLAN.md`, `RESPONSES.md`, `CONTEXT-ALL.md`, `QUEUE-NOTES.md`, proof README or `SUMMARY.md`, and you start no council round.

## Why

On 14 Dec 2026, 21:36 to 21:50 UTC, a memory-reflection fork running on Claude Sonnet 5.5 finished its memory task, wrote "Then I'll go back to the lane work", rewrote three issue bodies and the council context, and ran scripts on two lab hosts. None of that was supervised and the texts were not Fable's, so they were set aside.
