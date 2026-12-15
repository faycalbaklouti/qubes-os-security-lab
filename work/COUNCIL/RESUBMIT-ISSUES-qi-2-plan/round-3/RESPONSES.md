# Responses to council round 3 on the plan, RESUBMIT-ISSUES-qi-2-plan

Result of the round: blocking (GPT 6.3 Astra 5, Gemini 4 Neon 4, Gemini 4 Carbon 5 blocking points). All three chose option A. Most points were right about the plan text: version 4 kept stale sentences of version 2 and put later decisions in the record. Version 5 is one current-state plan. Where a point would change a body, the answer says whether the body already does it or why it stays. The eight bodies went through three to five prose rounds each before this round, so each answer below names the body evidence.

## GPT 6.3 Astra

- B1 "They are the commands of the published run" overstates: accepted for the plan. Decision 4 now names the three kinds of change that the bodies state: placeholders (#11358, #11359, #11362), inputs the reader builds as steps (#11354 step 2 has the reader save the kernel and step 3 build the initramfs, so nothing is missing from the steps), and prose for unlogged preparation (#11358). It also says that this lane re-ran the printed steps only for #11355. No body changes: four rounds of prose critics on each of #11354, #11358, #11359 and #11362 checked those steps against the logs.
- B2 the readability exception for long runs: accepted in a narrower form. Decision 6 now asks for the complete commands and output of each reported case, and moves boot messages, harness setup and cleanup, and fix-PR parts behind the permalink. The per-issue table says what each fold holds. #11354 keeps its excerpt: it has the complete output of the test program and the hypervisor lines, and the other 598 lines are the boot of the QEMU guest.
- B3 #11358 is reviewed with `PROOF_URL`: rejected, with the reason now in decision 8. The queue format of 14 Dec prescribes this token for proof folders that the publisher publishes; the publisher replaces only that token and records it in the item (`proof_placeholders_replaced`). The corrected README can't be published first: the publisher acts only after this lane's STATUS is written, and lanes have no push access. The item tells the judge the one expected change.
- B4 decisions 6 and 13 disagree on the #11359 link: accepted. Decision 6 names the folder link of #11359 as the one exception, with its reason. FACTS.md marks the `TRACKER_SHA` plan of 14 Dec as superseded.
- B5 the snapshot as authorization: accepted. "State of the threads" now says that each queue item records the replaced body hash and that the judge holds the item on any change; post_apply.py also refuses an edit when the old body hash differs.
- NB1 releases: `R4.3` stays (templates.md); #11359 names 4.3.26 on the release line and the 4.4.1 test build with the identical script in Additional information.
- NB2-NB3 effects, conditions, one explanation, tested workarounds: kept as the critic recommends. #11351 has no cause pointer (decision 5).
- NB4 title exceptions: all five recorded (decision 7).
- NB5 screenshots: kept (decision 10).
- NB6 credit each model that wrote or revised the body: accepted (decision 11).
- NB7 any later edit needs review: accepted (decision 12, with wrong links added).
- NB8 version and wording of the plan: accepted (version 5, "what the user sees", decision 2 split into short sentences, links instead of the vote count).

## Gemini 4 Neon

- B1 #11351 release line and fold left out 4.3.20 and the workaround: the bodies already have them. The release line names 4.3.18 installed and 4.3.20 from current-testing, and the fold holds runs 1, 3 and 5 of trace 42 in full. Version 4 of the plan was stale on this; decisions 1 and 10 and the table now say so.
- B2 proof links and placeholders of #11358 and #11359: answered under GPT B3 and B4.
- B3 the record overrode the decisions: accepted. Version 5 has the current decisions in one list, the right authors in its header, the #11358 title in "Problem", and no claim that every PR explains the cause (#193 doesn't; decision 5).
- B4 steps: accepted for the plan (GPT B1). Every body says where its commands run. #11351 opens its steps with "Use an isolated test system and a throwaway qube without network", and #11359 asks for devices dom0 can boot without; decision 4 now lists both warnings.
- NB1 `sec` grounds and non-security notes: decision 2 covers sentence 1, the QSB ban and severity words. #11354 and #11356 make no security claim and have triggers in dom0, so they need no note.
- NB2 package NVRs: in the per-issue table.
- NB3 title churn, ben-grande, #11350 commenters, tag parity: decision 7 gives the churn reason; decision 5 explains why no issue mentions @ben-grande. #11350 keeps the workaround caveat and the skipped `pacman -Syu`. Each issue and its open fix PRs share the tag (the table; QubesOS/qubes-core-agent-linux#712 and QubesOS/qubes-builder-archlinux#83 carry `[sec:high]`).
- NB4 the vote count and missing links: replaced with links.
- NB5 D0 faults in the plan: fixed in version 5.

## Gemini 4 Carbon

- B1 placeholders: answered under GPT B3 and B4.
- B2 the full new title of #11358: accepted (decision 8). It keeps the current wording, which already names paranoid backup restore and has no component prefix; only the tag changes, as the kind review decided.
- B3 #11354 steps miss the kernel, initramfs and privcmd module: the body already has them as steps 2 and 3 (see GPT B1).
- B4 #11351 versions, fold, start of the daemon, cause pointer: versions and fold are already in the body (Neon B1). The Brief summary says the daemon was started by hand. The cause pointer stays out: marmarek is discussing the mechanism on #193, and the issue points there.
- B5 one current-state plan, fold contents, a clean final round on any changed body: accepted. The table states the fold of each issue. #11359 keeps lines 33-53: lines 1-32 hold the run header with lab and KSM notes, the baseline before the options were set, the package swap and the reboot trigger, and the reported case is the boot with both options. Every body that changed after a clean round got another round on its exact text (decision 12).
- NB1 package strings: in the table.
- NB2 #11350 sentence 1 links a source file: kept. The visible words name no file, and the link is the project's own comment on the key directory, as in the grounds posted on 14 Dec.
- NB3 tight Additional information: kept within decision 5.
- NB4 #11356 warning for a throwaway qube instead of a test machine: rejected. The commands change the whole dom0 display, so the windows of every qube on it are at risk.
- NB5 summary lines in folds: every fold has one.
- NB6 glossary terms: the bodies use qube, app qube, template, standalone and disposable.
- NB7 links for maintainer preferences: added.
- NB8-NB10 S6, W12, S11 and T6 in the plan: fixed in version 5.
