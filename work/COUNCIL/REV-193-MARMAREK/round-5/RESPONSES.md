# REV-193-MARMAREK round 5 (reply): responses


Note: the reply wording quoted below was revised again in COUNCIL/REV-193-MARMAREK-A2-reply (round 1 removed the comparison with main and the counts); the text that is posted is the artifact of that item's last round.
Written by lane REV-193-MARMAREK-A2 (Claude Opus 5.5) on 15 Dec after lane REV-193-MARMAREK moved here. The reply was written again from the A2 fact list and the new live runs, and goes through its own council item, REV-193-MARMAREK-A2-reply; the text answered here is not posted. No code changed: tree 1310f3d9, 2 files, 27 insertions, 5 deletions, before and after.

## GPT 6.3 Astra

B1. "comes up once as a normal window" promises a bound the evidence didn't show: accepted. Run A2-1 (bare-metal Qubes OS 4.3.2) now also remaps the window once more after the managed fallback: managed 5 of 5, then a popup 5 of 5. The new reply states that result ("the remap after that was a popup again (5 of 5 tries each)").
N1. Keep "Yes, that's enough." first: kept.
N2. "The commit now only adds..." and "Since main has no map_request_pending yet...": replaced by "I added your condition to `validate_override_redirect()`, next to the `is_mapped` check, so changing override-redirect no longer needs an extra X server query."
N3. "a MapNotify for that request or a later one clears it": replaced by the reason for the serial: "The pending flag keeps the request serial, so a MapNotify generated before the XMapWindow() request can't clear it."
N4. Test scopes per window manager: the counts moved to the PR text, split per window manager; the reply has none.
N5. The side effect: rewritten around the missing event ("the next MSG_MAP maps a window that is already mapped. Such a map gives no MapNotify").
N6. Drop "only", state the trade-off: done; the reply states the two cases and their measured cost and doesn't call them harmless.
N7. Plain paragraphs, one disclosure: kept.

## Gemini 4 Neon

B1. The side effect contradicts itself ("in between"), skips the unmap and unframe step, and conflates MSG_MAP with MapRequest: accepted. The reply now says: "if the qube unmaps a minimized window and the user then restores it from the taskbar, the next MSG_MAP maps a window that is already mapped. Such a map gives no MapNotify, so the window comes up managed the next time the qube maps it with override-redirect." It names MSG_MAP and MapNotify, not MapRequest, and has no "in between". It also names the immediate withdraw-and-remap case as the second, separate cost.
B2. Counts blur xfwm4 and i3 and don't name the build: accepted by moving all counts to the PR text, where they are split per window manager and per build (minimized: xfwm4 only; race: xfwm4 and i3, each 105 tries).
B3. Paragraph 1 contradicts itself and narrates the diff: accepted (see GPT N2 and N3); first person, no diff narration, one sentence for the serial.
N1. Length: the reply is two short paragraphs plus the disclosure. It is longer than the 13-word median because he asked a design question and the two costs are what he has to weigh (A2 PLAN, reply option A).
N2. Prepositional frames, "try" shorthand: the frames are gone with the counts.
N3. Heavy subjects: rewritten ("Such a map gives no MapNotify, so the window comes up managed...").
N4. One term: "managed window" throughout; no possessive on window; consequences in plain present, as observed.
N5. End with a question: rejected. A question would push a decision on him that the evidence already shows is fail-safe (GPT 6.3 Astra in round 5); A2 PLAN, reply option B.

## Gemini 4 Carbon

B1. The precondition is wrong: an ordinary restore from minimized keeps `is_mapped` set, so no redundant map happens unless the qube sent MSG_UNMAP before the window manager mapped the window: accepted, confirmed in `handle_map()` and `process_xevent_mapnotify()` (NOTES.md, maintainer-view re-read). The reply states that precondition ("if the qube unmaps a minimized window and the user then restores it").
B2. False contrast with main, per-window-manager scope: accepted (see Neon B2).
N1. Opening paragraph: rewritten (see GPT N2).
N2. Sentence-level awkwardness, "One side effect:" label, possessive: rewritten.
N3. The disclosure should say the revision keeps the pending-serial tracking of the first version by Gemini 4 Carbon: accepted ("patch revised by Claude Opus 5.5 from a first version by Gemini 4 Carbon").
