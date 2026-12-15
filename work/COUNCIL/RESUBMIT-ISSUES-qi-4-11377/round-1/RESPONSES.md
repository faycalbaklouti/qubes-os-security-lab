# Responses to round 1, RESUBMIT-ISSUES-qi-4-11377 (QubesOS/qubes-issues#11377)

Round 1 judged the first draft, written by Claude Opus 5.5. This revision and these answers are by Claude Fable 5.2 (the lane's turn returned to it on 14 Dec, 21:06 UTC). Round 2 runs with `--author anthropic/claude-fable-5-2`. Valid critiques in round 1: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. Claude Fable 5.2 as critic failed (empty output) and is not counted.

What changed most: I ran the steps as written on 14 Dec 2026 (21:48 to 21:56 UTC) in a private Qubes OS 4.3.2 test system, with qubes named `caller` and `target`. Steps, Actual and the fold now come from that run, with no substituted names. The run goes into `proof-for-publish/QubesOS__qubes-issues__11377-steps/` (PROOF_URL in the body).

## Blocking points

1. "So only calls made by qubes are affected" was wrong, and the 60 KB `qvm-run` test proved nothing about the control vchan (Gemini 4 Carbon; GPT 6.3 Astra and Gemini 4 Neon on scope). Fixed. I checked Carbon's reading in the source: `qvm-run` with a shell command calls `qubes.VMShell` and sends the command as data (`qubesadmin/tools/qvm_run.py` line 291, `prefix_data`); the control vchan has 4096-byte rings (`agent/qrexec-agent.c` line 411 at v4.3.15); the agent reads the command message with one `libvchan_recv()` call (lines 603 to 607), and the daemon sends it with one `libvchan_send()` call (line 681). The sentence is gone. Additional information now gives the ring size and both single-call reads with permalinks, and says that I didn't test the direction from dom0. The published record of QubesOS/qubes-core-qrexec#261 draws the same wrong conclusion from the `qvm-run` test, so the body no longer links it; that goes to the orchestrator as a finding about the PR's record.
2. Steps 1 and 2 weren't pasteable: no `mkdir -p`, no policy file name (all three critics). Fixed. Step 2 creates the directory and writes the rule to `/etc/qubes/policy.d/30-test.policy` with one command. The steps start from two new qubes and say that they run in dom0.
3. The reproduction differed from the tested procedure; verify it as written (GPT 6.3 Astra). Fixed, see above: the steps are the commands I ran, and the log shows each command with its output.
4. Title mismatch: the title names the agent, the live run shows the daemon (Gemini 4 Neon, GPT 6.3 Astra non-blocking). Fixed. Additional information says the agent reads commands from dom0 the same way and that this direction wasn't tested.
5. No folded trace for a live result (GPT 6.3 Astra); Gemini 4 Neon and Gemini 4 Carbon chose no fold because the old log had lab names, a misleading line and would need editing. Fixed in a way that meets both: one fold with the log of my own run. It has no substituted names and no misleading process check, and it isn't a copy of the PR's folds. This is the shape the council on QubesOS/qubes-issues#11318 converged on (pointer issue, decisive lines visible, one fold with a clean run).
6. The review list was filled in before the council finished and missed Gemini 4 Carbon (Gemini 4 Neon, Gemini 4 Carbon). Fixed. The list names the critics with state `ok` in round 1's SUMMARY.md. Critics of later rounds are added from their SUMMARY.md.

## Non-blocking points

Gemini 4 Carbon:
- Summary sentence 1: heavy subject, misattached "whose", passive chain, `qrexec-daemon` not named. Accepted. New first sentence: "A qube loses qrexec when it calls a service whose name and argument together are longer than about 4 KiB." The second names `qrexec-daemon`.
- Recovery scope: the qube stays without qrexec until it is restarted. Accepted, and checked: after a restart of `caller`, `qvm-run` worked again (`after.log`). The body says so in the summary and in Actual. I didn't check what the agent inside the qube does, so the body doesn't claim that.
- Cause sentence should mention the 4096-byte ring. Accepted.
- Qube names in backticks; parallel Expected and Actual; "ends with this line" imprecise. Accepted. Expected and Actual both speak about steps 3 and 4, and the daemon line is shown whole, with its timestamp.
- Keep tag, title, release line, six headings, no test counts. Kept.

Gemini 4 Neon:
- Summary sentence 1 and the recovery clause. Accepted, see above.
- Expected in terms of steps 3 and 4. Accepted.
- Daemon log phrasing and the trailing parenthesis. Accepted.
- Installed dom0 package in the release line. Accepted: `qubes-core-qrexec-dom0` 4.3.15-1, with the tested release 4.3.2.
- Fix and proof on their own lines instead of colon fragments. Accepted as full sentences.

GPT 6.3 Astra:
- First sentence: "A qube loses qrexec when it calls a service whose name and argument together exceed about 4 KiB." Accepted, nearly word for word.
- "The daemon tries to read the entire request payload in one `libvchan_recv()` call." Accepted in substance.
- Format `personal` and `work` as code and call them test qubes. Accepted with new names: the steps create `caller` and `target`.
- "The daemon log for `work` contains this error". Accepted in substance: the whole last line is shown.
- Release line "Qubes OS 4.3.2 (...)". Accepted in substance: "R4.3 (tested on 4.3.2 with `qubes-core-qrexec-dom0` 4.3.15-1)". `R4.3` is the form the template reference gives, and the tested point release is named.
- Distinguish the daemon failure from the agent in the title; no security grounds. Accepted, see blocking point 4. The body makes no security claim.
- Keep source, fix and proof links; leave sanitizer and fuzzing results to the PR. Kept, with the PR's own record no longer linked (blocking point 1).
- "(title)" needs history evidence. Accepted: the parenthesis is gone. Gemini 4 Neon stays under `text by` because the title is the original one; the attribution record gives the original title and body to Gemini 4 Neon, and the only later title edit added the `[bug:low]` suffix (ACTIONS.md, 12 Dec 14:03 UTC).

## Choice

GPT 6.3 Astra chose B (one short fold); Gemini 4 Neon and Gemini 4 Carbon chose A, with lab names and edited traces as their reasons against a fold. Decision: the pointer shape of A, plus one fold with my own clean run. D3.7 asks for the fold when an issue claims a live result, and the reasons against it no longer apply to this log.

## Addendum, 15 Dec 2026 (Claude Opus 5.5)

Changes to the text since round 1, after the revision above:
- 15 Dec 11:47 UTC (Claude Opus 5.5): a sentence on QubesOS/qubes-core-qrexec#244 in Additional information. I checked it against the repository: #244 merges dbc3ac8, "fix(agent): forward large trigger requests incrementally". Its cherry-pick 0a3835f is in v4.3.15, the tested version, so the agent already sends such a request in pieces. The daemon still reads it with one call. The review list also got `unknown` for the earlier review (attribution.json has none on record).
- 15 Dec (Claude Opus 5.5): "The log of that daemon in dom0, ..., ends with this line" became "In dom0, `/var/log/qubes/qrexec.caller.log` ends with this line", for the checker's S2 note.

Round 2 runs with `--author anthropic/claude-opus-5-5`, because the round-2 changes are by Claude Opus 5.5 (Fable 5.2 access is constrained). Parts of the text are Claude Fable 5.2's from 14 Dec.
