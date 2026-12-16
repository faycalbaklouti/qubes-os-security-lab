# PLAN: reply to ben-grande on QubesOS/qubes-desktop-linux-manager#366 (issue comment 7778275094, 16 Dec 16:39 UTC)

His question: should core-admin sanitize device names (replace characters outside a safe set with `_`) before passing them to clients, instead of qui-devices escaping markup?

Options
1. Agree and drop #366: sanitize only in core-admin or the USB proxy.
2. Do both: tighten the USB proxy's safe set (drop `<` and `>`) as a separate change, and keep the escaping in #366.
3. Keep #366 and reject sanitizing upstream altogether.

Choice: option 2. It answers his question with "both", keeps the change he asked about out of this PR, and keeps the sink-side escaping GTK expects.

Evidence (FACTS-366-ben.md, "Answer and recommendation", with file and line citations):
- `qubes/ext/block.py` already replaces characters outside a safe set. The USB proxy's `safe_chars` allows all printable ASCII.
- `&` appears on 175 lines of usb.ids ("AT&T Paradyne"), and those names come from dom0's hwdata, not from the qube. A strict safe set would either keep `&` or turn "AT&T" into "AT_T" for every user.
- `Pango.parse_markup()` rejects a bare `&`, and `set_markup()` leaves the label empty when parsing fails (checked on our build host, Pango 1.52.1).
- `GLib.markup_escape_text()` just before `set_markup()` is the usual GTK rule. The PR applies it at the three places that build markup.

Form: one top-level comment of 3 to 6 sentences that answers in sentence 1. Written by prose_writer.py (Claude Fable 5.1), then one cut-only `council.py --kind reply` round (openai/gpt-6.3-astra). The closing disclosure names every model that worked on the text, including the critic whose cuts reworded it.
