# REV-193-MARMAREK round 1 (plan): responses

Valid critiques: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (0 blocking). Gemini 4 Carbon timed out after 900 s and is not counted. Diff size unchanged by this round: `git diff --shortstat origin/main` = 2 files, 26 insertions, 5 deletions (tree 9255fa52).

## GPT 6.3 Astra

B1. "The serial does not prove that the window manager has finished handling the request." Accepted, and established from the window managers' code instead of assumed:
- i3 4.25.1 asks for the window attributes when it handles a MapRequest (`src/handlers.c:283-290`), skips override-redirect and already managed windows (`src/manage.c:139-150`), reparents (`src/manage.c:554`) and maps the client later, at the next render (`src/x.c:1160`). No server grab.
- xfwm4 4.18.0 treats a MapRequest for a client it already manages as a show (`clientShow()`, `src/events.c:1147-1168`) and frames only unknown windows (`clientFrame()`, `src/events.c:1171`), which grabs the server, reads the attributes again and skips override-redirect (`src/client.c:1641-1667`) before reparenting (`src/client.c:1924`).
- Both handle X events in order. A MapRequest of ours is queued before the UnmapNotify of any later unmap of ours, so every MapRequest older than the unmap that ends in an unframe is handled while the window is still managed (show, or "already managed"). While the window is managed, `local_frame_winid` refuses the flip; the ReparentNotify into the frame reaches qubes-guid before the MapNotify that clears the pending flag (reparent before map in both).
- Residual, recorded in ANALYSIS.md and not claimed: a window manager that starts or restarts frames already mapped windows without a MapRequest; i3 does that without a grab. The qube can't trigger that timing, and `main` has the same window.
The live race runs record the frame and override-redirect state of every try, under xfwm4 and i3 (kit `m193.py`).

B2. Stale pending flag after a redundant map. Accepted: confirmed by reading (a MSG_MAP for a window that the window manager mapped again on its own, for example after a restore from minimized, gives an `XMapWindow()` without effect and so no MapNotify). Added a live check, `m193.py` "reuse" (CREATE, MINIMIZE, UNMAP, dom0 restores the window, then map, unmap, 1.5 s, map with override-redirect), 5 tries per build under xfwm4, `main` against the revision. Not fixed in code: avoiding it needs a query of the current map state before mapping, which is the interaction marmarek asked to drop. The trade-off goes to the maintainer in one sentence in the PR text and in the reply, with the live result.

N1. "also covers `handle_configure_from_vm()`" overstated: fixed in PLAN.md (that handler already passes the current flag; the rule keeps one owner).
N2. Two fields, one helper at both map sites, clear before the early return, XEmbed path unchanged: already so in the prototype.
N3. A vs C wording: fixed ("a plain bool lets an older MapNotify clear the flag of a newer request").
N4. Remove the extra queries, error-handler entry, early return, serial adjustment, reparent-time clearing: done; one clean commit (C5.2).
N5. Exact CI lint command: `check.sh` runs `black -l80 -v --diff --color --check --extend-exclude artifacts/ qubesguidaemon`, as in the guide. Success is judged by the title bar with the qube name in whole-screen screenshots and the title-bar coverage figure, besides the X state. Size-protection remap: new must-keep case `orclient grow` (a small override-redirect window grows to the screen size); the screen-sized window at creation stays (`orclient large`).
N6. Lead the PR with "A malicious qube can cover the title bar that identifies its window": accepted for the PR text.
N7. marmarek asked a question: accepted; the reply answers it first.

## Gemini 4 Neon

N1. `handle_configure_from_vm()` claim: fixed (same as Astra N1).
N2. The two behaviour differences against 63761e0a: recorded in PLAN.md. The stale flag is tested live (Astra B2). Non-reparenting window managers draw no frame title bar to cover; Qubes OS ships reparenting ones.
N3. Owner note: added `process_xevent_xembed()` (docked windows), unchanged because docked windows can't be override-redirect (`validate_override_redirect()` and `handle_map()` both return early for them).
N4. Verification: (1) size-protection remap: added (`orclient grow`); (3) the 1 -> 0 transition: added (`orclient demote`: popup, withdrawn, mapped again as a normal window). (2) A dedicated live test of the stale-MapNotify order that needs the serial: not added. Which notification qubes-guid reads first can't be steered from the qube, and there is no plain-bool build to compare; the race at 7 delays covers that timing range on the shipped tree. Kept by argument (Astra agrees: "keep the serial to reject older notifications").
N5. Commit and text decisions: added to PLAN.md (one squashed commit, force-push once, lowercase `xside:` subject within 60 characters, comment above the validator check updated, PR text written again from the final diff).
N6. Minor: lint command as above. Packages: the run stops unless dom0 starts on the stock set and restores that set (`pkg.sh check` before, `rpm -V` after). Serial comparison: kept as `(long)(ev->serial - serial) >= 0`, the form libX11 itself uses for request serials (`XLIB_SEQUENCE_COMPARE` in `src/xcb_io.c`); the file's unsigned half-range idiom is for 32-bit X11 times and would need `<limits.h>` for `LONG_MAX`, a new include for one line.
