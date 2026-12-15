# RCODE-dlm-366 round 4 (patch): responses

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra (valid, "ready after the non-blocking changes", no blocking point); Gemini 4 Neon and Gemini 4 Carbon timed out at 900 s. Patch reviewed: 330de294, tree 575b1f52.

## GPT 6.3 Astra

- NB1, `set_text()` for the header: rejected with reason. The critic says the current escape is correct. The production lines are the ones the 12 Dec and 15 Dec live runs show; changing one of them for no visible difference would need a new live proof and goes beyond the revision (C6.3). marmarta accepted escaping plus `set_markup()` in this file on #236.
- NB2, keep the escapes in the widgets, no backend change, no helper: agreed.
- NB3, every example has a bare `&`, so a fix that escapes only names containing `&` would pass: accepted. The companion name is now `<u>cam</u>`, well-formed markup without `&`, so its assertion fails if tags are passed through. Three arms and CI run again on the new tree.
- NB4, the shape check's `old-tests` warning: recorded. The three replaced lines are the module docstring (now also naming device names) and the optional `description` parameter of `make_device()` with its assignment; no assertion is removed.
- NB5, "KSM off" in EVIDENCE.md: accepted; it now says KSM is off in the test system's dom0 and on in the KVM host underneath, as the proof README does.
- NB6-NB8, commit body: accepted in substance. The body now reads "The devices widget interprets device names from a qube as Pango markup. Tags in a name change how the label looks, and a bare "&" leaves the label empty, as in "Wireless Mouse & Keyboard". Escape the text that comes from the device, so the menu keeps its own formatting." ("only the names" would be inaccurate, because the parent line shows a device id.) Message check: 0 failures, 0 warnings.

## Gemini 4 Neon, Gemini 4 Carbon

No critique (timeout). The shape round on the final tree asks again.

## Result

New head 2067215f, tree f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4. `git diff --shortstat` against `main`: `2 files changed, 34 insertions(+), 7 deletions(-)` before and after (one test line edited in place).
