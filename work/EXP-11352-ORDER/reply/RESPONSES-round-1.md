# Round 1 (plan) responses, EXP-11352-ORDER-reply

Author of the plan: anthropic/claude-opus-5-5 (this lane). Every point answered below; PLAN.md was revised accordingly
(diffstat is not meaningful for a plan; the revised PLAN.md replaces the round-1 one).

## openai/gpt-6.3-astra

Blocking
1. "The order inside sys-firewall is what keeps it leak-free" overstates. ACCEPTED: the plan now scopes it: "On a
   successful start, sys-firewall installs its default-drop tables before forwarding comes on; at shutdown it turns
   forwarding off before it removes them", with the failure cases named next to it.
2. "A one-off failure leaves a ~5 s gap" is a configured delay, not a measurement. ACCEPTED: added two live runs with
   an early-attached client (start failure once, and on every start) so the reply can state what was observed; the
   reply will not state a duration that the runs don't show. A crash after start (tables kept) is listed separately on
   the proof page (FACTS 14, runs C2/C3).
3. Packet counts alone don't show that client start/stop overlapped the transitions. ACCEPTED: the matrix now includes
   runs where the firewall qube's own log records the client's interface receiving packets while `ip_forward` is 0
   (stretched start, A2), dom0 event timelines per run, and the proof page separates observed order, observed traffic
   and conclusions from source; untested cases are named.
