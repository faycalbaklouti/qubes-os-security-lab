# Responses to council round 3, RESUBMIT-ISSUES-qi-2-11362

Result of the round: clean (GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 "ready after the non-blocking changes"; 0 blocking points). The model line already names every model that reviewed this issue in rounds 1-3 (Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). Plan decision 14 changes a text after a clean round only for a factual error or an incomplete model line; none of the points below is either, so the round-3 body is final (sha256 d438c5a7b4d1887f..., identical to the round-3 input).

## GPT 6.3 Astra

- NB1 "It isn't a security issue for Qubes OS, since the command still runs inside the same qube": kept. It is the project's own form for such a note (description-quality D4.2, "It isn't a security issue, since ..."), and the reason is the one SECURITY-WRITING.md gives for in-VM issues.
- NB2 "I didn't test with that service": kept; it refers to the default-policy call named in the same paragraph.
- NB3 "asked for its own account" in the fold note: kept; the fold note describes the request, and the output header names the account.
- NB4-NB7 title, release, evidence, fix references, disclosure: kept.

## Gemini 4 Neon

- NB1 the colon after "(null) is literal and selects SYSTEM": kept; the sentence introduces the code block, and the step stays one action.
- NB2 "one such call" reads as a count: kept. The sentence names one allowed call as the example a reader can use; it doesn't say there are no others.
- NB3 "stock" in the fold summary: kept; it tells the reader which build the run used.

## Claude Opus 5.5

- NB1 the policy line and service of the run: kept. The steps state the precondition (a policy that allows the qube to call a service in another qube), and the proof folder that the fold links has the policy and service of the run.
- NB2 the run used a remote PowerShell session started from dom0: kept. The account and the command are the same as in the run; how the PowerShell session was opened doesn't change what the agent does.
- NB3 step 2 "read `C:\Users\Public\who.txt`": kept; reading a file is a plain instruction for a Windows administrator.
- NB4 "local command" and "local handler": kept. "Command" is what the reader runs; the fold uses the handler term of the test output.
- NB5 "one such call": kept (Neon NB2).
- NB6 the third request in the fold: kept; the output header says "not logged on", and Expected allows a refusal.
- NB7 names in QubesOS/qubes-core-agent-windows#19: out of scope for this issue; the PR body has its own rewrite lane.
- NB8 add the round-3 critics to the review list: all three are already named.
- NB9 the checker ran without its spaCy detectors on the critic's host: the final checker run for the queue item is on the lane host, where the D0 detectors run (style-check.txt).
