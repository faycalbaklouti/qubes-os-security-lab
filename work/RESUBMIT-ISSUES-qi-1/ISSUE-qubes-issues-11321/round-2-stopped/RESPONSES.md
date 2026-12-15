# RESPONSES: RESUBMIT-ISSUES-qi-1-11321, round 2 (first run, stopped)

Author of this revision: anthropic/claude-opus-5-5 (15 Dec; the writer the 15 Dec rule allows while Fable 5.2 access is constrained). The first run of round 2 was stopped before its third critic started (a slot problem on the council host, not a refusal). Its two critiques are answered here, and round 2 runs again on the revised text.

New evidence for this revision: the steps were rewritten to use three throwaway qubes and run as written on stock `qubes-core-agent` 4.3.48 in the firewall qube (dom0 `qubes-core-dom0` 4.3.53, default template fedora-44-xfce, KSM off in dom0 and on in the host below it; run by Claude Fable 5.2 on 14 Dec 22:16 UTC; every qube was removed afterwards). That run (proof folder QubesOS__qubes-issues__11321__stock-4.3.48, run.txt) replaces trace 12 in the fold and in Actual. An earlier run of the same commands that read the old logs before trying the new connection gives the same result (run-first-order.txt). Also checked in the code at e1cf5585: `is_blocked()` compares `rule_port_range[0] <= con_dport <= rule_port_range[1]` on strings (lines 251-252), `conntrack_get_connections()` skips entries without `dport=` (line 230), and the forward chain has `ct state established,related accept` (line 661).

## openai/gpt-6.3-astra

B1. Steps reset `personal`, leave a single `drop` and a running ping, no cleanup. Fixed: the steps create `fw-up`, `fw-test` and `fw-client` and remove them in step 7. They ran as written (run.txt).

B2. "a TCP or UDP connection" and "I tested both". Fixed: the summary names TCP connections and ICMP, the two shown. Additional information says that UDP goes through the same port check and that I didn't test it.

B3. The fold's note "a new connection to 18080 is blocked by nftables" rests on HTTP=000 before and after. Fixed with new evidence: in the new run the TCP stream works before the change (echo lines in step 3), a new connection after it gets "No route to host" (step 5), and the old stream keeps echoing (12 to 17 lines in 5 seconds, step 6). The fold is that run with no notes.

N1. Summary order and history. Fixed: the second sentence says the net qube enforces the rules and cuts blocked connections. The two kinds follow directly, and #4141 moved to Expected, where it sources the design rule (D3.6).

N2. Short release line. Kept.

N3. "once the rules are a single drop", "Only the new ping of step 10 is filtered". Gone with the new steps. Expected: "In step 6, neither log grows." Actual: "Step 5 is blocked, but both logs keep growing in step 6."

N4. Show the new-ping control in Actual. Fixed: Actual shows the refused connection and the filtered pings of step 5, then the growing logs of step 6.

N5. Split the cause sentence. Fixed: string comparison and the skipped ICMP entries are two sentences.

N6. Use the measured number from PR #704. Fixed: "In its bare-metal before and after run, the server got 3300 bytes on the old TCP connection after the rules were tightened on stock 4.3.48, and none with the fix." The number is in the PR body.

N7. "The trace below is the run of the steps above". Fixed: the fold's summary names the run, and the raw-log link follows the fold, as in the bodies of #11331 and #11348.

N8. Headings and scope. Agreed.

N9. Title prefix. Out of scope: the brief allows a title change only on a kind change. Listed in SUMMARY.md as a follow-up.

## ai-gateway/gemini/gemini-4-neon

B1. Steps 1-5 can't produce the excerpt, and trace 12's TCP part is not a valid test. Fixed: see GPT B3. The new steps keep a TCP stream open across the rule change, and Actual and the fold come from that run.

N1. Past-tense narration, "both" and incomplete TCP proof in the summary. Fixed: one sentence says what was tested, one what the TCP stream and the ping did, one that new ones were blocked. "both" now follows "two kinds" directly.

N2. ICMP called a connection. Fixed: "TCP connections to a port inside a blocked range ... and ICMP, such as a running ping."

N3. Destructive target qube, missing cleanup, placeholders in single quotes, non-parallel steps. Fixed: throwaway qubes, a cleanup step, `SERVER` set in step 1 and used only inside double quotes, and one action per step.

N4. Split the cause sentence and start the permalink at line 200. Fixed: `#L200-L253` covers `conntrack_drop()` too.

N5. Self-reference and undisclosed edits to the fold. Fixed: the fold is the complete run.txt, unchanged, so nothing is edited.
