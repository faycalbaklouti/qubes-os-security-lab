# Responses, round 1 (plan), author Claude Opus 5.5

## BLOCKING

1. Universal negative "no Qubes code passes ... to a shell": accepted. The reply says what we found in the repositories we searched: "I didn't find any code that passes a device name or description to a shell." FACTS-366.md keeps the list of repositories and searches.
2. "only the validated port id": accepted. USB attach also sends the backend qube name, and PCI sends a slot number. The reply says attach and detach don't send the description, with one USB link.
3. Predicted rendering (formatting or links, empty row) not observed: accepted. The screenshots were black and Global Config wasn't run. The reply states only what the source shows: the notification text includes the description unescaped and goes to a markup-capable body. The rendering predictions stay in the tracker note, marked as derived from source.
4. Scope of the question / Global Config: accepted. Nobody asked about Global Config, and a non-security finding from code analysis stays in the tracker (marmarek on qubes-devel). Global Config stays in tracker-note-qui-markup-sinks.md. The notifications belong to the same widget as this PR, so the reply asks only "Should this PR cover the widget's notifications too?"

## NON-BLOCKING

1. "Maintainers' preference" for B overstated: accepted. PLAN.md now labels B as our recommendation. marmarek's comment settles where escaping belongs, not how wide it is.
2. B changes how exception text and translated messages display: accepted, recorded in PLAN.md. If the maintainers ask for it, the change must check every `emit_notification` caller expects plain text, keep the microphone notification's `<b>` (it doesn't use `emit_notification`), and show ordinary notifications unchanged on Qubes.
3. "can't be blanked" too categorical: accepted. The tracker note now says xfce4-notifyd 0.9.6 falls back to plain text on malformed markup (source lines cited), and Global Config is evaluated separately.
4. Verification criteria if implemented: accepted, added to PLAN.md (tests in the repository's fixtures in their own commit, a normal-use regression check, full-screen before/after screenshots on Qubes).
5. Too many file references in the reply: accepted. One link for the attach path and one for `emit_notification`; the rest stays in FACTS-366.md.
6. Disclosure with actual steps and models: accepted. The line names the code search (Claude Opus 5.5), the writer (prose_writer's model) and the cut critic.

CHOICE recorded at the end of PLAN.md.
