# DOCS-REFRESH-20261218-1513, round 2: responses

Critic: GPT 6.3 Astra (cut and reader), RESULT clean with 0 open reader points. Author: Claude Opus 5.5. Context: PLAN.md and the round-1 responses.

`git diff --shortstat` before the round: 9 files changed, 97 insertions(+), 30 deletions(-). After: see the end of this file.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | README: link text "dom0 input audit", "from the intended window" | Rejected. The link text keeps the audit's own title, "input diversion in dom0", so the reader finds the page they clicked; "the window you meant" is plainer. |
| 2 | README: "New qube windows bypass Xfce's opt-in focus stealing prevention in three cases. The device attachment prompt reads device names as markup." | Accepted: one finding per sentence, with the actor first. |
| 3 | README: "The audit reported [#11425][i11425]. See [WORKAROUNDS.md §26][w-26] for the tested workaround." | Rejected. The reader's answer 6 quotes that first sentence as one they would skim; the current sentence carries the issue and the workaround together. |
| 4 | README: "failed all five runs on each kernel (7.3.9-1 and 6.18.66-2)" | Rejected: round 1 already fixed the ambiguity, without a parenthetical. |
| 5 | WORKAROUNDS 26: "[Test record on bare-metal Qubes OS 4.3.2](...)" | Rejected. The page's sections open their proof the same way, "Proof, from ...: [record](...)" (25.1 to 25.4). |
| 6 | WORKAROUNDS 26: "It updates it unless ..." | Rejected: "it updates it" leaves the reader to resolve two pronouns. |
| 7 | WORKAROUNDS 26: "You're affected if it stops with these three errors:" | Rejected. `breaks dependency` was added after the phone render: the code block scrolls sideways there and hides the phrase. |
| 8 | WORKAROUNDS 26: "Rerun `sudo pacman -Syu` or the Qubes updater." | Accepted. |
| 9 | WORKAROUNDS 26: "The test used a template up to date on 17 December, not a never-updated one." | Accepted. |
| 10 | WORKAROUNDS 26: "This temporary workaround worked on 18 December 2026. ..." | Rejected: it drops the advice "Use this temporarily", which the issue gives too ("Keep this partial upgrade temporary"). |
| 11 | WORKAROUNDS 26: "If the three `breaks dependency` lines return, the R4.3 repository still lacks a fixed `qubes-vm-gui`. Put the line back." | Accepted with "the same dependency errors" for "the three `breaks dependency` lines", which answers the reader's answer 5 on both error formats. |
| 12 | WORKAROUNDS 26: "Removal after a fix was untested: ..." | Rejected: the current sentence says what wasn't tested in plain words. |
| 13 | Coverage page: "because both other providers' safety filters declined or stopped verification" | Rejected, as in round 1 (cut 17): the comma before "because" and "the safety filters of both other providers" read more easily. |
| 14 | Proof pages: "The pull request is" to "PR:" | Rejected: the qubesd-startup page of the same series says "The pull request is [...]", and a full sentence reads better than a label. |

## Reader

| Answer | Point | Outcome |
|---|---|---|
| 1 to 4 | Summary of purpose, impact, changes and limits | Matches the intended reading. |
| 5 | Does the workaround apply to a never-updated template? | Not tested, and section 26 says so. No claim is made for that case. |
| 5 | Is the R4.3 repository described accurately, and does Undo cover both error formats? | The permanent-fix text matches the issue and the listing of 15:33 UTC (no `qubes-vm-gui` newer than 4.3.21-1). Undo now says "the same dependency errors", which covers both formats. |
| 5 | Is the Xfce finding right to sit under `qubes-gui-daemon` in the proof index? | Yes. The window-manager track found it, but the audit notes and the proof put its cause in the GUI daemon's shared user-time window, and the folder name says `qubes-gui-daemon`. The unverified track is a different one: the GUI daemon's own keyboard, pointer and focus routing. No change. |
| 6 | Sentences the reader would skim | The coverage sentences repeat the README's on purpose, because each page stands alone. The two proof-page sentences belong to their lanes' reviewed text. |
| 7 | No "Testing and verification" section | Not applicable to tracker pages; the facts link their test records. |

After the round: 9 files changed, 97 insertions(+), 30 deletions(-)
