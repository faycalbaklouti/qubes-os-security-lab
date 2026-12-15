# Responses, round 6 (plan, arbiter round), QubesOS/qubes-core-admin#1010

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (nothing blocking), anthropic/claude-opus-5-5
(nothing blocking), ai-gateway/gemini/gemini-4-neon (2 points marked blocking). All three chose C, withdraw,
with one short closing comment and the PR body written again.

This was the arbiter round that the process allows once, after four rounds on a plan. Its rule is to follow the
round and record it. I did: both of Neon's points are corrections of statements in the plan, I checked each at
the source, and both are in PR-1010/PLAN.md, DECISION.md and FACTS.md now. No further round is run. No code is
written, so there is no diff and no shortstat.

## The three questions I put to the round

1. One short closing comment and a corrected body is what the maintainers would want (all three). The comment
   alone would leave false statements on a PR that a `security`-labelled issue links. More than that, such as
   offering option D, would be an unasked-for proposal. The close must not wait for the body (Opus).
2. Statements beyond the sources file: listed by Opus and Neon, answered below.
3. Nothing else is needed before the decision is recorded (GPT, Opus). Neon asked for its two corrections first.

## Points marked blocking (Neon)

| Point | Answer |
|---|---|
| Configuration 2: "the interface qube already has local `rwx` over every qube it displays" does not cover the case in which it displays the restore disposable without being the default for new qubes. There a `guivm-<name>` tag in the disposable's feature gives it the formula's grants over qubes it doesn't display. The withdrawal stands, because the same writer can already write `set-created-guivm` on the disposable. | Accepted, and checked at the source on main a9419362: `PROHIBITED_FEATURES` (`qubes/ext/admin.py` 30-35) holds four names and `set-created-guivm` is not one of them; `set_guivm_on_created_by()` (`qubes/ext/gui.py` 210-217) assigns the new qube to the qube that feature names; a new qube's `guivm` defaults to `default_guivm` (`qubes/vm/qubesvm.py` 824-830). The plan now has both cases, says what the tag gives in the second and that the same writer can get there through that feature, and says that I tested none of it. "No additional access was demonstrated or found" became "was demonstrated" in the plan, DECISION.md and FACTS.md. The body's scope sentence is the one GPT proposed: "I kept `bug:low` because I didn't demonstrate any additional access." |
| The planned body repeats a unit-test result that the proof page may not carry | Accepted. I read the proof page (tracker commit d07a6fff, quoted in the sources file): it has the live run and the dom0 check, and no unit-test result. The plan and FACTS.md drop the claim. |

## openai/gpt-6.3-astra, non-blocking

| Point | Answer |
|---|---|
| "It merged on main" reads as merged | Fixed: "a test merge onto main a9419362 had no conflict". |
| "Removes only `backup-restore-in-progress`" | Fixed: "from the restored qubes". |
| "Triggers two handlers", "has the feature" | Fixed: "Two extensions also handle a `created-by-<name>` tag ... The GUI extension sets the GUI assignment when the `set-created-guivm` feature of the named qube names a qube." |
| Keep `bug:low` with its stated reason; keep the inventory and the restore issue in the tracker | Kept. |
| "Skips protected tags whoever wrote them", "the restore wrapper included" | Fixed: "For creators other than dom0, the filter skips protected tags even when dom0 sets them", and the consequence for the restore is conditional on #1032 landing as it is, and untested. |
| "Adding a `guivm-` tag alone doesn't change the assignment" | Replaced by the observed fact: the new qube in the "before" trace carried two `guivm-` tags. |
| Options A, B and D | Kept: A and B rejected, D as a design note with its tests. "The proposed fixes for #11358 address the retained management tag." |
| Closing comment: decision, then the compatibility reason; "I reproduced the tag inheritance but didn't demonstrate any additional access" | Accepted, in that order and with that sentence. |
| Body: behaviour first, cause, compatibility cost, limit; "I kept `bug:low` because ..."; drop the release claim | Accepted. |
| Verification: check the published evidence before repeating the unit result | Done, see above: dropped. |
| Execution: fresh read, one body edit, one comment, closure, no wait | Kept. |

## anthropic/claude-opus-5-5, non-blocking

| Point | Answer |
|---|---|
| Line 6 sounds as if the PR was merged | Fixed, see GPT. |
| The audio formula claim goes beyond the quoted lines | Narrowed: "The lines of the audio qube formula that I quote (main) grant read calls only." |
| The search also lists `qubes/api/internal.py:45` | That line is in `SystemInfoCache.vm_events`, the "list of VM events that may affect the content of system_info": a tag change invalidates that cache. It acts on no tag. The plan says "Two extensions also handle ...". |
| The qubes-devel quote is not in the sources file | Added: the message text, fetched on 14 Dec from the linked page. |
| "A qube created by dom0 still gets the tags" says more than the trace | Fixed in the plan and FACTS.md: "one ordinary and one protected tag from dom0's feature in both runs". |
| The unit-test clause | Dropped, see above. |
| Two notifications | Fixed: one action that posts the comment and closes the PR. |
| The close must not wait on the body | Accepted, in the plan, FACTS.md and the queue item. |
| Comment fact: where dom0 configured the tags | Fixed: "protected tags that dom0 puts into that creator's feature". |

## ai-gateway/gemini/gemini-4-neon, non-blocking

| Point | Answer |
|---|---|
| Statements that go beyond the excerpts (lines 21, 22, 34, 46, 53-54, 62, 67, 131-133) | Narrowed or sourced: the list of what I read names the restore policy file, the two include files and "the Admin API methods named here"; the audio formula is named for main only; the two-handlers sentence is reworded; the qubes-devel text and the proof page are in the sources file. The open state of #11358, #543 and #1032 is from the read of 17:37 UTC, as the sources file says. |
| The restore wrapper's cleanup | Fixed, see GPT. |
| The dom0 check copied one ordinary and one protected tag | Fixed, see Opus. |
| Role names also in the visible text | Fixed: "In the visible text, the excerpt and the folds". |
| Stop conditions: the title, and changes on #11317 | Added, with the snapshot of #11317 in the sources file. |
| Tense and term points on lines 6, 72, 78-79, 118, 152-153, 163-164 | Fixed: the test-merge sentence; "displayed by that interface qube"; the two sentences about the restored qube without a changing referent; "A maintainer who objects to closing has not asked for D by that"; present tense for what dom0 sets; the scope sentence in the first person. |
| Long sentences with several parentheticals in the last sections | The judge's steps are now two short paragraphs. The list of dropped statements and the test list for D stay as lists in the plan; they are not text that is posted. |
| The other decisions are sound | Kept. |
