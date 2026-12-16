# Plan: #366 follow-up after ben-grande (18:09 UTC) and marmarek (18:21 UTC)

Author: Claude Opus 5.5. Facts: FACTS-366.md (same folder).

## Problem

ben asked to sanitize device text that might reach a shell (`&` and so on). marmarek, who leads the project, said removing `<` and `>` from descriptions globally goes too far and that escaping where they're displayed is the right approach. Our search found no caller that passes a device name or description to a shell. It did find two markup sinks that #366 doesn't cover, both in qubes-desktop-linux-manager: the qui-devices notification bodies (seven calls through `emit_notification`) and the Global Config device-attachment rows (`device_description()` into `set_markup()`).

## Options for the code (no code until the maintainers agree)

A. Escape at each caller: `GLib.markup_escape_text(self.description)` in the seven notification `format()` calls and on `long_name` in `device_description()`. Small, and it keeps the intended markup in the microphone notification and the `<b>` in `device_description()`. Seven notification calls touched.
B. Escape the whole message once in `emit_notification` (device_widget.py 860-870). One line for all seven notifications, and it also covers exception text (`ex`) and qube names in those bodies. None of the seven messages carries intended markup today; the microphone notification builds its own body and doesn't use this function. Global Config still needs its own escape (A's second half).
C. Do nothing more: notifications can't be blanked (xfce4-notifyd falls back to plain text), and the effect is formatting or a link in a dom0 notification.

Maintainers' preference: marmarek's comment ("Escaping when displaying them is IMO the correct approach") points to escaping at the display sink. B is the smallest change that owns that state (one function builds every widget notification) and matches qubes-code-quality's "one place per idea". Choice: B for notifications plus the one escape in `device_description()`, offered to the maintainers, not written yet. Whether it goes into #366 (title "qui-devices: escape device names before Pango markup") or a separate PR is their call. #366 covers qui-devices, but Global Config is another tool, and "one problem per PR" argues for a separate PR. So we ask.

## Reply on #366: is one owed?

It adds facts the maintainers don't have: (1) no caller passes device text to a shell, so nothing there needs `&` removed; (2) two display places outside #366 still take the description unescaped. And it asks one question (fold into #366 or separate). So write one short reply addressed to both:

- Sentence 1: the direct answer to ben's shell point: no Qubes code passes device names or descriptions to a shell. Attach and detach send only the validated port id.
- Then the two remaining sinks with file and line links (permalinks at main 364dc8a), each in a few words, plus what happens (formatting or links in dom0 notifications; an empty row in Global Config when the name has `&`).
- Then the question: add escaping there to this PR, or send it separately?
- Disclosure: `Written with AI assistance (<steps and models>).`

Left out: the full list of searched repos and grep patterns (stays in FACTS-366.md); the xfce4-notifyd internals beyond one clause; any security framing (#366 is [bug:low], and marmarek said on #363 that our similar finding had no real security impact).

## Decision after council round 1 (GPT 6.3 Astra; RESPONSES.md)

- Reply: answer ben's shell point in what we found ("I didn't find any code that ..."), say attach and detach don't send the description (one USB link), say the widget's notifications include the description unescaped in a markup-capable body (one link, no predicted rendering), and ask only "Should this PR cover the widget's notifications too?". Global Config stays in the tracker.
- Code: B is our recommendation, not a stated maintainer preference. It's written only if the maintainers ask. Before it ships: confirm every `emit_notification` caller expects plain text, keep the microphone notification's own `<b>`, add tests in `qui/tests/` in their own commit, run a normal-use check, and take full-screen before/after screenshots on Qubes.

Tracker note: tracker-note-qui-markup-sinks.md records the two sinks, the planned fix (option B plus the one escape) and the evidence, for the orchestrator to file in the tracker.
