# Responses to council round 1 (plan), EXP-U33-F01

Author: Claude Fable 5.2. Critics: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. Result: blocking (7 points). Every point is answered below; the plan's choice section and the drafts follow these answers.

## GPT 6.3 Astra

Blocking

1. The Qubes issue lacks the folded observed trace. Accepted. The issue keeps the decisive lines under Actual behavior and gets one fold under Additional information with the observed trace of the run with the shipped driver (the change, the writes, the scan of the image), next to the proof link.
2. "Two partial variants" while one arm was still running. Accepted and resolved by the run itself: the last arm ended at 19:30:45 UTC with exit code 0, its log was read, and RESULTS.md now carries its measured result. The texts say for each part only what its arm showed.

Non-blocking

- Decision 1, option B: agreed.
- Decision 2, "Xen doesn't count it as one": accepted. The mail says that SUPPORT.md lists the Windows frontend as supported with the caveat that it trusts the backend, and that I therefore report a plain bug.
- Decision 3, lead with the effect, cause before the reproduction: accepted. The first sentence states the effect in plain words. The second paragraph gives the observed result with the tested build.
- Decision 3, numbering only for the reproduction: accepted for the cause, which becomes connected prose. Rejected for the fix shape, which stays three numbered points. Evidence: our last cover letter on this list numbered its two fixes, and Tu Dinh answered by number ("I can rewrite Fix 2 using only your description", msg00075), which lets a maintainer take one part and leave another. The two other critics ask for the three points too.
- Decision 4, wording "for reference only", no request to apply or sign: accepted.
- Decision 5, release field, workaround first under Additional information: accepted. QSB-082 "as precedent": rejected, see Gemini's first non-blocking point; the two critics disagree and the maintainers' own practice decides (ISSUES.md rule 9, "Don't predict a QSB"; in qubes-issues#11350 the maintainers placed the impact themselves).
- Decision 5, "the fix is upstream's": accepted, now "Qubes takes PV driver updates from upstream".
- Decision 6, label each run with driver version and Driver Verifier state, cross-link the bugcheck evidence, leave out the earlier diff: accepted.
- Decision 7, the ambiguous zero: accepted. The texts say that with the reference build the backend received the 4 KiB that were written and nothing else. The proof page says how the other bytes were counted.
- Decision 7, the read path: accepted. Not in the opening. The limits sentence says that I didn't observe guest memory being overwritten.

## Claude Opus 5.5

Blocking

1. The fix shape must say what each part does, from finished arms. Accepted. Measured: with all three parts the change is ignored and I/O continues. With the length check and the SG bound only, nothing reaches the backend but every request after the change fails at once (Windows error 1). With the SG bound only, nothing leaks either, but each request is retried for about 25 seconds before it fails (error 1117, disk event 153). Each fix point carries its result.

Non-blocking

- Order (what breaks, SUPPORT.md with one clause on Qubes OS, cause, fix shape, reproduction, what was tested, no patch, disclosure): accepted.
- Reproduction without Qubes tools: accepted. The steps use `xenstore-write` in the backend domain, and one clause says the test attached the disk with `qvm-block`.
- Introducing commit: checked with `git log -S` and by reading the code before the April series. The re-read of the disk info on backend watch events came with 4b2e8d0 ("Re-read features after Connect", 2014). f3687ea ("Align blkif protocol values to 512B sectors", April 2026) only changed the unit: before it the request was counted in sectors of the current sector size and took one page per sector at 4096, so the same overrun existed (read, not run). No commit of the April series introduced it, so the mail names 4b2e8d0 in one clause and says that older releases were not run.
- Linux blkfront precedent: verified at torvalds/linux 0c2bc7e77f8a, drivers/block/xen-blkfront.c lines 2328-2342 (a connected device re-reads only `sectors`) and 2360-2364 (`sector-size` is read on first connect). One clause in fix point 2.
- Tested base: accepted. The diff file names its base in the header, and the mail says which tree was built and run and that master was read only.
- Subject: accepted as proposed, without a tag: "xenvbd: sector-size change on a connected disk sends unrelated guest pages to the backend".
- W12 and W11 wording: accepted ("the request's scatter-gather list"; the three parts in behaviour terms).
- Workaround content and the three-sentence Brief summary: accepted. What shows that the workaround works is the mechanism, not a test: the other qube has a backend entry for the Windows qube only while one of its block devices is attached there. The text says only that.
- "he" and "him": accepted. The texts name Tu Dinh or the maintainers.

## Gemini 4 Neon

Blocking

1. Mail order, commit ids near the top, fix shape and untested scope. Accepted in these parts: the order above; the tested tree db1af4dede92 and master df4cd2c55715 in the second paragraph; the fix points match the three hunks that were built as 9.1.0.301; `sectors` stays re-read, and an online resize from 64 to 96 MiB is now run with the shipped driver and with the reference build, so the mail can say whether it still works instead of leaving it untested; the reference build is also run under Driver Verifier. Rejected in two parts. (a) Naming `__BlkifRingPrepareSrb` as untouched: no text the list saw ever proposed to change it, so the sentence would narrate a discarded prototype; the arm with the SG bound alone already tells the maintainer how a failed prepare behaves (retried as busy). (b) A PAGE_SIZE cap: 9.1.0.301 has none and the mail describes exactly what was built. With the length check a larger sector size at connect only makes every segment take the bounce path; it is not part of this bug, and adding a cap would change behaviour beyond it (qubes-code-quality C3.3).
2. The issue: folded trace, release heading content, impact limits. Accepted: `R4.3.2`, `qubes-windows-tools-4.3.0-1` (xenvbd <public-ip>) in the release field; the limits (opt-in setup, the other qube can't choose the pages, no overwrite observed) under Additional information; one fold with the observed trace before the trailer lines.
3. The unfinished arm: resolved, see GPT's second blocking point.
4. The reference diff, the READMEs and the second page. Accepted: the diff is one separate file, never inlined in the mail or a README, with a header that says it is unsigned and not a submission; I write both READMEs fresh, run style-check and the render check, state KSM off, and publish logs with role names and without host names, IP addresses or audit IDs in names or contents. The second page stays a separate page, because the task is to rewrite both READMEs, with the disclaimer the critic allows as the alternative: its middle arm ran an earlier prototype that is not published and is not the reference change, and the page links the main page.

Non-blocking

- Drop the device-handling page and QSB-082 from the issue: accepted (ISSUES.md rule 9). The issue keeps one clause that Xen's SUPPORT.md excludes this case, so the report went to win-pv-devel as a normal bug, with the archive link. The link to QubesOS/qubes-vmm-xen-windows-pvdrivers#4 is rejected: a mention would put a cross-reference from our issue on a maintainer's own pull request, and the maintainers know their update path.
- The 20,495 figure: accepted. The texts say that the request carried seven further pages (28 KiB) and that 20,495 of those bytes were non-zero.
- Subject and title rules, steps, Expected: accepted. Mail subject as above, no tag. Issue title under 70 characters before `[sec:mid]`, attacker as subject, no component prefix. Steps start from creating and attaching the image and link the scripts. Expected states only the observable result.
- `Models used` from the transcripts: accepted. The line is built from VERDICTS.md section 5, this lane's transcript counts and the council summaries; model names appear only in the disclosure.
- D0 patterns of the plan: accepted for the drafts (no semicolon joins, sentences under 35 words, at most one possessive and two identifiers per sentence, main clause first).

## Choices

Decision 1: B (all three critics, msg00075). Decision 2: B. Decision 3: the order Opus gives, cause as prose, fix shape as three numbered points with the measured effect of each. Decision 4: B, as a separate file and one sentence. Decision 5: short issue with the fold, no precedent citations. Decision 6: two pages, the second with its disclaimer. Decision 7: the run on the main page, with the count explained.
