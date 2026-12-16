# REV-999-PROOF round 8: answers (author Claude Opus 5.5)

## anthropic/claude-fable-5-2 slot (actual model: Claude Opus 5.5)
This critique ran on Claude Opus 5.5, the same family as the author of the edits. It is not counted as an
other-family review; GPT 6.3 Astra and Gemini 4 Neon are the other-family critics of this round.

Blocking
1. Title FAIL when the H1 is passed as `--title`. The brief's command (no `--title`) gives 0 FAIL, and none of the
   315 proof READMEs in the tracker carries a tag in its H1. The page still belongs to PR #999, whose title ends
   `[sec:mid]` (snapshot), and an issue and its fix PRs share one tag. Fixed: the H1 now ends `[sec:mid]`.
   style-check with `--title` gives 0 FAIL. Its WARN "issue titles carry no component prefix" is the
   qubes-issues rule (maintainers set the `C:` label there); this is a tracker page about a qubes-core-admin PR, so
   the prefix stays.

Non-blocking
- Title parallelism. Fixed: "outlasts its expiry when qubesd restarts or a disposable inherits it [sec:mid]".
- Reason for loading every firewall at start. Not added: "so the timer runs even for qubes whose rules nothing
  queries" is a code inference the live runs didn't show, and the limit is already stated under "Not covered"
  (case A queries the rules right after the restart; check 5 and the unit tests show start-up loading).
- Comma after "On the stock package". Fixed.
- "So a later change to the same qube's rules clears the stale entry." Not added: the runs show only that QubesDB had
  the drop rule after the new rule expired, which the paragraph says. What removed the stale entry is the open
  question that paragraph states.
- "## Result" heading. Kept: the anchor `#result` may be linked from the PR body; the section's first sentence says it
  describes the test bed, and the table follows within a screen.
- Check 4 scope. Fixed: "The journal excerpts of both stock runs ([first](...), [second](...)) each have all three."
  Checked: `grep -c` gives 3 in each stock excerpt and 0 in the patched one.
- W12 possessive on asyncio. Fixed: "the monotonic clock of the asyncio event loop".
- "A timer probe exercised". Kept: `probe-semantics.txt` is linked in the same sentence and shows what ran.
- Round 7 record. Fixed: the round 7 answers now quote the shipped wording.
- Council independence. Accepted, see above; the SUMMARY counts it the same way.

## openai/gpt-6.3-astra
- Line 3 actor and "it". Fixed: "The net qube then keeps enforcing the rule if qubesd restarts before the rule
  expires, or if a disposable inherits the rule from its disposable template."
- Line 37. Fixed: "Both stock runs gave the same results in the first three rows, in A and B. One ran before the
  patched package, the other after."
- The "keep" points: nothing to change.

## ai-gateway/gemini/gemini-4-neon
- W12 on asyncio. Fixed, as above.
- W7 "both". Fixed: "the unchanged code of both tags".
