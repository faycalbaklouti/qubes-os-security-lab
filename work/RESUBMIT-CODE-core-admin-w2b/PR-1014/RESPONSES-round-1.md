# Responses, council RCW2B-1014 round 1 (shape on head 2e89e6fd, tree 770bc471)

Result: blocking (1 point). The code no longer stays as it is: a revision with smaller tests and a shorter commit
message follows. The two extension files are unchanged.

## openai/gpt-6.3-astra

- BLOCKING, both tests create another AppVM although the fixture has `self.appvm_alt`: **accepted, fixed by
  removing.** The tests now set `self.appvm_alt.guivm = "dom0"` (or `audiovm`) and use it as the system
  default. 12 setup lines are gone; both tests and all four subtests stay.
- NON-BLOCKING notes on smallest fix, ownership, helpers, tests, scope: nothing to change. The note that the audio
  handler removes and re-adds an unchanged tag is right; it happens while the qube is constructed and not yet in
  `app.domains`, so no listener sees it. The note on `dispvm.py:421` copying template tags for explicit
  overrides is the separate finding recorded in the tracker note (TRACKER-NOTES.md).

## anthropic/claude-opus-5-5

- NON-BLOCKING, the two `assertEqual(dispvm.guivm, self.appvm.guivm)` lines pass on main and test the clone:
  **accepted**, both lines removed.
- NON-BLOCKING, commit body of 14 lines: **accepted.** New body has 9 lines: cause and effect in one paragraph,
  one line naming the event. The "e.g." clause and the repeated closing paragraph are gone.

## ai-gateway/gemini/gemini-4-neon

- NON-BLOCKING, commit body length: **accepted**, see above.
- NON-BLOCKING, the per-subtest `del self.app.domains[dispvm]` lines are optional: **accepted**, both removed.
  `cleanup_qubes` closes the app and every disposable gets its own dispid.

## Outcome

`git diff --shortstat` against the base: before +63 -1 (base d6f47cb4), after +47 -1 (base main 54618967).
Tests 46 lines before, 30 after. Next: patch round on the new commit, then a shape round on its tree.
