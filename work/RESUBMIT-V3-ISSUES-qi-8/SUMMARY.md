# RESUBMIT-V3-ISSUES-qi-8: summary

Skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-maintainer-review (2026-12-16T03:35Z); no compaction happened.
Resume (round 4): skills loaded: qubes-submission-council, qubes-description-quality (2026-12-16T06:21Z).

| Issue | Text | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11391](https://github.com/QubesOS/qubes-issues/issues/11391) | written; retitled to [sec:high] per orchestrator decision (SEC-KIND-XFAM confirmed, maintainers' `security`, `P: major`); round 4 granted | plan r1 blocking (answered); prose r2, r3 blocking only on title.txt; r4 `--kind issue` clean; one restoration (the 'what was shown' ground) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391.json |
| [QubesOS/qubes-issues#11396](https://github.com/QubesOS/qubes-issues/issues/11396) | rewritten for [sec:mid] per orchestrator decision 06:41Z; retitled; grounds first; proof README line fixed in proof-for-publish | [sec:mid] plan round (item -sec-plan r1) blocking, answered; prose r4 `--kind issue` clean; one restoration ('I reproduced this') | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396.json (updated 07:31Z) |
| [QubesOS/qubes-issues#11400](https://github.com/QubesOS/qubes-issues/issues/11400) | written, title unchanged [bug:mid] | r1 blocking (answered), r2 blocking (answered), r3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11400.json |
| [QubesOS/qubes-issues#11330](https://github.com/QubesOS/qubes-issues/issues/11330) | written; title changes, tag [bug:low] unchanged; round 4 granted | r1 blocking (answered); r2, r3 blocking only on title.txt; r4 `--kind issue` clean, cut text byte for byte | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330.json |
| [QubesOS/qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331) | written; title changes, tag [bug:low] unchanged; round 4 granted | r1 clean; r2, r3 blocking only on title.txt; r4 `--kind issue` clean, cut text byte for byte | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-<n>/ (RESPONSES.md in every round).

## For the orchestrator

- Tool finding: council.py gates prose on reader questions 2 and 3 for every artifact, so a title.txt passed as a second file (as the brief asks when the title changes) always gets "not stated" and blocks; D3.3 forbids a title that names the fix. Lane qi-1 avoided it by not passing its title (#11350). With MAX_ROUND = 3 this left three finished bodies held. Either let the title reader answer only question 1, or allow one round on body.md alone.
- #11391: fepitre's QubesOS/qubes-builderv2#275 (open) supersedes our #273; the body points only to #275. The issue is open again after fepitre's 15 Dec comment. Tag: see HELD.md.
- #11396: now [sec:mid] (see the section below). The item supersedes the held retitle SEC-KIND-XFAM-QubesOS-qubes-issues-11396, which must not be applied as well.
- No duplicate found: each target is our own open issue; no other open item edits these bodies (the older RESUBMIT-ISSUES qi-1 and qi-7 items are held by the orchestrator, SEC-KIND items are retitles).
- Proof folders to publish (for #11330 and #11331, both held): /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-8/proof-for-publish/QubesOS__qubes-issues__11330__stock-4.3.20/ and .../QubesOS__qubes-issues__11331__stock-4.3.15/ (README.md by Claude Opus 5.5, run.txt copied from RESUBMIT-ISSUES-qi-1; check-ignore clean). The queued items link existing tracker permalinks.

## Quoted sentences

None of the five bodies is quoted in any comment (fepitre on #11391 quotes ryrona2; marmarek's #11400 comment, DemiMarie's #11396 comment, HW42 and ryrona2 on #11331 quote nothing), so no sentence had to be kept.

## Style-check WARNs (0 FAIL on all five)

- #11396: lead names code and W11 on line 7: the `-t`, `-h`, `-c` options are what the user writes in the file; kept. 
- #11400: lead names `qvm-notes --delete`, the command the user runs; S6 semicolon on line 36 is in the round-3 cut text and stays so the posted text equals the last round's artifact.
- #11391 (round 4): lead names `cache.templates` because the setting decides who is affected; S6 is on the disclosure sentence, which has to stay one sentence.
- #11330 (round 4): lead names `qubes-guid` and the `-p` option because they are the program and the input that trigger the bug.
- #11331 (round 4): none.

## Models (from this session's transcript and the council records)

| Step | Model |
|---|---|
| fact gathering, PLAN.md, FACTS.md, responses, restorations, proof READMEs | Claude Opus 5.5 (all 68 assistant messages of this session; no refusal fallback answered) |
| body text | Claude Opus 5.5 via prose_writer.py (writer gate; Fable 5.2 access constrained) |
| plan critique (round 1), cuts and readers (rounds 2-3) | GPT 6.3 Astra |
| earlier finding, verification, review, text | from RESUBMIT-ATTRIB/attribution.json, in each queue item's `models` field; #11391 has no entry there (unknown) |


## Round 4 (resume, 16 Dec 06:20-06:35Z)

The orchestrator granted round 4 (GRANT-ROUND-4) for #11330, #11331 and #11391 under the 04:19Z reader gate. All three came back `RESULT: clean` with `--kind issue` on body.md and title.txt. Each round-4 folder has a RESPONSES.md with one line per cut, restoration and reader note. #11330 and #11331 are the cut texts byte for byte. #11391 has one restoration: the cut dropped "I reproduced this", the 'what was shown' security ground, and style-check FAILs security-grounds without it. The HELD.md files are removed because the items are no longer held. Round 4 models: critic and readers GPT 6.3 Astra; responses, restoration and queue items Claude Opus 5.5 (this session, no refusal fallback answered).


## Hold answer for #11396 (16 Dec 07:20-07:31Z, skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication 07:20Z)

The pre-judge held the [bug:mid] body because of a kind disagreement. The orchestrator chose [sec:mid] (ORCHESTRATOR-DECISIONS.md 06:41Z/06:42Z). What changed:

- PLAN.md rewritten for the kind change (the old plan is PLAN.r1.md). Plan round as item RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396-sec-plan round 1, because rounds 1-3 were used and round 4 was granted for the prose. 3 blocking and 9 non-blocking points, all answered in its RESPONSES.md (one rejected with reasons: the cause and PR stay in Brief summary).
- Proof page: proof-for-publish/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/ is the full tracker folder (29 files, check-ignore clean). Only README.md line 8 changed: "Not a qube-isolation break: ..." became a "Security grounds:" paragraph (written by Claude Opus 5.5). The README adds no new style-check finding (17 FAIL / 27 WARN before and after, all on lines this lane didn't write: the models table, the template headings, KSM). **Publish it before the issue edit**, then fill PROOF_URL in body.md.
- Title: only the tag changed, to [sec:mid]. Body: Brief summary opens with the four grounds (attacker: a compromised client qube; boundary: keys held in another qube, the vault; precondition: opt-in package, Fedora vault with SELinux enforcing, option files, every time the service loads keys; shown: on Qubes OS 4.3.2 with 1.1.0, a confirm-each-use key, a github.com-limited key and a 30 s key signing 47 s after start). "Fedora vaults only" and "same output" claims were removed, as the critic asked.
- Round 4 (`--kind issue`, GRANT-ROUND-4): RESULT clean. All 6 cuts taken. One restoration: "I reproduced this", the what-was-shown ground, split into its own sentence to clear S6. style-check: 0 FAIL, 0 WARN.
- The proof page's models table still says "kept [bug:mid]". The pipeline rebuilds it from the item's updated `models` field.
- For the orchestrator: QubesOS/qubes-app-linux-split-ssh#3 must move to [sec:mid] in the same window (its own lane).
- Models: plan, responses, body edits, README line and queue item by Claude Opus 5.5 (this session, no refusal fallback answered); plan critic, cuts and readers by GPT 6.3 Astra.


## Hold answer for #11330 (16 Dec 08:08-08:20Z, skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T08:10Z)

The pre-judge held the body because its release line said "(4.3.18-1 fails the same assertion)" and no linked page shows 4.3.18. The only 4.3.18 evidence is the old trace at tracker d99ad3fb, and it covers only the empty-element case. So the parenthetical is dropped (plan option 1) rather than linked.

| Issue | Text | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11330](https://github.com/QubesOS/qubes-issues/issues/11330) | release line now "R4.3, qubes-gui-daemon-4.3.20-1.fc41."; title unchanged [bug:low] | item -holdfix: plan r1 blocking (answered: the 06:42Z decision concerns 11396 only; title added to the prose round; decision line requested), prose r2 `--kind issue` on body and title: clean; cuts removed the `-f` sentence and "and three-value control"; two whitespace fixes recorded | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330.json (updated 08:17Z) |

- style-check: 0 FAIL, 1 WARN. The lead names `qubes-guid` and `-p` because they are the program and the input that trigger the bug.
- For the orchestrator: the pre-judge asked for an orchestrator decision line naming the change. Please add "11330: drop '(4.3.18-1 fails the same assertion)' from the release line; no linked page shows 4.3.18." to ORCHESTRATOR-DECISIONS.md. The lane can't write it.
- #11396: its hold was already answered at 07:31Z (section above); nothing changed now.
- Models: plan, responses, release-line edit, whitespace fixes and queue item by Claude Opus 5.5 (this session, no refusal fallback answered). Plan critic, title cut and title reader by GPT 6.3 Astra; body cut and body reader by Gemini 4 Neon (routed by council.py; deletions only, no words written).

