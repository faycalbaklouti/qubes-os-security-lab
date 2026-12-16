# Responses to round 2 (prose), RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11383 (claude-opus-5-5, 16 Dec 2026)

Result: clean (GPT 6.3 Astra cut and reader, 0 open points). body.md is the cut text with the changes below.

## Cuts
All 8 cuts taken. Two follow-up edits after the style check: the cut sentence "If the private volume is the qube's only file, removing it also removes the qube's directory" had two possessives (W12), now "the only file of the qube ... the directory of that qube"; the cut "qvm-backup's concatenated tar streams" put a possessive on a program name (W12), now "the concatenated tar streams that qvm-backup writes". Both keep the cut's meaning.

## Reader answer 6 (skimmed sentences)
- "This is the verify-only case of #3498.": kept. It is the required related-issue reference (D3.7); #3498 is open with the maintainers' labels security and P: major, and its title and quoted comment by marmarek describe this behaviour, so a maintainer can link or close against it at once.
- "To clean up, run qvm-remove -f backup-test and delete the files.": deleted.
- "The same check remains on main.": kept. It is the affected-releases fact (D3.7); the release line names only R4.3 and the fix PR targets main (checked on e0746d6f, 16 Dec).
- Disclosure sentence: kept, always stays.

## Reader answer 5 (what a reviewer would check)
Questions about the fix (selected qubes, excluded volumes) belong to QubesOS/qubes-core-admin-client#545; noted in SUMMARY.md for whoever next revises that PR. No sentence added to the issue.
