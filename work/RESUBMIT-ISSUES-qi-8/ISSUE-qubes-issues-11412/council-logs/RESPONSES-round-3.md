# RESUBMIT-ISSUES-qi-8-11412, round 3, prose

Author: GPT 6.3 Astra. The completed run had three valid critiques and four blocking points. The earlier invocation stopped before any critique or verdict. The input to the completed run, SHA-256 dd7738ecfaa4dbeb99e9fb37cb2745d223e313d60740d869fddb8bda455cc60d, is the one answered here. The next round reviews the amended body, including Claude Fable 5.2's first completed critique. No new system test is claimed.

## Gemini 4 Neon

1. B1, conditions and scope: accepted. The first paragraph now names the paranoid restore, control of the name and private volume, name match, separate target and subsequent qubesctl run. The second gives the CLI-only qualification and the observed write. The manual at 9bd168a0:34-39 recommends the mode for backups that might be malicious. The restore dialog's option handling at d7d1016f:179-194 and the PRIO-PARANOID assessment support the GUI distinction. No frequency estimate.
2. B2, missing record: accepted. Additional information links directly to the archived proof README at cb6b764d, including its environment. The setup, the private volume and results are on that page. The text makes no assertion about the total number of qubes involved in holding and restoring the backup. The two source logs are linked separately.
3. B3, visible steps and aliases: accepted. Names are shortened throughout, disclosed before the first log link. Each step checks an observable in order: restore option and contents, running target and absent marker plus halted restored qube, recorded qubesctl call and repeat check. No one needs to expand the fold or run an untrusted backup to read the result.
4. B4, mixed sources: accepted. The complete two-line file content, the qubesd entry and the qrexec policy entry are three separately introduced verbatim excerpts. None is presented as output of the other. All four lines and the full folded excerpt match arm-stock.log after the two substitutions.
5. NB1, mood: accepted. Check, find, locate and compare are inspection steps.
6. NB2, names: accepted. The throwaway target is `work`. The backup contains only `disp-mgmt-work`. The qubesctl call is named, not described as a Salt check.
7. NB3, cohesion: accepted. The subject is the backup author, followed by the condition on the name. It is a name-to-name comparison. Restore precedes the description of the target run.
8. NB4, purpose of check: accepted. The dom0 check looks for unexpected management qubes. Readers compare names with their restore records before using qubesctl.
9. NB5, fragment and scope: accepted. Links are part of complete sentences and role substitutions apply to both logs.
10. NB6, hyphenation and Expected: accepted. "Only on the command line" needs no pre-noun compound. The two expected facts are separate sentences, with the documentation link.

## Claude Opus 5.5

No blocking points.

1. Replaced "stock" in prose with "unpatched". The log filename stays literal.
2. Named `/tmp/root_proof` on the first check and in Actual. It has contents, not output.
3. Replaced "the second qube" with its role name.
4. Introduced `work` in the summary and use it in the rest of the text.
5. Name comparison and the later qubesctl run are explicit. Used the tested example in step 1 rather than implying a naming rule for arbitrarily long names.
6. The check refers to the recorded qubesctl invocation.
7. Added the proof README. The log check remains the procedure, with the existing fix in PR 50. This is verification of a prior observation, not instructions to set up a service.
8. Moved the shortening note ahead of both links.
9. Chose the option without a new tagging claim. The restore log contains a tagging warning as well as later tags. Neither proves a reliable check across systems. Compare the names with the user's own restore records instead.
10. Kept the two short paragraphs. One states the security grounds and the second qualifies the availability and gives the actual result. Shorter alternatives lost either the CLI limitation or the later run. The link to PR 50 stays a single reference.
11. S3 describes the observed halted state, not an unnamed actor. The long disclosure and existing title are fixed by the task. Reviewer credits cover the valid rounds through round 3.

## Claude Fable 5.2

No blocking points.

1. Added the later run as an explicit condition. Restore alone is not said to grant access.
2. Used the name match and specific role names, as in Opus point 5.
3. Named the restore option in step 1 and linked the manual in the lead.
4. Removed the count. The statement is about a throwaway target outside the backup, not the total test environment.
5. The introduction discloses that both logs have longer names.
6. The steps use parallel inspection verbs, name the file and make the comparison explicit.
7. Replaced harness terminology as in Opus point 1.
8. The fold discloses the omissions: header, result and cleanup. Only the contiguous excerpt between them is included. The original log is linked above it.
9. Links and the shortening note are complete sentences.
10. Separated the file and the two dom0 log entries. All four lines are verbatim apart from role names.
11. No tag rule added. The check uses a list of names and the user's restore records, as in Opus point 9.
12. The proof README does not explain the warning. We do not interpret it. The inventory, not a tag, supports the claim about the backup contents.
13. The steps give the before state and ask for a comparison. The outcome and exact lines are in Actual, not repeated in the steps.
14. Retained log verification with the original logs and proposed fix linked.
15. Retained role names and moved the disclosure earlier.
16. Retained the six headings, attacker first, sourced expectation, release and package, one fold and one-line disclosure. The two original lines are now in their proper contexts. Fable appears in review credit because round 3, not round 2, returned a valid critique.
17. No kind change. The title prefix warning refers to the existing title, which this body edit cannot change.

Choice: short report, CLI-only limitation, log inspection, separate excerpts and one fold. The link to PR 50 makes no claim about the proof testing its current head. git diff --no-index --shortstat against the prior input reports 24 insertions and 14 deletions. The added lines separate the three sources and restore the four grounds. style-check exited 0.
