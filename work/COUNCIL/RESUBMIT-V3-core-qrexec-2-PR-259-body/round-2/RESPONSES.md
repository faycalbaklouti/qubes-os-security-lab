# Prose round 2 answers, RESUBMIT-V3-core-qrexec-2-PR-259-body

Critic: GPT 6.3 Astra (cut and reader), on round 1's cut text with the verbatim trace fold. Result: clean.

- Cuts taken, with one fact restored: the cut of "The loop now blocks SIGTERM outside ppoll(), as it already does for SIGCHLD, and exits on a pending SIGTERM." dropped "as it already does for SIGCHLD". That clause is the reason for the design a maintainer would ask about (the loop's existing pattern, FACTS.md "The change"), so it is back; the rest of the cut stays.
- Reader, answer 6: the two skimmed sentences stay; they say why the pending check exists and why services were never affected.
- Reader, answer 7 (how the tests show the idle wakeups and the SIGTERM race): on the proof page, the checks table and its arms (main plus the tests: idle and busy-agent tests fail; without the pending check: only the busy-agent test fails).
- Style-check on the final body: 0 failures, 1 warning (S6 on the one-sentence disclosure).
