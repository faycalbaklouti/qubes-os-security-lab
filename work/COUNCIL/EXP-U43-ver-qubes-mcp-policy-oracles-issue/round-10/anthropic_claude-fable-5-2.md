BLOCKING: none

NON-BLOCKING:
- Round-9 corrections hold against the code at `9bf3b7d` | No change. The hub's date rules are `policy/30-mcp-control.policy` lines 621 and 623 and nothing else. `tests/test_policy.py` line 343 pins the hub's clock sync to the rulebook, and line 538 leaves AI space's to Qubes. I also checked every other permalink, quote, table cell and the 4-of-13 test count against the pinned files and traces; all match.
- "a managed qube tagged `anon-vm`, as Whonix qubes are" is too broad | Replace with "as Whonix workstation qubes are". `qubes-core-admin-addon-whonix` gives `anon-vm` only to qubes on a `whonix-ws` template; gateways get `anon-gateway`. The proof page already says "Whonix workstation qube".
- W9, two terms for one referent in one paragraph: "its clock-sync request to `@default`" and then "the date request of AI space" | Replace the second with "one of them also expects the rulebook to leave the clock-sync request of AI space to Qubes."
- W9 and T7, "a miss … a hit" appear only in paragraph 2, and "a hit" overstates: a lead's date call to `personal` is an existing name that returns 0 | Replace with: "Going by the rules, a call for a missing name should raise neither a dialog nor a notice, and a refused call should raise the Qubes "Denied" notice."
- W7, "For the date service, the prototype refuses it to callers tagged `anon-vm`" has a pronoun pointing back into its own fronted phrase | Replace with: "The prototype refuses the date service to callers tagged `anon-vm`, with a rule whose source is `@tag:anon-vm`."
- Second fold: "The proof page has that run." The page links the trace file and doesn't show it | Replace with "The proof page links that run."
- Posting step, not a text error: the proof link still carries `TRACKER_SHA` | The judge fills it as POSTING.md item 1 says. I could not re-check that `main` is still `9bf3b7d` or search the issue list for a duplicate, because the GitHub API rate-limited me, so the judge's re-check in POSTING.md item 7 still has to run.

CHOICE: Keep both options and the per-service question as written, with no recommendation. The project's own text supports each side:
- For answering alike: README lines 97-98, the 0.9.9 changelog entry "This is a security boundary, not tidiness" (CHANGELOG lines 3190 and 3209-3213), and the `qubes.Filecopy` rule built so "the ask reveals no qube names" (policy lines 610-612).
- Against it: the maintainer's own 1.1.0 rule that an addressed notification is refused (CHANGELOG lines 96-98, tests lines 471-475), and the A0 ordering comment (policy lines 51-53).

The evidence leans towards answering alike at least where a silent call reveals a qube outside AI space, but the costs are the maintainer's own rules, so asking is right.

VERDICT: ready after the non-blocking changes
