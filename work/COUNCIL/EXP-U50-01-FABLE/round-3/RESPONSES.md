# Round 3 responses (plan for option G)

Written by anthropic/claude-opus-5-5 on 15 Dec 2026, lane run 8, after the round-3 author (Claude Fable 5.2) became unavailable. Outcome: the plan changes from G to C (one comment on QubesOS/qubes-issues#6768). The revised plan is round 4.

The critics disagree on the option. claude-opus-5-5 chose C, gemini-4-carbon chose G. The skill says the maintainers' preference decides, not the vote. The evidence: on #881 marmarek moved a protection out of the GUI daemon because "VM could avoid this", and that issue asks contributors to "propose a design before starting serious work". G's before-order limit is that kind of evasion, and Carbon's own CHOICE grants G holds against pre-mapped popups only for processes without root. A compromised qube has root in the Qubes threat model. So the result is C.

## claude-opus-5-5

Blocking:
1. Fact 1 never run; the attacker picks the cheapest path. Accepted. G is not sent as the fix. The stall stays source-read (main loop at xside.c:5403 waits for a full header, `read_data()` polls only the vchan, txrx-vchan.c:99-100, at 4d8c2519). The one paused-daemon trial with the prototype (lab-assisted SIGSTOP) is recorded as a limit, not as a qube-caused stall. No half-message arm will be built: it means replacing the qube's GUI agent with a modified one, which is attack tooling the claim doesn't need, since the comment states the limit as source-read and asks which layer should own the fix.
2. Restack on focus change flips popup order and repeats `XQueryTree`. Out of scope with G dropped. Kept in the G design notes (PLAN-round3.md plus this file) in case marmarek picks G: one `XQueryTree` per active-window change, only this qube's popups above the prompt frame, one `XRestackWindows()`, upward placement only in the map path.

Non-blocking:
3. Commit-then-revert of #201's `current_pos > goal_pos` rule. Out of scope (no commit).
4. Root-event hunk that skips the event buffer. Out of scope (no commit).
5. #7085 quote used for narrowing to the active window. Accepted: the round-4 plan cites #7085 only for "not too complex or too slow".
6. Round-trip count. Out of scope (no commit).
7. Must-keep gaps (Whonix delay, non-dialog keep-above window, non-Xfce WM, managed window after restack). Out of scope for C; recorded in the G design notes.
8. Size above 30 lines. Out of scope (no commit).
9. #201 review state and duplicate search. Accepted: no review on #201 (snapshot 15 Dec 11:00 UTC); duplicate search repeated on 15 Dec (submissions.md at tracker 66aa823, JUDGE-QUEUE, ACTIONS.md, GitHub search: no PR for #6768 in org:QubesOS).
10-14. Prose points ("can't be relied on to react later", "every dom0 window", "in every case", the long `_NET_ACTIVE_WINDOW` sentence, three identifiers). Accepted; the round-4 plan and the comment use the suggested forms or drop the sentences.
15. Unverified facts. Accepted: the round-4 plan names the source line for fact 1, the commit for the sys-usb rule (e0836d5) and who ran each result (finder, verifier, KDE lanes).

## gemini-4-carbon

Blocking:
1. Unconditional upward restack on `_NET_ACTIVE_WINDOW` breaks other qubes' stacking; `wid2windowdata` order is not stacking order. Out of scope with G dropped; recorded in the G design notes with the suggested one-pass, bottom-to-top push-down.
2. Event-buffer bypass versus queue reordering; no `gui-events-max-delay > 0` arm. Out of scope (no commit); recorded in the G design notes: bypass only inside the `ebuf_max_delay > 0` branch, plus test arms at 100 ms and above 1000 ms.
3. Owner note misses `qubes_get_all_atom_properties()` and four X11 guards. Out of scope (no commit); recorded in the G design notes.

Non-blocking:
4. Unverified facts and "every confirmation dialog". Accepted: the round-4 plan names the dialog class (`RPCConfirmationWindow` and `AttachmentConfirmationWindow`, which subclasses it) and the source of each fact.
5. Query order and round trips. Out of scope.
6. Stacking on #201, `Requires:` line. Out of scope (no PR).
7. PR text decisions. Partly accepted for the comment: P is named as an option, because the question to the maintainers is which layer owns the fix; no untested list; grounds first.
8. Cross-qube must-keep and package-swap restore. Out of scope (no package swap in C).
9. Prose constructions (S6, W11, S11, W12, W9). Accepted for the comment: no semicolon chains, at most two identifiers per sentence, no inanimate possessive on identifiers, "GUI domain" kept because it is the term the Qubes docs use for the qube that runs the policy agent's dialog when dom0 doesn't.

## Why not G with its limit stated (Carbon's CHOICE)

Carbon's case: G blocks every popup mapped after the prompt has focus, and pre-mapped popups from processes without root. That is real partial value. But the item's attacker is the qube, which has root by default, and a PR tagged `[sec:mid]` whose main path stays open would claim a fix it doesn't deliver (D4.3). The comment names G as the maintainers' 2021 direction with this limit, so marmarek can still pick it, and the prototype can be written properly then.
