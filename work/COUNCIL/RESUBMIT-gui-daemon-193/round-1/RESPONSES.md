# Responses, council RESUBMIT-gui-daemon-193 round 1 (plan)

Written by anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2, which wrote the plan). Outcomes: accepted (with the change), rejected (with the reason and its evidence), out of scope (own tracker item).

## openai/gpt-6.3-astra

- B1 "B corrects the cached state, it does not prevent the unsafe operation": wording accepted, prevention rejected. PLAN.md now says B clears `override_redirect` when qubes-guid processes the `ReparentNotify`, and names the remaining window. Preventing it would need the decision to be made against the X server's state after the attribute lands: the serial tracking of A, a server grab, or a synchronous `XQueryTree()` after every override-redirect `MSG_MAP`. Each adds a second source of truth for "framed" next to `local_frame_winid`, which Marek added in c004e73 exactly to avoid querying the server ("For performance reasons, do it only when we know that the window is reparented by window manager"). The window is bounded and cannot be held: the main loop takes at most one qube message per X event it takes (xside.c:5397-5406), and the `ReparentNotify` that triggers B.2 was queued before the X server applied the flag, so only the few X events ahead of it pass before the window is unmapped and framed again. Each further try needs a new race with the window manager's `MapRequest`. The live run reports how often B.2 fired and that no try ends with a framed override-redirect window.
- B2 "`moveresize_vm_window()` is the wrong helper": accepted. Its `XMoveResizeWindow()` would apply root coordinates relative to the frame while the window is still override-redirect, and the resulting `ConfigureNotify` would send the qube a wrong position. B.2 now changes only the attribute, with the unmap before and the map after when the window is mapped (the transition of 678d5bd, without the move).
- B3 "C as the fallback": accepted. C is gone; the revision is B in every case. A build with B.1 only stays in the run as evidence of why B.2 exists, never as a decision.
- B4 "tests the eventual state": accepted for the method, rejected for "visible throughout". The run uses N tries per build with counts, detects the bad state from the X server (override-redirect set and a parent that is not the root window), counts B.2 from its log line, takes a full-screen dom0 screenshot pair, and runs the must-keep list on `main` and on B. B cannot claim the title bar stays visible during the bounded window above, so the claim is the final state plus the B.2 count.
- N1 B.1 next to `is_docked`: accepted, that is where it goes.
- N2 A mischaracterized: accepted, PLAN.md now says A tracks outstanding map requests, observed frames and the server's current state.
- N3 keep both exclusions and the frame-extents note separate: accepted.
- N4 documented build: accepted, `make all BACKEND_VMM=xen` in a Fedora 41 container with CI's flags and `black -l80 --check --diff qubesguidaemon` on `main` and on the branch, then the RPMs as shipped.
- N5 cause overstated: accepted, rewritten.
- N6 maintainer attribution: accepted, the section is now "Why reuse the existing validator", with links to fd57b24, 678d5bd and c004e73.

## anthropic/claude-opus-5-5

- B1 no C fallback: accepted (as GPT B3).
- B2 the race test cannot prove B.2: accepted. Fixed N per build, the bad state read from the X server, qubes-guid with `-v -v`, B.2 counted from its log line, results as k/N on `main`, 0/N with m firings on B, k/N on `main` again.
- B3 screenshot pair: accepted.
- N1 B.2 as a re-check through `validate_override_redirect()`: accepted for the condition, so the rule stays in its owner; not with `moveresize_vm_window()` (GPT B2).
- N2 one comment line per hunk: accepted.
- N3 one `xside:` commit replacing 63761e0 by force-push, `Fixes QubesOS/qubes-issues#11351` last, no co-author trailer: accepted.
- N4 the qube can minimize the window itself: accepted, checked in `handle_wmflags()` (xside.c:3719-3721); the harness minimizes through `MSG_WINDOW_FLAGS`, and the wording says so.
- N5 must-keep list on `main` too, `xfwm4 --replace`, and the window unmapped and mapped again with the flag before xfwm4 releases it: accepted; the last one is the one behaviour change and is named once.
- N6 KSM-free bare-metal host, KSM state and package repository recorded: accepted.
- N7 citations: accepted. fd57b24 names `set_override_redirect()`, which 678d5bd renamed to `validate_override_redirect()`; quoted that way. gui-daemon#155 dropped.
- N8 PR text: out of scope for this lane; the title and body are written by the prose step from FACTS.md, which carries the security grounds; the tag goes to the priority judge (maintainers labelled the issue `security`, `P: major`).
- N9-N12 wording: accepted as proposed.

## ai-gateway/gemini/gemini-4-neon

- B1 `moveresize_vm_window()` in B.2: accepted (as GPT B2).
- B2 C fallback: accepted (as GPT B3).
- B3 overclaims and missing tests: accepted. The claim is now that no framed window keeps `override_redirect` once qubes-guid sees the frame, for any reparenting window manager; that the window is framed again afterwards depends on the window manager handling the new `MapRequest`, shown for xfwm4 only. `ReparentNotify` may trail several loop iterations; PLAN.md says so. Added: the `MSG_CONFIGURE` cover reproduction on `main` and B, map state, parent, flag and position after B.2, the screenshot pair, must-keep before and after, trial counts, package repository.
- N1 revert `xside.h` and `x11_error_handler()` to `main`, one replacing commit: accepted; only `gui-daemon/xside.c` changes.
- N2 non-reparenting window managers and the quick reuse case: accepted, one sentence each in PLAN.md.
- N3 log line for B.2: accepted, one line at `log_level > 0`, like the size protection's message in the same validator.
- N4 build command, client inside the qube for the special cases, `rpm -V` after the package swap: accepted.
- N5 links on cited commits: accepted.
- N6 D0 prose in PLAN.md: accepted, American spelling, named referents, split sentences.