4. Disclosure must name steps and models. REJECTED for the model and step list: the user's standing rules require
   `Written with AI assistance.` as the last line on QubesOS/* (AGENTS.md rule 7) and forbid naming AI models or
   narrating internal review loops in public posts (AGENTS.md rule 4). Marek's wish for "info what was done with AI
   and what manually" (desktop-linux-manager#338) is a policy question for the user, recorded in SUMMARY.md as a
   follow-up; this reply keeps the required line.

Non-blocking
5. Lead with the two answers separately; keep the ordinary refusal distinct; command variants and `qvm-kill` in the
   proof. ACCEPTED (PLAN "Facts", first two bullets; the draft will put the variants on the proof page).
6. Separate failed start from a manual stop/restart, which is not a shutdown race; brief #2248; drop the unsupported
   client claim, the policy debate and any PR offer. ACCEPTED.
7. No word target; one sentence with result and scope; fold the decisive trace; link the table. ACCEPTED in part: word
   target dropped, one sentence on what was run, one link. REJECTED folding a trace into the reply: a reply on
   qubes-issues is a few sentences with one reference (D5.1); the traces live on the linked proof page, which is where
   D6 9a asks the numbers to be.
8. "Two notifications" wording; re-check the thread before editing; address only ryrona2; no editing history.
   ACCEPTED (trade-off reworded; pre-edit gate added for the judge; no "EDIT:" note in the text).

## ai-gateway/gemini/gemini-4-neon

Blocking
1. Per-step AI disclosure with models. REJECTED, same reason as GPT 4 (AGENTS.md rules 4 and 7).
2. Conclusion committed before the runs; no matrix, IPv4/IPv6 scope or contingency. ACCEPTED: PLAN now has the live
   matrix, the observable, IPv4 tested live and IPv6 from code only, and the contingency (a leak found is reported as
   found and changes the reply).
3. Three scope errors: persistent vs one-off failure; "only a plain qvm-shutdown is refused" too narrow and start
   ordering too broad; leak-free not scoped (crash, netvm change). ACCEPTED: PLAN facts now say a non-forced shutdown
   is refused (also `--all --exclude`), a start from halted waits, the bypass is a client started while sys-firewall
   already boots, the two failure modes are separate, and crash and netvm-change cases go to the proof page.
4. Pre-edit freshness and quote gate. ACCEPTED (PLAN, last bullet of the evidence list; it will be in the queue item's
   notes with the snapshot sha256 and time).
5. Drop the word target and any table in the reply. ACCEPTED.

Non-blocking
6. Wrong citations (#11331 is about separate issues; #1006 is core-admin), unlinked shorthand, pronoun for the
   reporter. ACCEPTED: replaced with core-admin#905, desktop-linux-manager#340 and core-vchan-xen#48; MM14 removed;
   the reporter is referred to neutrally.
7. Silent-edit trade-off. ACCEPTED: added to Trade-offs; the brief asks for an in-place edit, and the queue item tells
   the judge to re-check the thread first.
8. Remove the unproven client-causation claim; scope FACTS 17 strictly. ACCEPTED: PLAN says the reply won't claim it;
   the proof page states only the inputs `firewall.py` reads and what the stress run showed, and names indirect
   pressure (memory exhaustion) as not tested.
9. No "bare-metal" in the reply; proof page written by Claude Opus 5.5, scrubbed; drop unused SHAs. ACCEPTED for the
   reply and the authorship and scrubbing; the qrexec pin stays because the proof page cites its unit line
   (qubes-qrexec-agent.service#L3) for the reattach order.
10. D0 issues in the plan's own phrasing must not carry into the draft. ACCEPTED as a writing instruction for the draft
    (active voice with dom0, qubesd or the units as subjects; one proposition per sentence; one term per referent).

## anthropic/claude-fable-5-2

Blocking
1. The plan fixes the answer before the counts and doesn't bind each visible claim to a run or a code line.
   ACCEPTED: PLAN.md now has a claim table (one row per reply sentence: claim, then the run case with its number of
   runs and forbidden packets, or the code permalink), one counts file (ANSWER.md, built from tools/count.py output)
   from which the proof page is built, the first sentence scoped to a qubes-firewall that started, and a stop rule:
   any forbidden packet in a start-up or shutdown run reverses the answer and sends the plan back here first. At the
   time of this response the start-up runs are complete (A1 10, A2 5, A3 5, A4 2+3, A5 2) and B2 has 6 of 8 forced
   shutdowns, all without a forbidden packet except the two injected start failures (A5), which are the exception the
   reply names.
2. Three facts go past what ran. (1) `qvm-shutdown --all` was never run. ACCEPTED: the shared bare-metal host can't
   run `--all` (it would stop other lanes' qubes), so the reply and the proof say in one clause that `--all` and a
   system shutdown were not run and use the same forced path (qvm_shutdown.py#L77), which B5 ran on the qube and its
   firewall qube together. (2) "~5 s" is RestartSec. ACCEPTED: the reply won't state a duration; the proof page gives
   the measured A5-fail-once run (133/133/27 forbidden packets with a qube sending from early boot) next to the earlier
   f2-stock-once run (4/4/1, qube attached after the start), with RestartSec as the code fact. (3) IPv4 only. ACCEPTED:
   the proof page says IPv4 was tested and IPv6 rests on network-proxy-setup.sh#L21-L24 and network-proxy-stop.sh#L5-L7.

Non-blocking
3. Preloaded disposables don't count as connected qubes (net.py#L420-L424). ACCEPTED: FACTS 9 and the proof table say
   "while a connected qube other than a preloaded disposable runs"; "only" stays out of the reply.
4. Link the two QubesOS unit lines in the mechanism sentence, keep the proof link for the runs. ACCEPTED as a draft
   option for round 2: the draft puts permalinks on `qubes-firewall.service` (#L5) and `qubes-network.service`
   (#L10-L11) and keeps one proof link; round 2 judges the three-link trade-off against D5.1.
5. Replace the word target with a content list; sentence over table; at most two counts, each labelled as on the page.
   ACCEPTED.
6. Manual stop/restart is the issue's own topic: at most a clause; say what becomes of the old sentence. ACCEPTED: one
   exception sentence (failed start, #2248) and a clause for the manual stop/restart; "no connected qube can cause
   that failure" is left out because ryrona2 didn't ask it and it wasn't shown; FACTS 17 and the stress runs go to the
   proof page.
7. Disclosure with steps and models. REJECTED, same reason as GPT 4 (AGENTS.md rules 4 and 7).
8. Re-read the thread and edit history right before the PATCH; if quoted or answered, post a new comment instead;
   name the trade-off; fix the first line of startup-shutdown-counts.md. ACCEPTED: all go into the queue item's notes;
   the trade-off is in PLAN.md; a corrected copy of startup-shutdown-counts.md (first paragraph says it backs an
   earlier version of the reply and points to the new page) goes into proof-for-publish for the judge.
9. Terms: "a qube connected to sys-firewall" (net.py#L428), "no packet that the qube's rules block gets out" instead
   of "leak-free". ACCEPTED.
10. Constructions (a)-(e) with suggested rewrites. ACCEPTED as writing instructions; the suggested forms are used where
    they fit the facts.
11. Evidence of maintainers' preference: linkable statements, not our own rules; don't presume the kind of #2248.
    ACCEPTED: PLAN cites core-vchan-xen#48, core-admin#905, qubes-manager#470 and the reply sizes; the "no PR offer"
    rests on D5.1 alone; nothing in the reply or the plan says what kind a #2248 fix is.

## Result of round 1
RESULT: blocking (3 valid critiques, 11 blocking points); every point answered above. Option A is chosen by all three
critics. Next round: the reply text itself (--kind reply).
