# RESPONSES: RESUBMIT-ISSUES-qi-1-11321, round 1

Author of the revision: anthropic/claude-opus-5-5 (the session runs on Opus 5.5 after a Fable 5.2 provider failure). The revised text is `ISSUE-qubes-issues-11321/body.md`, built from `body.src.md` plus a checked excerpt of trace 12 (`scratch/build_body.py`: every output line in a code block must exist in the trace, lines cut with ` [...]` must start a trace line, and lab vocabulary is refused). style-check `--kind issue`: exit 0; the one WARN is the title prefix (see the last answer).

Choice after this round: option A as PLAN.md describes it, amended as all three critics asked: the decisive verbatim lines in Actual, and one fold with this issue's own stock run (trace 12, the run the steps describe), the raw file linked in addition. Recorded at the end of PLAN.md.

## openai/gpt-6.3-astra

B1. No folded trace. Accepted. One `<details>` with lines 3-89 of trace 12 (package list, both parts, the negative control). The two header lines and the internal test IDs are left out; the post-fix run of an earlier fix version is not included. The full file is linked at the d99ad3f permalink.

B2. Two experiments shown as one sequence. Accepted. Steps 1-10 are now the commands of the recorded run in its order: reset, curl, conntrack, range rule, conntrack again, reset, start the ping, single `drop`, ping log, new ping (the negative control).

B3. Grounds late and the port-range case too wide. Accepted. The summary opens with the attacker as subject ("A compromised qube can keep using some connections it opened before the user tightened its firewall rules") and says "some ports inside a blocked range, such as port 18080 under `2000-20000`". The cause (string comparison) is in Additional information.

N1. Release line. Partly accepted: the package is now `qubes-core-agent` 4.3.48, which owns `qubesagent/firewall.py` (Gemini B6, Fable N3). The release stays `R4.3`, the form 74% of human reports use (issues-qubes.md s.4); the trace's package list shows the exact build.

N2. Summary repeats itself. Accepted. The three sentences on enforcement, "Here ..." and "It happens" are gone; the observation is "I tested both with the default sys-firewall on R4.3" plus the two results.

N3. "some host" and `<fw-cli IP>`. Accepted. `SERVER` and `CLIENT_IP` are defined before step 1; the qube is `personal` in the steps, the output and the trace.

N4. Expected and Actual tied to step numbers. Accepted. Expected states the end state; Actual states it and shows the output of steps 5 and 9 with the values used in the run.

N5. Mechanism without actors. Accepted. "The forward chain in sys-firewall accepts packets of established connections before it checks the qube's rules"; "`qubes-firewall` compares the port with the range bounds as strings".

