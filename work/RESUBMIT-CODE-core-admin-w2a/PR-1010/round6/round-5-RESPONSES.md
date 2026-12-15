# Responses, round 5 (plan), QubesOS/qubes-core-admin#1010

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (3 blocking), ai-gateway/gemini/gemini-4-neon
(5 blocking), anthropic/claude-opus-5-5 (1 blocking). All three chose C (withdraw), as in rounds 2, 3 and 4.
The blocking points are corrections to the plan's supporting facts and to what it says about the texts that
follow the withdrawal. I accept all nine. No code is written, so there is no diff and no shortstat.

This was the fourth valid round on the plan (round 4 was incomplete). The process allows one more round, an
arbiter round with a question. It is round 6, on the plan as corrected below.

## Blocking points

| Critic | Point | Answer |
|---|---|---|
| GPT B1, Opus B1, Neon B2 | The release4.3 sentence planned for the body has no source | Accepted, and the check shows the old sentence is wrong today. release4.3 (d092db8b) has the same four protected prefixes, and the PR commit cherry-picks onto it without conflict (sources file, section added for round 6). The clause is gone from the planned body, and the old paragraph is on the list of dropped statements with that reason. |
| GPT B2 | "The test of 12 Dec" and "dom0 had put four protected tags into a management qube's feature" go beyond the traces | Accepted. The plan now says: "a management qube had four protected tags in its feature, and qubesd copied them to the qube it created", and for the filter: "The filter skips protected tags whoever wrote them, so it also skips the ones dom0 configures." The date is on the proof page ("Tested 2026-12-12 09:27 UTC"), quoted in the sources file. |
| GPT B3 | "It would stop the protected tags only" is wrong: option D refuses the whole value | Accepted, in the critic's words: "D rejects the whole value, including any ordinary tags in it, and leaves other features and separately restored tags alone." |
| Neon B1 | The lab test tags (`e2e-l1-normal`, `guivm-e2e-l1-fake` and the like) are not renamed | Accepted. Every lab name becomes a role name: the qube names, the policy file name and the test tags that carry the lab prefix. Package versions, hashes and proof URLs stay. |
| Neon B3 | Configuration 1: the restored qube cannot list `backup-restore-in-progress` in its own feature; only the backup can, during the restore | Accepted. The paragraph now says that the crafted backup can put that tag into the feature, that the qubes the restored qube creates then carry it, and that the restore policy lets the restored qube configure them for as long as it keeps the management tag. |
| Neon B4 | The `Models used:` line of the rewritten body must also name the writer and the council models of the rewrite | Accepted, in the plan's trailer item. |
| Neon B5 | The PR's title, its comments, the cutoff time, the merge check and the qrexec claim are not in the sources file | Accepted. The sources file has a new last section: the PR from the GitHub API at 19:46 UTC (title, state, head, the one comment by the coverage bot, no review), the merge check on main a9419362, release4.3's tag handler and the cherry-pick result, and the test date from the proof page. The cutoff is now that read (19:46 UTC). The sentence about the qrexec daemon is dropped; the plan says "I found no matching grant" for the thirteen other repositories. |

## openai/gpt-6.3-astra, non-blocking

