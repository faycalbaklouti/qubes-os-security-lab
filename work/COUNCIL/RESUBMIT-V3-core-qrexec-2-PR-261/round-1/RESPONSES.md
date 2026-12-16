# Round 1 (plan) answers, RESUBMIT-V3-core-qrexec-2-PR-261

Critic: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`); GPT 6.3 Astra failed first (no answer in 27 s, host out of inotify instances, NOTES.md). Author: Claude Opus 5.5.

## Blocking

1. The text plan was incomplete. Accepted. FACTS.md assigns every element its slot (visible what and why with both symptoms, the mixed-version limit and the question; the bold Testing and verification fold; one plain fold with decisive lines; `Fixes QubesOS/qubes-issues#11377`; the disclosure sentence by this lane). Title: the new fix subject plus the tag, `daemon, agent: read and write long requests in parts [bug:low]` (title_file). Both commit messages are written and style-checked; no host, KSM, lock or lab names in the body.
2. Mixed versions in both directions and a must-keep-working list. Accepted. The live matrix has four kinds of qube: stock agent with stock daemon, new agent with new daemon, stock agent with new daemon, and new agent with stock daemon. After a long call to a qube with an old agent, the run records the state of that qube's agent and of its dom0 daemon. Must keep working, before and after: short qube-to-qube calls in every combination, a refused call, dom0-to-qube `qvm-run` (normal and root), a call that the agent runs through its fork server, and `qrexec-client -e` (`MSG_JUST_EXEC`). The body describes the partial-update case from the measured result.
3. CI checks. Accepted. Per commit: `xvfb-run ./run-tests`, black and pylint as the `.lint` job; on the final tree also `USE_ASAN=1 ./run-tests`, `make -C fuzz test` (the daemon fuzzer covers `handle_message_from_agent()`), the vim tests; `main` af105736 as the base, recorded.

## Non-blocking

- Threshold: FACTS.md gives the limit in words ("longer than about 4 KiB"); the exact byte count depends on the message type and isn't something a maintainer needs.
- Symptom scope: both symptoms named (the caller's daemon exits on a long request; a long command line from dom0 fails at the target).
- Release of dbc3ac84: not mentioned in the body; it isn't needed to judge the change.
- Separate v3 and v4 tests: done, one test each with a shared helper; no `set_policy_params()`; the default stub denies at once.
- Agent test placement: `TestAgent`, next to `test_exec_cmdline`, which it mirrors with a 12,000-byte command.
- Payload size: 12,000 bytes, about three times the 4096-byte ring; noted here as asked.
- Sibling inventory and the both-ways blocking write: `libqrexec/remote.c` already uses the helpers for data messages; the fixed-size control messages fit the ring. The both-ways case (each side writing more than 4 KiB to the other at the same moment) is stated as a limit in FACTS.md; avoiding it needs non-blocking queues in both main loops.
- Host and history hygiene: no version or changelog change; the body and commits describe only the branch now.
