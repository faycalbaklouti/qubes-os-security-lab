# Responses, round 2 (issue, cut-only with a reader test), critic and reader GPT 6.3 Astra

Result of the round: clean (0 open reader points). Title: 0 cuts. Body: 12 cuts, 10 accepted and 2 rejected; one reader-skimmed sentence deleted.

## Body cuts

1. Lead "Since 18 Dec 2026, pacman and the Qubes updater both stop before installing anything in the Arch Linux template.": accepted (style-check gives no lead warning on it).
2. "The template still works.": accepted; the first sentence already says nothing gets installed, and the reader restated "the entire upgrade stops, including unrelated updates".
3. "A template up to date before 18 Dec prints this instead:": accepted; the reporter's own template is named in the disclosure.
4. "Both Qubes modules need rebuilding. When I forced ...": accepted.
5. "For now, add this under `[options]` ...": accepted.
6. "Both server packages stay at 21.1.26-1 and xf86-input-libinput at 1.5.0-1. All three miss fixes while held.": accepted.
7. "Hold xf86-input-libinput too: 1.5.0-3 conflicts with the old server.": accepted.
8. "Arch corrected the xorg-server provides mentioned in the PR in 26.1.0-2, so the generated versions match what pacman sees.": accepted.
9. "The PR cherry-picks cleanly onto `release4.3` without further changes.": accepted.
10. "Backport the PR to `release4.3` and publish a rebuilt qubes-vm-gui in the R4.3 repository.": rejected; the original statement "So R4.3 needs the PR on `release4.3` and a rebuilt qubes-vm-gui in the R4.3 repository." stays. The cut turns a statement of what R4.3 needs into an order to the maintainers, who decide how a fix reaches a release; issues-qubes.md section 2 and the writer card ask reports to state the problem and the tested result, and the plan round settled on stating the need.
11. Merge of the two test-setup sentences: rejected; the merged sentence carries two possessives ("Arch's ... Arch's"), which style-check flags as W12. The two original sentences stay, one possessive each.
12. "The test qubes were offline, so pacman used local repository copies.": accepted.

## Reader answer 6 (skimmed sentences)

- Cause sentence with the `release4.3` permalink: kept; it is the cause pointer (D3.7) and the only place the maintainer finds the lines to change.
- "Both server packages stay at 21.1.26-1 and xf86-input-libinput at 1.5.0-1.": kept; what the workaround holds back is a required fact (brief, and round-1 blocking point 2).
- "Arch corrected the xorg-server provides mentioned in the PR in 26.1.0-2 ...": kept; the PR's own description says Arch still has to fix its provides, so this one sentence changes the merge decision for the PR (it works with today's Arch).
- "Built against xorg-server-devel 26.1.0-4, the package requires exactly ABI 28.0, 26.0 and 11.0.": deleted; the completed upgrade in the Tested paragraph already shows the generated dependencies match.
- Test-setup sentences: kept; they define the starting state of the tested template (the reporter's state), which the Tested paragraph needs.
- "Related: #7048 ..." and "#6333 ...": kept, as decided in round 1 (non-blocking point on references): #7048 is the same break and #6333 tracks rebuild automation.
- Disclosure sentence: kept (always stays).

## Reader answers 5 and 7

- PROOF_URL: the placeholder the publisher replaces with the proof README permalink.
- No "Testing and verification" fold: the brief asks for a visible "Tested" paragraph under Additional information in an issue; the bold spoiler of D2.6 is for PR bodies.
- "What will trigger future rebuilds": out of scope for this report; it is the subject of #6333, which the text links.

## Final texts

- Title: identical to `cut-title.txt` (0 cuts).
- Body: `cut-body.md` with cut 10 and cut 11 rejected (original sentences restored) and the skimmed sentence above deleted. style-check on the final body: 0 failures, 1 warning (S6 on the one-sentence disclosure, which must stay one sentence).
- The body's two GUI claims ("a terminal opened with keyboard, mouse, resize and clipboard working", "apps started after a restart") were written ahead of the display-locked GUI check; the item is queued only after that check confirms them.