| Point | Answer |
|---|---|
| "It still merges", "nobody but the coverage bot", "tagged `bug`" need a source | Accepted, see Neon B5. The plan says "the PR title carries `bug`". |
| "None of them grants", "as dom0", "grants read calls only" | Accepted: "I found no matching grant in them"; the qrexec sentence is dropped; "On main, the audio qube formula's Admin API lines grant read calls only." |
| `default_guivm`, "they set the GUI assignment", "without changing that assignment" | Accepted: `default_guivm` is "one way to get there"; "The other sets the GUI assignment if the named qube has the `set-created-guivm` feature"; "Adding a `guivm-` tag alone doesn't change the assignment." |
| "It ends when #11358 is fixed", "already controls the qubes it creates" | Accepted: "It depends on the restored qube keeping the management tag", and the rewritten paragraph under Neon B3. Both configurations stay marked as untested. |
| "A qube that did not write the value", "costs dom0 nothing", "no user reported", the 2017 detail | Accepted: "the creator needn't have written the value", "preserves direct writes by dom0", "I know of no user report"; the 2017 sentence is dropped. |
| Reject A and B; keep D in the tracker with its tests | Kept. |
| The comment's third fact | Accepted: "The filter checks who creates the new qube, not who set the feature." |
| The regenerated body resolves round 4's objections | Kept as planned, without the release4.3 clause. |
| The folds hold no unit or CI transcript | Accepted for FACTS.md: the body's verification paragraph says that the new unit test fails before and passes after, with the proof link; the folds stay the two run traces, and the prose step adds a unit fold only if the proof page has the transcript. |
| The timing objection is resolved | Kept: a fresh read, no timer, stop on new feedback or a changed head, state or body. |

## anthropic/claude-opus-5-5, non-blocking

| Point | Answer |
|---|---|
| Plan facts without a line in the sources file | Accepted, see Neon B5 and GPT B2. Each is now sourced, reworded or dropped. The qubes-devel quote has its link; the text is on that page. |
| Two client commit ids in the sources file | Accepted: the plan names 1fa992e and says that an earlier read of one file was at 38dc70d. |
| Comment fact 4: "the test" has no antecedent, "additional access" is vague | Accepted, in the critic's words: "My end-to-end test only showed the new qube getting the protected tags. I didn't show any qube gaining access it didn't already have." |
| Comment fact 2: "independent" raises a question | Accepted: "I know of no user report." GPT asked for "independent" in round 4; the two differ, and the shorter form is the one both the comment and the plan now use. |
| Comment fact 1 has no wording | Accepted: "I'm closing this." |
| The body's scope line is an agentless passive | Accepted, in the critic's words, in the first person. |
| The verification paragraph should keep the dom0 result and the unit test | Accepted, one clause each. |
| The order of the judge's actions | Accepted: re-read, edit the body, post the comment, close. |
| Interaction with qubes-core-admin#1032 | Accepted, and checked. #1032 adds `backup-restore-` to the protected prefixes (its diff, read on 14 Dec). The restore wrapper in dom0 sets the disposable's feature to `backup-restore-in-progress` (qubesadmin/backup/dispvm.py line 175). With both PRs merged, the filter of A or B would skip that tag for the qubes the disposable creates, and the restore policy would no longer let the disposable configure them. I didn't run it. It is in the plan under "Should the change exist" and goes into DECISION.md and TRACKER-NOTES.md. |
| The package release strings carry a lab prefix | Kept as captured, as round 4 agreed; the queue item tells the judge to write that sentence if `style-check` flags them. |

## ai-gateway/gemini/gemini-4-neon, non-blocking

| Point | Answer |
|---|---|
| The restore client and dom0's wrapper are two actors | Accepted: "The restore client runs in the disposable ... Afterwards the restore wrapper in dom0 removes only `backup-restore-in-progress`." |
| Configuration 2's precondition omits the GUI assignment | Accepted, in the precondition line. |
| "Two handlers", the test date, the 2017 detail | The two handlers are confirmed by a search of main for the event name (`qubes/ext/admin.py` 227 and `qubes/ext/gui.py` 210, no third). The date is sourced. The 2017 detail is dropped. |
| `Related to` or the bare issue form | Kept `Related to QubesOS/qubes-issues#11317`: D2.1 gives that form for a PR text, and the bare form is the commit-message convention. |
| Stop conditions and order | Accepted: a changed head, state or body stops the judge too, and the order is written down. |
| Fragment, tense and passive in the plan | Accepted: the fragment is now a full sentence above the table, the filter's behaviour is in the present tense, and the scope note is active. |
