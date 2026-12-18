# DOCS-REFRESH-20261218-1513, round 1: responses

Critic: GPT 6.3 Astra (cut and reader), RESULT clean with 0 open reader points. Author: Claude Opus 5.5. Round 1 also served as the plan review: PLAN.md was its context, and the reader's summary (answers 1 to 4) matches the plan's choice B.

`git diff --shortstat` before the round: 9 files changed, 97 insertions(+), 30 deletions(-). After: see the end of this file.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | README: split "In the window managers and the dom0 tools, which a second model family checked, ..." into two sentences | Accepted. The paragraph's first verb is now "asked", so "checked" doesn't open three sentences in a row. |
| 2 | README: "No second model family checked the GUI daemon or Xorg findings, so the page omits details and claims no impact." | Accepted with "lists them without details" kept: the page does list the five findings, by ID, tag and evidence tier. |
| 3 | README: one sentence "Since 18 December, pacman and the Qubes updater stop ... because ..." | Accepted, with a comma before "because"; 30 words. |
| 4 | README: "the regression test marmarek requested on" | Accepted. |
| 5 | README: "failed all five runs on each kernel (7.3.9-1 and 6.18.66-2)" | Accepted in substance: "failed in all five runs on each of the kernels 7.3.9-1 and 6.18.66-2, and passed in all five with the fix". The cut fixed a real ambiguity (five runs in total or per kernel); the proof table has 5 runs per kernel. |
| 6 | WORKAROUNDS 26: "Both pacman and the Qubes updater stop before installing anything in the community Arch Linux template." | Accepted. |
| 7 | WORKAROUNDS 26: "The template still works." | Accepted: "it gets no updates" repeated the first sentence. |
| 8 | WORKAROUNDS 26: "Run this in the Arch Linux template. It updates the template unless the dependency check fails:" | Accepted. It still tells the reader, as the page requires, that this check changes the system when they aren't affected. |
| 9 | WORKAROUNDS 26: "A template never updated since installation prints three ..." | Accepted. |
| 10 | WORKAROUNDS 26: "If you hold only the two server packages, pacman stops with ..." | Accepted. The `IgnorePkg` line above it names the three packages. |
| 11 | WORKAROUNDS 26: "The test used a template current on 17 December." | Accepted with "up to date" instead of "current", which a reader of this page could take for the `current` repository. The reader's answer 5 added "not one that was never updated". |
| 12 | WORKAROUNDS 26: "Held packages stay at their installed versions (21.1.26-1 and 1.5.0-1 in the test) and get no fixes." | Accepted. |
| 13 | WORKAROUNDS 26: "Use this temporarily. It worked on 18 December 2026, but later Arch updates may require the new X server." | Accepted. |
| 14 | WORKAROUNDS 26: "Undo was untested: ..." | Replaced by the rewritten Undo step (reader answer 5). |
| 15 | WORKAROUNDS 26: "Open PR [qubes-gui-agent-linux#282](...) targets `main`." | Accepted in the page's own form: "PR [...] is open and targets `main`.", as in 25.1 and 25.4. |
| 16 | Coverage page: the same split as cut 1 | Accepted. |
| 17 | Coverage page: "The GUI daemon and Xorg still lack that check because both other providers' safety filters declined or stopped verification." | Accepted with "tracks" kept (the tracks lack the check, not the programs) and the comma before "because". |
| 18 | Proof pages: delete "This page holds the measurements, the change and its tests." | Rejected. The sentence was written and reviewed by the lanes that own those pages; this refresh only adds the pull request link to the same line. |
| 19 | Integration-test page: "The new qubes-core-admin integration test" | Rejected, for the same reason: earlier reviewed text outside this refresh. |
| 20 | Integration-test page: "The repository's runner ran the test from the branch-built RPM." | Rejected, for the same reason. |
| 21 | Integration-test page: "[QubesOS/qubes-core-admin#1048](...) adds it." | Accepted for the added sentence. The sentence before it, "The maintainer asked on that PR for a test in the repository.", stays as its lane wrote it. |
| 22 | Proof index: delete " (QubesOS/qubes-issues#2055)" from the title | Accepted: the first column now names that issue. |

## Reader

| Answer | Point | Outcome |
|---|---|---|
| 1 to 4 | Summary of purpose, impact, changes and limits | Matches the intended reading; nothing to change. |
| 5 | Was the workaround tested on a template never updated since installation? | No. Section 26 now says so: "The test used a template that was up to date on 17 December, not one that was never updated." |
| 5 | How can users tell when a compatible build is in the repository? | The Undo step now tells them: remove the line and run `sudo pacman -Syu`; if the three `breaks dependency` lines come back, no fixed package is there yet, so put the line back. That failing case is the tested one (pacman installs nothing). The step also says that removing the line once a fixed package is out wasn't tested. |
| 5 | Do the new links resolve? | Yes: `render_md.py --check` reports no broken link or anchor in any changed file, and the push gate's link check passes. |
| 5 | What does "Item 06 (c)" refer to now that the row no longer names its audit? | The row's title now says "Item 06 (c) of the six Qubes OS behaviour checks", which is the title of its sibling row. |
| 6 | Sentences the reader would skim | The two split sentences recur on the coverage page by design: each page stands alone for its readers. The proof-page sentence and the model lines are other lanes' reviewed text or required disclosure, and stay. |
| 7 | No "Testing and verification" section | Not applicable: these are tracker pages, not a pull request. Each fact links its test record. |

After the round: 9 files changed, 97 insertions(+), 30 deletions(-)
