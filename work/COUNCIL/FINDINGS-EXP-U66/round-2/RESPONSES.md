# Council FINDINGS-EXP-U66, round 2: responses (author: Claude Opus 5.5)

Round 2 was clean (31 cuts by GPT 6.3 Astra, reader GPT 6.3 Astra restated the lead). The cut text was taken as the final text with the outcomes below. Besides the cuts, three corrections narrow claims to the logs: one is an error of this lane found while checking cut 10, two are reader points.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | DELETE "Like any newly installed template, this one is meant to be updated after the install." | Rejected again, restored: the maintainer's framing that the brief requires, part of the precondition. |
| 2 | REPLACE the dom0 default-settings sentence | Accepted for the ending ("so dom0 never records pending updates"), applied to the advisory and the notes lead alike; the cut's two possessives (W12) were not taken. |
| 3, 5, 6 | advisory sentences "The tester guide leaves the template ...", "Of 66 files ...", "A different hash ..." | Rejected: older text from earlier lanes, outside this change. |
| 4 | DELETE "Drop 2 was booted but not updated." | Accepted: the "Shown in drop 2" row says that its update service was not run. |
| 7 | REPLACE the paragraph after the findings table | Accepted as a deletion: the reader would skip the cut's replacement too, and the table says where each finding went. |
| 8 | REPLACE "Where the two runs disagree ..." | Accepted as cut; the reader would skip it, but the brief requires the page to say that the second run's verdict wins. |
| 9 | REPLACE the 54-files bullet | Accepted as cut. |
| 10 | REPLACE the `doas` bullet | Replaced by a correction: the first run's summary listed five refused checks and never claimed the sixth call (`qubes.GetDate`, allowed by the rule set) was refused, so the bullet misattributed a claim. It was removed, and the lead now says "three more claims". The live-checks page explains the sixth call. |
| 11, 12 | clean-checks intro; update widget item | Accepted (12 kept as a list item). |
| 13, 14 | drop 1 notes table sentence; "53 files of that package ..." | Rejected: older text, outside this change. |
| 15 to 19 | hygiene, SSH, update-check and USB pages | Accepted as cut. |
| 20 | REPLACE the `doas` sentence in the live-checks lead | Accepted with the subject corrected: the wrappers refused the bad targets, not `doas` itself, so "Every bad command and target that was tried was refused." |
| 21 to 26 | live-checks page | Accepted; after 26 the Not covered item reads "Drop 1. It has the same sound and USB source, ...". 22 kept a referent: "See the audit notes for the findings." |
| 27 | REPLACE the lead of the URL page | Rejected, as in round 1: it puts the command name into the first sentence (style-check lead warning, D2.1, T1). |
| 28 to 31 | URL and updates proxy pages | Accepted; 30 keeps "these changes" so the sentence before the list has a referent. |

## Reader

- Answer 5, the advisory title "nothing prompts the template's first update": kept. The lead gives each part at its tier: the tester guide (read), the update check not starting and dom0 recording no pending updates (observed in both drops), and the update tools (read in the dom0 code, with a sentence that it was not checked on screen).
- Answer 5, 17 versus 35: the linked proof page section explains it, with its own note that the reason was read in the image's `syspatch` script.
- Answer 5, "the install changed nothing in dom0 beyond the new template": narrowed to what the logs show, "left the RPM key ring and package repositories of dom0 unchanged" (the first run's file list also shows unrelated desktop files touched during the run).
- Answer 5, the USB race "unchanged" from two functions: narrowed to "By the unchanged source and these two functions, ...", with "The timeout handler was not disassembled again."
- Answer 5, links and cited lines: `render_md.py --check` reports 0 errors (links and anchors) on all eleven pages, and the cited line numbers were checked against the published logs.
- Answer 6: deleted "The updates proxy is new in drop 2." (cut 7). Kept, each on its own page because each page is read on its own: the second-run rule (required by the brief), the log-preparation sentences and the cut-log notes (the publication rule requires saying how a published log was changed or cut), "Qube names in the logs are role names.", the KSM sentences with their timing statement (AGENTS.md requires the KSM state on every proof page, and the style check fails a KSM mention without one), and the model lines and AI disclosure (required).
- Answer 7: tracker pages have no "Testing and verification" fold. The advisory says that the drop 2 update was offered and not installed.
