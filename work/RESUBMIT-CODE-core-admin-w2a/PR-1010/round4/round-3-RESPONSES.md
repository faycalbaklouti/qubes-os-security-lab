# Responses, round 3 (plan), QubesOS/qubes-core-admin#1010

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (3 blocking), ai-gateway/gemini/gemini-4-neon
(3 blocking), anthropic/claude-opus-5-5 (1 blocking). All three chose C (withdraw); Opus made it depend on the
restore-path check. I did that check at the upstream sources on 14 Dec and rewrote PR-1010/PLAN.md. No code is
written, so there is no diff and no shortstat for this round.

## Blocking points

| Critic | Point | Answer |
|---|---|---|
| Opus B1, Neon B1 (second part) | The plan never checks the paranoid-restore path, where the writer is not the creator | Accepted, and the composition holds. Read at qubes-core-admin-client main 1fa992e: `restore.py` 2179-2200 sets every feature from the backup and every tag outside the four protected prefixes; `dispvm.py` 251-267 removes only `backup-restore-in-progress` afterwards (`clear_old_tags()`, 163-168, runs at the next restore). `85-admin-backup-restore.policy` is installed by default (`Makefile` 166, spec line 573) and lets `@tag:backup-restore-mgmt` create qubes. So a crafted backup can leave a restored qube with that tag and with a feature value of its choice. This is already our QubesOS/qubes-issues#11358 (open), with qubes-core-admin-client#543 and qubes-core-admin#1032 (both open), so no new item is opened and nothing about it goes into the #1010 comment. The plan now lists it as setup 1. Re-judged under the security exemption: the restored qube already controls what it creates through the unprotected tag `backup-restore-in-progress`, and I found no protected tag that adds access for it. D would stop the protected tags only; the fixes for #11358 close the setup. So the exemption does not apply to #1010 and C stands. |
| Neon B1 (first part) | "Only dom0 writes features" on a default install contradicts the restore bullet | Accepted. The section is now an inventory of writers and creators; the restore disposable is the first writer, and its policy file is named as installed by default. |
| Neon B1 (third part) | The formula's `<gui> @tag:guivm-<gui>` line in `include/admin-local-rwx` is missing; check a shipped creator displayed by a limited interface qube | Accepted. The writer table now says "itself and the qubes it displays". Checked: `qvm/default-guivm.sls` sets `default_guivm`, the `guivm` property defaults to it, and `qubes/ext/gui.py` 170-176 tags a new qube with `guivm-<name>`; so with that opt-in state the restore disposable is displayed by the interface qube. The plan lists this as setup 2 and says what I found there: the interface qube already has local `rwx` over every qube it displays. The audio formula grants read calls only (`qvm/sys-audio.sls` 44-59, 75-80). |
| GPT B2, Neon B2 | The claim that `set-created-guivm` gives the same result for `guivm-` contradicts the plan | Accepted, deleted. The plan keeps one description: `set-created-guivm` changes the GUI assignment, `tag-created-vm-with` adds tags without changing it. |
| GPT B1 | "The run showed tags copied and no access gained" overclaims: the traces contain no access test | Accepted. The comment fact is now, as proposed: "The test showed that qubesd copied the tags. I didn't demonstrate any additional access." The plan's own section uses the same two sentences. |
| GPT B3, Neon B3 | The body edit bypasses the writer lane, the council, style-check and the model line, and the live body has a factual error | Accepted. The corrected body is now a deliverable of the prose step beside the comment: the wrong sentence about the creator is replaced, lab names become role names with committed proof URLs kept, the `Models used:` line comes from the records of the lanes that made the PR, the trailer lines go last, and the body gets its own council round and `style-check --kind pr-body`. The judge checks the body's edit history before applying it. Opus's non-blocking proposal to limit the edit to renames is rejected for this reason: the body states something the plan shows to be wrong, and a judge does not write. |

## openai/gpt-6.3-astra, non-blocking

| Point | Answer |
|---|---|
| "Only dom0 writes features", "can set every feature on itself" exceed the evidence | Accepted. The plan speaks of this feature only and separates the policy grant from the handler, which refuses four other feature names (`PROHIBITED_FEATURES`). |
| "A protected tag gives the qube it names rights" treats authorization as inherent in a tag | Accepted: "a protected tag has an effect only through the policies that use it", followed by what the sources read show for each prefix. |
| "Harmless there only because that qube has full control", "prevents nothing" | Accepted, both removed. The plan says what I found and did not find. marmarek's comment on #11323 is quoted once, for what the pillar default grants; "stuff works as intended" is dropped. |
| "GUI domain", "formula-made GUI qube" | Accepted: "interface qube" and "an interface qube made by the Salt formula" throughout, the glossary's term. |
| "We closed", "The PR has a cost that its own run showed" | Accepted: "I closed that issue", "The filter also dropped protected tags that dom0 had configured." |
| A and B: reject both, on the writer and the duplication | Accepted, in "Options" and "Trade-offs". |
| D leaves the shared condition undecided | Accepted: one rule shared by the two permission handlers, existing name restrictions and Remove unchanged, tests in the API fixtures, stored values untouched, and the sentence that an objection to closing does not ask for D. |
| Keep the withdrawal distinct from a new submission | Accepted, in "What C needs": one decision-first comment, no inventory or council record in it, nothing posted on #11317, a re-read before acting. |

## ai-gateway/gemini/gemini-4-neon, non-blocking

| Point | Answer |
|---|---|
| The stop rule when a person commented in the meantime | Accepted, with the time of my last read (14 Dec 16:38 UTC) and the two waits. |
| `--repo` missing from the style-check command | Accepted. |
| D: one shared helper; name the fixture | Accepted, see above. I name `call_mgmt_func`; whether a unit test in `qubes/tests/ext_admin.py` is also needed is for the lane that writes D. |
| A `created-by-` tag also runs two handlers on the new qube | Accepted, in the "Boundary" line (`qubes/ext/admin.py` 227-234 and `qubes/ext/gui.py` 210-218). |
| W11, S2, S6, T6, W10 in the plan's sentences | Accepted. The plan is rewritten: the prefixes and the policy lines are described in words or split over sentences, the repository list moved into a list, semicolons replaced by full stops, "the code on the PR head" or the behaviour as subject, and "I" for my own actions. |

## anthropic/claude-opus-5-5, non-blocking

| Point | Answer |
|---|---|
| "Only dom0 writes features" is wrong as worded | Accepted, see Neon B1. |
| "No access gained" overclaims | Accepted, see GPT B1. |
| Comment order: lead with the decision and the code-analysis reason | Accepted. The order is now: decision, code analysis and no report, the creator-not-writer cost, the test's limit. |
| Limit the body edit to renames; record the co-author trailer | Partly accepted. The trailer is recorded in TRACKER-NOTES.md, and nothing is pushed. The edit is not limited to renames, for the reason given under GPT B3. The body's sentence "(I closed #11317 as not planned)" is a fact and stays. |
| D refuses the restore disposable's write; test that case | Accepted, in option D. |
| "Prevents nothing in the one shipped setup" depends on the blocking point | Accepted, rewritten after the check: in setup 1 D would stop the protected tags only. |
