# Round 4 responses (plan for option C)

Written by anthropic/claude-opus-5-5 on 15 Dec 2026, lane run 9. It replaces the run-8 draft (kept as RESPONSES.draft-run8.md), which named a repeat run that never ran.

Both valid critics chose C (GPT 6.3 Astra, Gemini 4 Neon). Gemini 4 Carbon timed out after 900 s with no answer. The critics don't disagree with each other, so no point needs an arbiter. Every point is accepted or partly accepted below; the round-5 plan (PLAN.md) and the comment carry the changes, and round 5 judges them.

## openai/gpt-6.3-astra

Blocking
1. P presented as proven. Accepted. P is an untested design with its costs: the agent would restart its one-second wait while a qube window covers the prompt, which needs X11 stacking code in the agent and still leaves the prompt hidden. "It holds whatever the qube's daemon does" is gone from the plan; the comment says only that it doesn't depend on the qube's qubes-guid.
2. Results attributed to the wrong tests. Accepted. The visible result now comes from one fresh run with a real prompt on stock packages (run 2, fixed checker). The finder's 20/20 (Xfce with the shipped Whonix rule 10/10, i3 3/3, AwesomeWM 3/3, a VNC interface qube 4/4), the verifier's stacking arms (a plain dom0 keep-above window) and the KDE focus check stay in the proof under their own setups. The comment names its test rule apart from the shipped rules and doesn't claim mouse control was shown.
3. Workaround claim beyond the evidence. Accepted. Run 2 has a workaround arm with the real prompt and reports coverage, focus and the result of Enter as separate columns. "Cheap for sys-usb" is gone; the comment names the side effect (menus and tooltips of that qube open as normal windows) and the restart.

Non-blocking
4. "A window of one qube decides an answer in dom0". Accepted; removed.
5. "The prompts most users see". Accepted; replaced by a configuration fact: qvm-copy and qvm-open-in-vm ask without a preselected target by default.
6. "DemiMarie's plan on #6768". Accepted. The comment calls G the plan on this issue and the plan says it is the narrower part (keep-above windows only). The prototype, the paused-daemon trial and our PRs are left out.
7. #1166 and qrexec#232 misused. Accepted; both citations are removed. Not removing Enter is my own reason (keyboard use), in the plan only.
8. "GUI domain". Accepted; the comment says nothing about interface qubes, and the proof uses that term for the finder's VNC run.
9. Evidence placement and disclosure. Accepted: grounds, one result with the proof link, the workaround, the two design limits and one question visible; one fold; the KDE clause with its focus condition; no host names or KSM in the comment; KSM state in the proof; the parenthesised disclosure last.
10. Priority. Accepted; `[sec:mid]` stays in the queue item and the comment has no tag.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. P described two ways. Accepted. The plan names the continuous form (the wait restarts while covered) and records the key-press-only check as weaker and not proposed. Both leave the prompt hidden and cover only prompts built on the agent's confirmation window; the plan says so, and the comment says the second part.
2. #1166 quote and #232 citation. Accepted, as Astra 7.
3. KDE tiers and the stall limit. Accepted. The 10/10 approvals cover the first prompt after the agent started and a second prompt right after the user approved the first in view (c01 to c05 approved the first prompt); the denial case comes from the verifier's GTK focus check and appears only in the proof. The comment marks the qubes-guid stall as read from the source and not tested.
4. Attacker definition and limits. Accepted. Attacker: a compromised qube that can show windows, with no window open beforehand. The comment states the limits (Enter at least a second after the prompt took focus, nothing else typed first) and the visible cue (the qube's border colour, unusual from sys-usb). The single-target condition of the device-attach prompt stays in the proof, since it wasn't run.
5. Qube names, restart, boot_id, screen saver. Partly accepted. The qubes are untrusted-test and vault-test, not default qube names; the script stops if either exists, and full-screen captures can't be renamed later, so role names are what make them publishable. The workaround arm shuts the qube down, starts it again and logs the daemon's `override_redirect = "disabled"` line; the comment tells users to restart the qube. Every stage logs boot_id and KSM; the screen saver is recorded, kept off during the run and restored.

Non-blocking
6. Screen-locker analogy. Accepted: the comment says that the screen locker check runs only when a popup is mapped (`restack_windows()`, called from `handle_map()` in qubes-gui-daemon 4d8c2519), and that xfwm4 and KWin both put a newly mapped keep-above window below a popup that is already shown, so qubes-guid would have to restack when the prompt appears. The question also names the window manager as a possible owner.
7. Screenshot placement. Accepted: the full-screen captures go into the proof folder, a before/after pair shown in its README; the comment links it, and the fold sits before the disclosure line.
8. Test rule versus shipped rules; SWAP.log. First part accepted: the comment names the test rule, and run 2 logs the shipped rules read from the test host's policy files. SWAP.log stays: the run creates qubes and a policy file on a shared host, which the workspace rules ask to log.
9. KWin focus stealing prevention High. Accepted; in the proof README as a KDE-only mitigation, tested with plain GTK dialogs.
10. W11. Accepted for the comment: at most two code identifiers per sentence; file and line references go to the proof.
11. W12. Accepted: no possessive on dom0 or on a program name.
12. S6 and S11. Accepted for the comment: no semicolon chains, one parenthetical per sentence.
13. W9. Accepted: "prompt" throughout the comment, "interface qube" where one is meant.
14. W10 and disclosure. Accepted: first person singular, Sentence 1 without code names, and the closing line names every model of each step, refusal fallbacks included.

## Run change after this round

Run 1 (bare metal, 13:02 UTC) found two harness faults. In 2 of 10 stock trials the checker kept the prompt's id from before xfwm4 framed it and crashed after Enter (both copies were approved). In the workaround arm the prompt stayed open after Enter, and the script waited on the qube's copy command for good. Run 2 uses the fixed checker, reads the result before any cleanup, closes a prompt left open with Escape and waits at most 30 s for the qube's command. The comment cites run 2; run 1 stays in the proof with both faults stated.

## Text changes before round 5 (16 Dec, Claude Opus 5.5)

Round 5 judges the comment as it would be posted. Before it ran, five sentences were made more exact, with no new evidence:

- Sentence 1 no longer starts with "use this", so it names the effect without pointing back at the issue.
- The KDE clause names when KWin focused the covered prompt (the first prompt after the policy agent started, or a second prompt right after the user approved the first one in view) and uses the proof's wording for the 0 of 5 case (KWin only marked the prompt as demanding attention).
- The screen-locker sentence now says what the source shows: that check runs only when a popup is mapped (Neon 6 above).
- Option P restarts the wait when a qube window covers any part of the prompt, which answers the partial-cover case in Neon 1.
- "Both work at the X level, so they shouldn't depend" became "Both designs would act at the X level, so they probably wouldn't depend", since neither design was tested (Astra 1).

The disclosure line now names every model of each step from the transcripts: design analysis by Claude Fable 5.2 and Claude Opus 5.5 (attempt 2 read the blocking read path on Fable 5.2 first), tests by Claude Opus 5.5 and GPT 6.3 Astra (Astra stopped the hung run 1, whose captures the proof shows), and review by every critic of rounds 2 to 5. The proof README got the same line and "approved" instead of "answered" for c01 to c05.
