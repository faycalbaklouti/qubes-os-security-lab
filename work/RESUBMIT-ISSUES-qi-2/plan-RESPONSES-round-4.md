# Responses to council round 4 on the plan, RESUBMIT-ISSUES-qi-2-plan

Result of the round: blocking (GPT 6.3 Astra 4, Gemini 4 Neon 5 blocking points). Gemini 4 Carbon timed out after 900 s. Both critics chose option A. They found that version 5 claimed more than the bodies do. Two answers of round 3 were wrong: "Every body says where its commands run" and "every body stays within decision 5". Version 6 describes what the bodies actually do, and four bodies change where the critics found real gaps. Each of those four gets one more prose round on its exact text (#11354 round 5, #11355 round 3, #11358 round 5, #11359 round 6). Points still open after this answer go to plan round 5, the arbiter round of the council skill.

## GPT 6.3 Astra

- B1 the final text of #11358 escapes review because of `PROOF_URL`: accepted. Decision 8: after the publisher replaces the tokens, the judge checks the corrected README at the new commit and runs one council round on the exact body to be posted, as the skill asks for any change after the last round. The raw log now uses `PROOF_BASE` too (Neon B4).
- B2 "The other steps are the commands of the published runs" overstates: accepted. Decision 4 now says which steps were re-run as printed (#11355 only) and how each other issue's steps describe or adapt its run, including #11351's program list and #11356's script.
- B3 decision 6 promises the complete output of every reported case, while #11354 reports more cases than its fold shows: accepted. Decision 6 now covers the primary unpatched case. Decision 5 says a secondary run links its own record. #11354 now links the record of its Qubes OS run (tracker f6a22c2, proof README of QubesOS/qubes-vmm-xen#226, whose table has "did not return within 90 s" for stock `release4.3`).
- B4 the five title exceptions: accepted. Decision 7 quotes the brief that limits title changes, so the five titles are outside the edit this lane may make, and the checker warnings are recorded, not waived.
- NB1 title and open state before applying: added to the item notes.
- NB2 #11359's release distinction: kept. The release line names the affected package; Additional information names the build that was tested and links both scripts.
- NB3 "The next paranoid restore clears it": accepted. #11358 now says "From the code, I expect the next paranoid restore to clear it."
- NB4 "fixes this and explains the cause" in three bodies: kept. The PR is the subject, and the sentence tells a maintainer where the cause is, which description-quality D3.1 asks for.
- NB5 #11359 folder link: decision 6 calls it a folder permalink.
- NB6 tag parity is premature: accepted. The tags match once #11358 and QubesOS/qubes-core-admin-client#543 are retitled together (decision 8).
- NB7-NB8 screenshots and attribution: kept. The text credits were checked against transcripts and body hashes, and the plan header now names who revised which body.
- NB9 stopping rule wording: accepted (decision 12).
- NB10 omissions: kept.
- NB11 plan wording: mostly accepted. "Remove 'This is the log linked below' from #11350": kept, because #11350 is final after its arbiter round and the sentence introduces the rename note.

## Gemini 4 Neon

- B1 decision 4 misstates the steps, and #11358 has gaps: accepted for the plan (GPT B2). For #11358, partly accepted. A tag listing is now step 2 (`qvm-tags test-appvm list`), so a reader can check Expected, which now says "Step 2 doesn't list `backup-restore-mgmt`, and dom0 refuses step 3." The restore command with `--passphrase-file pass` is the command of the proof README, line 19, so it stays. The preparation stays in prose: the run didn't log those commands, and round 4 of the prose council asked not to add unlogged commands.
- B2 decision 5 and #11359's Additional information: accepted. #11359 keeps one cause sentence ("reads the option with `getarg`, which returns only the last value"). The sentences on validation and on the fix are gone, and so is the clause about the test command line, which the fold shows. Decision 5 now asks for a workaround's cost only where a run shows one, so #11351 adds none: its effect on menus wasn't tested. A dependency PR may be named as such, as in "It needs QubesOS/qubes-windows-utils#11".
- B3 #11354's Qubes OS run has no record link: accepted (GPT B3). Decision 6 is narrowed as asked, and rename notes appear only where something was renamed.
- B4 #11358 links two commits of one folder, and the substitution needs a check: accepted. The raw log is `PROOF_BASE/raw/run-c543c.log`, which proof_step.py turns into the raw log at the corrected commit. Decision 8 adds the judge's check. Not taken: "the substitution needs no further round". The skill asks for one more round on any change, and GPT B1 asks for it.
- B5 decision 11 and plan-council critics: accepted. The review step now names plan-council critics with a valid critique, so Gemini 4 Carbon is added to #11355 and #11358, and every body now names Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon as reviewers (#11350 also Claude Fable 5.2). The `later analysis` step of #11358 is now in decision 11. Text credits were checked: #11351 and #11355 changed only in the model line on 15 Dec, which their lines now say; #11362 is unchanged since 14 Dec.
- NB1 D0 faults in the plan: fixed where touched in version 6.
- NB2 stopping rule: accepted (decision 12).
- NB3 #11354 opening clause: kept, as in its round-4 responses.
- NB4 the #11359 folder link: kept; follow-up on the checker in SUMMARY.md.
- NB5 titles of all items in the plan: the per-issue table has every tag; the queue items carry every current title.

## Gemini 4 Carbon

- No critique in this round (timeout).
