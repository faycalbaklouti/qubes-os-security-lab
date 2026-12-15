# Plan: publish the qubes-mcp audit in the tracker

Target repository: faycalbaklouti/qubes-os-security-lab (our own tracker). Nothing here is sent to another project.

## Problem

The audit of alex-schose/qubes-mcp v1.2.0 (commit 9bf3b7d) has five findings and three lane records (finder, verifier, cross-family review) that disagree in places on priority and scope. None of it is in the public tracker yet. The pages must let a reader check every claim against a raw log, show corrected verdicts as corrected, and carry no lab-internal names.

## Decisions

1. Which verdict a page states.
   A. The finder's (01 is sec:mid, 04 covers `qubes.GetDate` from leads only).
   B. The latest review that the logs back: the verifier for the scope of 04 (three probes, the finder's patch incomplete), the cross-family review for 01 (sec:low, the anonymity-gate half is not security). Each page says who changed what.
   C. All three side by side, no choice.
   Chosen: B. Evidence: the brief ("where the verifier corrected the finder, the verifier's verdict wins and the page says so"); the tracker's claim bar (never state impact beyond what was shown); the status note of 14 Dec already follows the cross-family review.

2. Proof layout.
   A. One folder for the whole audit, because one script run exercised all five findings per arm.
   B. One folder per finding, holding that finding's log sections (cut from the run logs, lines unchanged), its harness test and the tested patch; plus one folder with the complete run logs and the evidence for what was found clean.
   C. One folder per finding with full copies of every log.
   Chosen: B. A makes each advisory link a folder where most of every log is about other findings. C repeats about 150 KB five times. B repeats a few KB and keeps the complete logs one link away. Evidence: the brief ("One proof folder per finding or per tested claim"); AGENTS.md rule 6b (every element earns its place, full traces stay reachable).

3. Where each finding goes. 01a, 02 and 04 are security findings in a third-party project: `advisories/04-community-projects/` (new, with a short README), rated LOW, numbered 01 to 03. 01b, 03, 05, four minor notes, the corrected claims and the clean list go on `docs/audits/exp-u43-2026-12-14.md`. Evidence: the brief; tracker AGENTS.md section 4.

4. What an advisory says first. The four grounds in the first paragraph in the QSB form (attacker by role, what they control, the boundary in qubes-mcp's own trust model with its quote, the precondition and how common it is, what was shown and on what), then the limits, then "Am I affected?", workaround, how to check a fix, fix state, evidence. Evidence: `security-writing.md` sections 2 to 4; the user's rule of 14 Dec on security grounds.

5. Workarounds.
   A. Offer policy lines that deny the service in an earlier policy file. They were never run, and `qmcp check` verifies that its own file decides 62 precedence claims, so they may turn the check red.
   B. Say what was tested: the reference change (before, after, reverted on two hosts, nine normal-use checks), and that no configuration-only workaround was tested. Add the setups that reduce exposure when they follow from the project's code, marked as read from code.
   Chosen: B. Evidence: tracker rule that workarounds are verified; claim bar.

6. The tested patches. Gemini 4 Neon wrote them during the audit.
   A. Leave them out. B. Publish them as test artefacts, labelled with their author and as not reviewed by the project.
   Chosen: B. The after-run can't be checked without the exact change. The rule on Gemini bars submitted code and user-facing pages, not test artefacts; every page is written by Claude Fable 5.2.

7. Raw logs. Role names replace lab qube names, with the mapping in each README. `host=` takes the tracker's `<lab-host>` form. Qubes of unrelated tests on the shared host become `other-test-N`. pytest paths become `<poc>/`. Everything else stays byte for byte, including the random project labels. Evidence: PROOF-RULES step 3; the "Names in the log" section of the qubes-doc ConnectTCP proof.

8. Gaps the pages state. No packet was sent through the router (01a). Qubes' "Denied" notices weren't captured (04). Finding 03 used a stand-in gateway qube. The policy matrix lists every allow but only 40 of 609 asks. The finder's two regression logs cover different sets of tests, so I ran the project's documented test command on the unmodified tree, the first patch set and the complete probe change on one machine and publish those three logs.

9. Upstream state. No issue and no fix exists upstream (issue list and `main` checked on 14 Dec 2026, 20:03 UTC). The pages say so and promise no date.

10. Every page ends with the `Models used:` line (shares as measured by the cross-family review) and `Written with AI assistance.`

## What the tracker's owner and readers would prefer

The brief fixes the layout (decisions 2, 3). The claim bar and the 14 Dec rule on security grounds decide 1, 4, 5 and 8. For 6 and 7 the nearest precedent is the existing proof folders, which carry the tested patch and a names section.

## Decision

Council round 1 on this plan (14 Dec 2026): blocking, 10 blocking points from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Every point is answered in `round-1/RESPONSES.md`. All three critics chose 1B, 2B, 5B and 6B. The plan stands with these changes.

- Decision 5: the first patch set (five changes) was tested before, after and reverted on two systems with nine normal-use checks. The complete probe change for 04 was tested on one system, for the probes and `qmcp check` only. The two are reported apart. "No configuration-only workaround was tested" appears only for 01a and 02. Setups that reduce exposure go in the limits paragraph, marked as read from the code.
- Decision 6: plain diffs only, in `patch-tested/`, described as unreviewed changes written for the test. No model name in body text. The first 04 diff is marked incomplete.
- Decision 7: mapped tokens are lab qube names, probe and file names that carry a lab tag, the audit ID in log lines, pytest and work paths, and the host-name line. `boot_id` stays, as in published proofs. No README prints an original name. The copy script scans every published file with the checker's internal-name rules.
- Decision 8: results of the new unit-test runs are stated only from finished logs. Added caveats: dom0's journal keeps every qrexec call; the `qubes.Notifications` rule is Qubes OS 4.3's default; no log exists of the check on a real Whonix gateway; the scripts that drove the live runs were not kept.
- Decision 9: "On 14 December 2026 the qubes-mcp repository had no issue or pull request about this", checked again at handoff.
- Decision 10: the `Models used:` line names finding, verification, tested patch, review, tests, text and text review.
- 01a states the observation (the hub opened the firewall of a clone on the lead's net qube); no packet was sent, and no new live run is added in this lane.

Files:

- `advisories/04-community-projects/README.md`
- `advisories/04-community-projects/01-LOW-qubes-mcp-lead-firewall-bypass-by-clone.md` (01a, names 01b as a related gap)
- `advisories/04-community-projects/02-LOW-qubes-mcp-menu-items-dom0-png-retint.md` (02)
- `advisories/04-community-projects/03-LOW-qubes-mcp-qube-name-probes.md` (04)
- `docs/audits/exp-u43-2026-12-14.md` (six verdict rows, four observations outside the count, corrected claims, checks that found no further problem)
- `proofs/alex-schose__qubes-mcp__lead-clone-firewall/` (01a and 01b)
- `proofs/alex-schose__qubes-mcp__menu-items-png-retint/` (02)
- `proofs/alex-schose__qubes-mcp__qube-name-probes/` (04; complete diff and policy-parser logs first)
- `proofs/alex-schose__qubes-mcp__whonix-gateway-policy/` (03)
- `proofs/alex-schose__qubes-mcp__hidden-project-template-guard/` (05)
- `proofs/alex-schose__qubes-mcp__audit-runs/` (complete logs of both systems, policy matrix, property test, unit-test logs, `SHA256SUMS`)

Checks before handoff: `render_md.py` on desktop and phone and with `--check`; `style-check --kind issue` on every page with no FAIL and every WARN answered in SUMMARY.md; every claim compared with the raw logs; council prose rounds on the combined diff until clean; a secret scan of the diff.

## Decision update, 15 December 2026 (Claude Opus 5.5)

- Decision 3: the three advisories are numbered 02 to 04, not 01 to 03. The pending patch of another lane (virglrenderer audit) creates the same folder with a MEDIUM advisory numbered 01. The tracker lists the most critical page first, so the MEDIUM page keeps 01 whichever patch lands first. Both patches create the folder README; SUMMARY.md tells the publisher how to apply them in either order.
- Decision 9: the upstream state was checked again on 15 December 2026 (`main` still 9bf3b7d, the issue list holds only the closed docs PR #1). The pages give that date.
- Decision 8: a fourth unit-test run (1.2.0 with only the kept complete-change diff, which also holds the five Whonix rules) is published with its result, 1874 tests, 4 failed.

## Arbiter ruling, followed (round 5, 15 December 2026, Claude Opus 5.5)

Rounds 1 to 4 blocked, so round 5 asked which side the maintainers would take on each open point. Both valid critics (GPT 6.3 Astra, Gemini 4 Neon) kept decisions 1B, 2B, 5B and 6B and ruled for the author on the four disputed points: the brief's file name for the notes page stays, with the rename left to the publisher; the folder README stays separate from the other lane's pending one; "accept" stays as the project's term; advisory 02 keeps the manual comparison instead of an untested command. They also found four factual errors, which were fixed from the code at 9bf3b7d (round-5/RESPONSES.md). Round 6 confirmed the fixes with no blocking point, and round 7 checks the three wording fixes taken from round 6.
