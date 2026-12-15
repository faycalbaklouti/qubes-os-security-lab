# Responses to round 2, RESUBMIT-ISSUES-qi-5-11384 (claude-opus-5-5, 15 Dec 2026)

Round 2 was clean (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2). The text changes anyway, because the review list was missing Claude Fable 5.2, so I applied the non-blocking points too and run round 3.

## Gemini 4 Neon
- Test-record link after the fold: fixed, the record link is the first line inside the fold, with the raw log.
- Repeated "the qube": fixed, "so it can change how the name looks in the dom0 menu".
- Opening subject: fixed, "The devices widget renders markup in USB device names instead of showing them as text."
- Step 4: fixed, "Hover over the new USB row to open its submenu."
- "written by hand": fixed, "written with qubesdb-write in the qube". The limitation stays one sentence in the PR paragraph.
- Fold summary: fixed, "commands from the test script, output trimmed to the USB entry".
- Expected and Actual: fixed, "..., and &amp; shows as &:". I looked at the screenshot: the row and the header read 'USB_Storage: FAKE DOM0 & "USB" SER123'.
- Title credit: kept "title wording by Gemini 4 Neon" while the title stays.

## Claude Fable 5.2
- Link text "Pango markup": fixed, "The widget [passes the device name to GTK](...) as Pango markup without escaping it."
- Sentence 2 (W9, T2): fixed with a different wording ("The qube that provides a device sets the device name, so it can change how the name looks in the dom0 menu."). "the dom0 menu" stays: sentence 1 now names only the widget, and "dom0" is the point of the item.
- Standalone record link: fixed (inside the fold).
- Fold summary: fixed, mostly your wording.
- Review list: fixed, Claude Fable 5.2 added.
- "title wording by Gemini 4 Neon": kept. The brief allows a new title only where the kind tag changed, so Gemini's words stay posted and the line discloses them. Not the parenthetical form (S11). The proposed title stays with the orchestrator.
- "finding by unknown": kept, the brief asks for unknown where the record has none.
- Checked facts: no change.

## GPT 6.3 Astra
- "so the qube decides how the row looks": fixed, "so it can change how the name looks".
- Drop the #236 sentence: not done. #236 ("Fix markup injection issues", DemiMarie) is the earlier attempt at the same fix, closed unmerged on 5 Jul 2025 (Fable's check); a maintainer will ask whether this is known (D3.7, related issues).
- The two PR sentences: fixed, "QubesOS/qubes-desktop-linux-manager#366 escapes the names and shows the menu before and after the fix." The PR body has both screenshots.
- Raw log link in the fold: fixed.
- Decisions to keep, warnings, scope: no change; warnings answered in the lane note.

## Choice
B narrowed, as all three critics chose. Known limit: the screenshot shows lab qube names in the menu (it is a capture of the real screen and is already public in the issue and the PR); a new capture with role-named qubes is a follow-up in SUMMARY.md.
