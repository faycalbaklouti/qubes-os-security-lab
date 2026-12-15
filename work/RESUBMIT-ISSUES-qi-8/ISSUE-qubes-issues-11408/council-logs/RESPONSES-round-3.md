# RESUBMIT-ISSUES-qi-8-11408, round 3, prose

All three reviews were valid. None found a blocker. The author of this round's input was openai/gpt-6.3-astra. Claude Opus 5.5 (ai-gateway-anthropic/claude-opus-5-5) then revised the text, including a correction to the description of the empty log sections. GPT 6.3 Astra checked those edits and recorded these decisions. The revised file needs its own review.

## Gemini 4 Neon

1. Accepted. The subject is now "Three sections". The list names lsusb, sender units and receiver processes separately. The kernel option stays in the comparison, but it isn't evidence of an allowed keyboard connection. The last sentence therefore names the policy and the recorded decision.
2. Accepted on scope. The network step failed in every run. The proof README records that setup wrote the settings before the failure. "By then" links the two sentences. We kept the second mention of the emulated IOMMU because "it" could refer to the VM or to setup.
3. Accepted. The consequence follows the permission. The scope is the choice to untick a box which starts ticked on detection. The label explains why someone with another keyboard might do so. We have no count of such users.

Choice: keep the short link to the fix, the stated test limit, three steps, sourced expectation, existing-install limitation and a single fold. The screenshot, journal and two distinct boots support different parts of the report. The rest of the implementation and the other option stay with the PR.

## Claude Opus 5.5

1. Accepted. The label discourages selecting this option if a non-USB keyboard is available. This appears in the full screen and in the source at line 543. No frequency estimate is implied.
2. Accepted. "So" links the permission to its possible consequence without suggesting a second event was observed.
3. Partly accepted. The revised lead-in says when the fixed package was installed. A bare "with the fix" could suggest a later update changes an already installed system. The fixed output stays so a reader can compare the same checks and see why the kernel option is included. The shortened lines are labelled as such.
4. Accepted. Actual states the observed permission before showing the unpatched result.
5. Accepted. The setup screen now introduces its own list and warning.
6. Accepted. The three sections are named in the terminology of the log.
7. Accepted. The required single Models line accounts for the S6 warning. NOTES.md records why it stays. The names match the earlier attribution and successful reviews.
8. We kept the proof of the change, timing of the package installation and the limit on the typing claim. Those details disambiguate the two results. No part of the fix mechanism or second configuration was added. Length is advisory.

Choice: keep the reproduction, exact quoted warning, observed lines, PR pointer, limitation and one fold, including the screenshot. Logs 40 and 44 are labelled separately. Log 45 is the fixed run.

## Claude Fable 5.2

1. Accepted. "After" separates initial setup from the later permission, and the consequence follows directly.
2. Accepted. The text states who is affected and how the option starts. See also Opus point 1.
3. Accepted. The test used copies of one installed disk. The text describes when the fixed addon went in, without claiming a second ISO installation. The setup failure is described in terms of runs, not installs.
4. Accepted. The hang is on the preceding boot, distinct from initial setup.
5. Accepted. The fold distinguishes unit names and processes.
6. Agreed. The quotation matches screenshot 02 and lines 699-700. The next packet includes the source excerpt so the anchor can be checked directly.
7. Agreed. The package list is from log 40. The policy, command line and recorded decisions are from log 44. The full second-boot block is unchanged.
8. Agreed. The commands, journal and package lines and both visible output blocks are unchanged. The journal order supports the qualification about networking.
9. Agreed. All three reviewers already contributed valid reviews before this round. The next review names Opus as the author of the revised text and must include independent critics.
10. Agreed. S6 reflects the mandated disclosure format.
11. Agreed on the opening, test limit, numbered checks, sourced expectation, PR placement, fold, VM terminology and template. The PR remains the place for the cause, converse case and Salt details.

Choice: keep the three fixed lines with the corresponding stock output. No further PR material is needed.

## Result

Round 3 was clean on 614a77c45b907e69e6fe500cdefcac98422bce7efdbf02a8e5713efca8c6e911. The revision adds 7 lines and removes 7 compared with that input (+61 -30 against the original issue). Its SHA-256 is 44cd84d9a71c514a07ea3ab80b5968aed76f1cc44c03bbf4c1e5ad2b83200e2b. The revised style check has zero failures and one warning. Only the next review can clear these changed bytes.
