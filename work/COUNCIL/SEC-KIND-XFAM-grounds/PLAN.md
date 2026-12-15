# PLAN: Security-grounds edits for 27 bug-to-sec retitles (SEC-KIND-XFAM)

## Problem
The sweep SEC-KIND-SWEEP-20261214 queued 41 title changes from `[bug:*]` to `[sec:*]` (outside the #11350 group). An independent
review (this lane) confirmed 27, kept 8 as bug and found 6 that need more evidence (the AEM pair moved there after the arbiter
round). Two of the 27 are resolved upstream (QubesOS/qubes-issues#11391 closed by fepitre's b462830d, which supersedes
QubesOS/qubes-builderv2#273). The other 25 need a final title tag and a short grounds paragraph that claims nothing beyond the
linked evidence and doesn't contradict the body around it.

## Options
A. Apply the sweep's paragraphs as written: they overclaim on six items (onion-grater control and DisableNetwork, "opt-in"
   preloads, network attackers for install.sh, old harness versions on #41, ICMP on #714, "refuses them" on split-ssh).
B. One in-place edit per item: the tag (plus the title wording where it carries an undemonstrated claim: Whonix/onion-grater#15,
   arkenoi/qubes-win-idd-driver#10, QubesOS/qubes-issues#11364; and no component prefix on the five qubes-issues titles that had
   one, description skill D3.3), one grounds paragraph in the D4.1 shape (attacker and what they control, effect across the
   boundary, precondition and how common it is, what was shown and where, the result with the fix), and exact replacements of the
   sentences that the paragraph would contradict. Placement (D4.1, after the arbiter round): the paragraph opens the body, as the
   first paragraph of "### Brief summary" on qubes-issues and the first paragraph elsewhere; PRs keep the `Security grounds:`
   label, issues open with plain prose; no sentence points ahead to text below it.
C. Change only the tag: least noise, but a sec tag with no stated grounds is what the user's rule 7b and the maintainers' question
   on https://github.com/QubesOS/qubes-issues/issues/9044 ask us to avoid.

## Trade-offs
A vs B: B removes overclaims and stale lines a maintainer would stop at (https://github.com/QubesOS/qubes-issues/issues/10803).
B now vs a full rework now: the tag and its grounds can't wait; whole-body tightening, lab names in older traces, diary notes and the
`Models used:` line follow in the 48-hour rework (/srv/lanes/AGENTS.md: "existing items get the line in the rework").

## Maintainers' preference (evidence)
- Grounds stated once, naming who controls the input: https://github.com/QubesOS/qubes-linux-utils/pull/65
- Repetition is a burden: https://github.com/QubesOS/qubes-core-admin/pull/905
- Don't oversell: https://github.com/QubesOS/qubes-doc/pull/1609
- Support status is not impact: https://github.com/QubesOS/qubes-issues/issues/11350
- Text a human quoted stays (Atrate quoted #11364's Expected behavior): https://github.com/QubesOS/qubes-issues/issues/11364

## Choice
B. The judge re-reads the live body and its edit history right before the PATCH, matches the anchor and every replacement on the
raw Markdown (LF), sends title, paragraph and replacements in one PATCH, and stops on any mismatch. Priority changes against the
current titles: QubesOS/qubes-core-admin-client#543, QubesOS/qubes-issues#11358, QubesOS/qubes-builder-gentoo#15,
QubesOS/qubes-issues#11386 and mirage/qubes-mirage-firewall#239 go to low.

## Checker rule for this edit
The judge runs `style_check.py` on each body before and after the edit (the lane's `check/report.json` has both runs). The edit may add no FAIL class, and `security-grounds` must pass. Real leaks are removed in this edit (QubesOS/qubes-issues#11372: the lab path and the cloud provider name in its folds). The other FAIL classes a body already had stay for the rework with their reasons (REWORK.md): `models-line` (the user's rule puts the line on existing items in the rework), `headings` (whole-body restructuring), and `internal` hits that are lab qube names inside verbatim traces or true "KSM off" and "nested" test-environment notes. QubesOS/qubes-core-admin-client#543 and QubesOS/qubes-issues#11358 wait for the tracker fix of the #543 proof README (`hold_until` in their manifests).

## Current state of the 27 items (checked 14 Dec 13:15 UTC; all open, titles equal the sweep's old titles)

| item | title tag now | new tag | labels | last comment or review by others |
|---|---|---|---|---|
| QubesOS/qubes-builder-gentoo#15 | [bug:mid] | [sec:low] | - | none (bots only) |
| QubesOS/qubes-core-agent-windows#21 | [bug:mid] | [sec:mid] | - | omeg (member) comment, 10 Dec |
| QubesOS/qubes-core-agent-windows#20 | [bug:mid] | [sec:mid] | - | omeg (member) approved, 10 Dec |
| QubesOS/qubes-issues#11364 | [bug:mid] | [sec:mid] | P: default, needs diagnosis, pr submitted, affects-4.3 | Atrate, hippalectryon-0 (not maintainers), 10-11 Dec |
| QubesOS/qubes-core-admin#1015 | [bug:mid] | [sec:mid] | - | none (bots only) |
| QubesOS/qubes-app-linux-split-ssh#3 | [bug:mid] | [sec:mid] | - | none (bots only) |
| QubesOS/qubes-core-agent-linux#714 | [bug:low] | [sec:low] | - | none (bots only) |
| arkenoi/qubes-win-idd-driver#10 | [bug:low] | [sec:low] | - | none (bots only) |
| QubesOS/qubes-core-admin-client#543 | [bug:mid] | [sec:low] | - | none (bots only) |
| QubesOS/qubes-issues#11392 | [bug:mid] | [sec:mid] | C: windows-vm, P: default, needs diagnosis, pr submitted, affects-4.3 | none (bots only) |
| arkenoi/qubes-dispvm-fetch#1 | [bug:low] | [sec:low] | - | none (bots only) |
| QubesOS/qubes-antievilmaid#49 | [bug:mid] | no edit (needs evidence) | - | none (bots only) |
| Whonix/onion-grater#16 | [bug:mid] | [sec:mid] | - | none (bots only) |
| QubesOS/qubes-issues#11382 | [bug:mid] | no edit (needs evidence) | C: other, P: default, needs diagnosis, pr submitted, affects-4.3 | none (bots only) |
| QubesOS/qubes-gentoo#41 | [bug:low] | [sec:low] | - | none (bots only) |
| QubesOS/qvm-create-windows-qube#102 | [bug:mid] | [sec:mid] | - | none (bots only) |
| QubesOS/qubes-issues#11358 | [bug:mid] | [sec:low] | C: core, P: default, needs diagnosis, pr submitted, affects-4.3 | none (bots only) |
| QubesOS/qubes-issues#11363 | [bug:mid] | [sec:mid] | C: windows-tools, P: default, needs diagnosis, pr submitted, affects-4.3 | none (bots only) |
| QubesOS/qubes-issues#11387 | [bug:low] | [sec:low] | P: minor, C: Gentoo, needs diagnosis, affects-4.3, community template | none (bots only) |
| QubesOS/qubes-issues#11372 | [bug:mid] | [sec:mid] | C: core, P: default, needs diagnosis, pr submitted, affects-4.3 | none (bots only) |
| mirage/qubes-mirage-firewall#239 | [bug:mid] | [sec:low] | - | none (bots only) |
| arkenoi/qubes-win-idd-driver#11 | [bug:low] | [sec:low] | - | none (bots only) |
| QubesOS/qubes-issues#11386 | [bug:mid] | [sec:low] | C: Gentoo, P: default, needs diagnosis, pr submitted, affects-4.3, community template | none (bots only) |
| Whonix/onion-grater#15 | [bug:mid] | [sec:mid] | - | none (bots only) |
| QubesOS/qubes-issues#11396 | [bug:mid] | [sec:mid] | C: other, P: default, needs diagnosis, pr submitted, affects-4.3 | none (bots only) |
| arkenoi/qubes-dispvm-fetch#2 | [bug:low] | [sec:low] | - | none (bots only) |
| QubesOS/qubes-core-agent-linux#715 | [bug:mid] | [sec:mid] | - | none (bots only) |

## After the arbiter round (round 5)
Round 5 asked which side the maintainers would take on each open point (critics: openai/gpt-6.3-astra blocking on 6 points,
ai-gateway/gemini/gemini-4-neon blocking on 3, ai-gateway/gemini/gemini-4-carbon ready after non-blocking changes,
anthropic/claude-fable-5-2 returned no critique). Where they disagreed, the description skill's rules and the maintainers' evidence
decided (council skill step 3). Decisions, each answered in RESPONSES-round-5.md:
- Grounds first in every body (GPT, D4.1), with no look-ahead frames (Neon); PR #11 keeps the label and the grounds first, since
  D2.1 asks sentence 1 for the user-visible problem without code names, which the grounds paragraph is.
- Component prefixes dropped from five qubes-issues titles (GPT, D3.3); #11364's title names the batch file that ran on Windows 11.
- #543 and #11358 held until the tracker proof README is fixed and #543's permalink points at the fixed commit.
- QubesOS/qubes-antievilmaid#49 and QubesOS/qubes-issues#11382 withdrawn to needs evidence (GPT's point on AEM's threat model,
  checked against the AEM README and the Qubes AEM page).
- Real leaks removed now (#11372); lab qube names inside verbatim traces, "KSM off" and "nested" notes, headings and the
  Models used line stay for the rework (Neon, Carbon; the user's rules on exact traces, KSM state and the Models used line).
Final texts: TEXTS-final.md; checker: check-report.json (no new FAIL class on the 25 edits, security-grounds passes on all 25).