N6. "Fix: ... also shows the run with the fix". Accepted. "Proposed fix: QubesOS/qubes-core-agent-linux#704. Its bare-metal run shows an old TCP connection still delivering data on stock 4.3.48 after the rules were tightened, and none with the fix." (#704's table: 3300 bytes on stock, 0 with the PR.)

N7. Model line. Checked against work/attr-11321.json: finding Gemini 4 Carbon, verification Kimi K3, no earlier review recorded. The review list names this council's critics that returned a valid critique (round 1: GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2). Text by Claude Opus 5.5: no sentence of the old body is left. No comment on the issue; #704 has only Codecov.

N8. Title warning. Agreed: title unchanged under the brief; recorded in the lane notes and SUMMARY.md.

## ai-gateway/gemini/gemini-4-neon

B1. Opening clause order and default setup. Accepted (see GPT B3); the default setup is stated: "I tested both with the default sys-firewall on R4.3".

B2. Trace 12 doesn't show TCP data; use #704's bare-metal run. Partly accepted. The text no longer implies TCP data from trace 12: it says only that the conntrack entries stayed, and cites #704's bare-metal run for data on the old connection. Rejected: moving the fold and steps to #704's run. That run uses separate tcp and icmp drop rules and a scripted client, so the steps a reader pastes would no longer match the fold; GPT B1 and Fable B1 ask for this issue's own run. The `verification by` entry stays the finding's verifier from the attribution record (Kimi K3); #704's run is the PR's evidence.

B3. No verbatim output, steps and Actual disagree. Accepted (see GPT B2, N4). The new-ping control is step 10.

B4. No fold. Accepted (see GPT B1). The fold carries role names only (`personal`, `sys-firewall`).

B5. Steps not pasteable. Accepted: every step is a command from dom0, starting from the default qube `personal` after `qvm-firewall personal reset`. Rejected: an ICMP drop rule instead of the single `drop`. The recorded run used `add drop` then `del --rule-no 0` after a reset, which leaves the single `drop` the summary names; the trace shows the resulting list.

B6. Wrong package. Accepted: `qubes-core-agent` 4.3.48.

N1. Summary faults (passive, Qubes basics, "Here", "It happens", past narration). Accepted; those sentences are gone.

N2. Mechanism in passive voice, no source pointer. Accepted. Active sentences naming sys-firewall's forward chain and `qubes-firewall`, and a permalink to `firewall.py` at v4.3.48 (commit e1cf558, lines 206-253: `conntrack_get_connections()` and the range check in `is_blocked()`).

N3. Formatting of names and the spaced placeholder. Accepted: `CLIENT_IP` and `SERVER` are single tokens; qube names are plain in prose and inside commands in code.

N4. Title warning. Agreed; recorded.

Linked raw file: it still has its original header lines. Kept as published: the permalink is the raw log the text cites, and rewriting it would break permalinks already used elsewhere; the fold leaves those lines out.

## anthropic/claude-fable-5-2

B1. No output and no fold. Accepted, as suggested: Actual shows the command and the two conntrack lines cut after `dport=18080` with `[...]`, and the ping-log lines; the fold leaves out the two header lines and the test IDs.

B2. "It happens for rules with a port range" is too wide. Accepted: "some ports inside a blocked range, such as port 18080 under `2000-20000`", with the string comparison as the cause. A port such as 8080 under `8000-9000` isn't claimed.

B3. Unsourced design rule. Accepted. The sentence is gone; the summary cites the project's own behaviour instead: "`qubes-firewall` removes newly blocked connections when the rules change (QubesOS/qubes-issues#4141)". Checked: commit 292a8ac ("Add purging of no longer allowed connections from conntrack") names #4141.

N1. Kind re-check against the data-leaks page. Out of scope for this text: the brief allows kind changes only from the kind judges' verdicts, and none exists for #11321. Recorded as an open item for the orchestrator in SUMMARY.md (re-check `[sec:mid]` of #11321 and the other firewall items #11318 and #11319 against "Firewalling in Qubes is not intended to be a leak-prevention mechanism"). The text claims only what #4141 established.

N2. Title. Out of scope for this lane (brief: title changes only where the kind tag changed); recorded in SUMMARY.md as a request to the orchestrator, with your suggested title.

N3. Package. Accepted.

N4. S1, T1, D4.1 opening. Accepted, close to your wording.

N5. "channel", "connection table". Accepted: "connection" throughout, "conntrack entries" for the table rows.

N6. Run narration in the summary. Accepted in part: two short result sentences remain after "I tested both ...", because the style checker and D4.1 need what was shown in the Brief summary.

N7. How common. Accepted: "with the default sys-firewall"; the precondition (rules tightened while the connection is open) is in sentence 1.

N8. TCP data rests on #704. Accepted (see GPT N6).

N9. Steps. Accepted (see GPT B2): one qube name, `personal`; the reset between the parts is step 6.

N10. S3, W2 mechanism. Accepted.

N11. Cause pointer. Accepted: permalink at the v4.3.48 tag commit e1cf558.

N12. Bare "[Full trace]" link. Accepted: "The trace below is the run of the steps above ([full file](...))."

N13. Model line. Accepted (see GPT N7).

N14. Quoted text. Agreed, none.

N15. PLAN cites ben's steer without a link. Accepted: PLAN.md now cites the skill's source key for it (D3.1, [B12]; it was said in the Qubes public chat, which has no archive link).

N16, N17. Trade-offs. Agreed; both resolved as you describe.
