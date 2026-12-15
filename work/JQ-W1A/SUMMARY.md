# JQ-W1A: judge worker for three judge-queue items (2026-12-12)

Separate clarity and priority judge (rule 6b) for items I did not write. Each live target was re-read in full right before posting; ACTIONS.md was checked for earlier posts from other sessions.

| Item | Decision | URL or reason |
|---|---|---|
| R2-anaconda-addon-30-reply | posted, tightened | https://github.com/QubesOS/qubes-anaconda-addon/pull/30#discussion_r4901337759 |
| R3-qubes-issues-11402-backup-followup | posted, rewritten | https://github.com/QubesOS/qubes-issues/issues/11402#issuecomment-7662363461 |
| R3-securedrop-workstation-2070-pr-link | held | legoktm already triaged #2071 (project board, status change) and assigned #2070 to us 26 h ago; the PR diff equals the proposed patch; a reply adds nothing and reads as a review nudge |

## Notes per item

anaconda-addon#30: the reviewer (ryrona2, not a repo member) asked a direct question in an open thread, and no maintainer has commented. The answer is factual: the joined line is 90 characters, the repo was formatted with black in 2fca233, and black re-adds the parentheses, as for disp_firewallvm_and_usbvm at lines 746-748. No code change. Posted about 2.5 h after the review; the thread is left unresolved.

qubes-issues#11402: closes the loop on ben-grande's "Diagnose and PR to the mentioned issues are welcome." Three overstatements in the draft were fixed: #1025 is only "Related to" #9256 (it fixes the remaining qubesd KeyError); #8618 wasn't one of the "seven"; the #4493 thread calls it hardware-specific but traced nothing to "microcode corruption". One sentence now says why #10558 and #8867 have no PR yet.

securedrop-workstation#2070: no AI policy exists in that project's contributing docs (developers.securedrop.org contributing, contributor_guidelines, making_pr); our earlier posts there carry "Written with AI assistance.", and any later reply should keep it. Unblock: a maintainer question or review on #2070 or #2071.

## Records

- JUDGE-QUEUE/done/R2-anaconda-addon-30-reply.md
- JUDGE-QUEUE/done/R3-qubes-issues-11402-backup-followup.md
- JUDGE-QUEUE/held/R3-securedrop-workstation-2070-pr-link.md
- ACTIONS.md: two JQ-W1A lines (23:55 UTC)

## Observation, no action taken

On core-admin#1025 and #1026 the only red check is codecov/project, a project-coverage delta; codecov reports all modified lines covered and the other checks pass. Nothing to do unless a maintainer asks.
