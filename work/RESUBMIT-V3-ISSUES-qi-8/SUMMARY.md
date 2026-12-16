# RESUBMIT-V3-ISSUES-qi-8: summary

Skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-maintainer-review (2026-12-16T03:35Z); no compaction happened.

| Issue | Text | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11391](https://github.com/QubesOS/qubes-issues/issues/11391) | written, held (HELD.md): title reader blocks in round 3, and the tag needs an orchestrator decision ([sec:high] confirmed by SEC-KIND-XFAM and the maintainers' security label, the brief says keep [bug:mid]) | plan r1 blocking (answered); prose r2, r3 blocking only on title.txt; body reader clean in r3 | none |
| [QubesOS/qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396) | written, title unchanged [bug:mid] | r1 blocking (answered), r2 blocking (answered), r3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396.json |
| [QubesOS/qubes-issues#11400](https://github.com/QubesOS/qubes-issues/issues/11400) | written, title unchanged [bug:mid] | r1 blocking (answered), r2 blocking (answered), r3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11400.json |
| [QubesOS/qubes-issues#11330](https://github.com/QubesOS/qubes-issues/issues/11330) | written, held (HELD.md): title reader blocks in round 3 | r1 blocking (answered); r2, r3 blocking only on title.txt; body reader clean in r2 and r3 | none |
| [QubesOS/qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331) | written, held (HELD.md): title reader blocks in round 3 | r1 clean; r2, r3 blocking only on title.txt; body reader clean in r2 and r3 | none |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-<n>/ (RESPONSES.md in every round).

## For the orchestrator

- Tool finding: council.py gates prose on reader questions 2 and 3 for every artifact, so a title.txt passed as a second file (as the brief asks when the title changes) always gets "not stated" and blocks; D3.3 forbids a title that names the fix. Lane qi-1 avoided it by not passing its title (#11350). With MAX_ROUND = 3 this left three finished bodies held. Either let the title reader answer only question 1, or allow one round on body.md alone.
- #11391: fepitre's QubesOS/qubes-builderv2#275 (open) supersedes our #273; the body points only to #275. The issue is open again after fepitre's 15 Dec comment. Tag: see HELD.md.
- #11396: SEC-KIND-XFAM's [sec:mid] is still held on the proof README's "Not a qube-isolation break"; the queued body is written for [bug:mid] and must not go out under a [sec:mid] title.
- No duplicate found: each target is our own open issue; no other open item edits these bodies (the older RESUBMIT-ISSUES qi-1 and qi-7 items are held by the orchestrator, SEC-KIND items are retitles).
- Proof folders to publish (for #11330 and #11331, both held): /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-8/proof-for-publish/QubesOS__qubes-issues__11330__stock-4.3.20/ and .../QubesOS__qubes-issues__11331__stock-4.3.15/ (README.md by Claude Opus 5.5, run.txt copied from RESUBMIT-ISSUES-qi-1; check-ignore clean). The queued items link existing tracker permalinks.

## Quoted sentences

None of the five bodies is quoted in any comment (fepitre on #11391 quotes ryrona2; marmarek's #11400 comment, DemiMarie's #11396 comment, HW42 and ryrona2 on #11331 quote nothing), so no sentence had to be kept.

## Style-check WARNs (0 FAIL on all five)

- #11396: lead names code and W11 on line 7: the `-t`, `-h`, `-c` options are what the user writes in the file; kept. 
- #11400: lead names `qvm-notes --delete`, the command the user runs; S6 semicolon on line 36 is in the round-3 cut text and stays so the posted text equals the last round's artifact.
- #11391 (held): lead names `cache.templates`, the setting that decides who is affected; W11 line 14 is a setup step that has to name the repository; S6 on the disclosure sentence, which must stay one sentence.
- #11330 (held): lead names the `-p` option, the input that triggers the bug.
- #11331 (held): none.

## Models (from this session's transcript and the council records)

| Step | Model |
|---|---|
| fact gathering, PLAN.md, FACTS.md, responses, restorations, proof READMEs | Claude Opus 5.5 (all 68 assistant messages of this session; no refusal fallback answered) |
| body text | Claude Opus 5.5 via prose_writer.py (writer gate; Fable 5.2 access constrained) |
| plan critique (round 1), cuts and readers (rounds 2-3) | GPT 6.3 Astra |
| earlier finding, verification, review, text | from RESUBMIT-ATTRIB/attribution.json, in each queue item's `models` field; #11391 has no entry there (unknown) |
