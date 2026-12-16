# FINDINGS-EXP-U58, council round 2: responses

Author: Claude Opus 5.5 (route ai-gateway-anthropic/claude-opus-5-5). Critic for the cut pass and the reader: openai/gpt-6.3-astra. Result: clean, 0 open reader points. The round's input equals the text after round 1 (sha256 679316cf...).

The reader's answer 5 found two statements that went beyond the logs, and a sentence pair that made a search look weaker than it was. I fixed them, so the text changed again, and round 3 runs on the exact text that ships.

## Cuts (24 applied by the script)

| # | Cut | Outcome |
|---|---|---|
| 1 | audit lead: "Tests ran on Qubes OS 4.3 with ..." | rejected: it drops "SecureDrop Workstation", the subject of the audit, from the first sentence |
| 2 | "The audit repeated earlier checks, including ..." | rejected: it drops "of an earlier audit", the scope that round 1's reader asked for |
| 3 | "A second review checked ... Its corrections follow." | rejected: the brief requires the page to say that the verifier's verdict wins, and "Its corrections follow" doesn't |
| 4 | admin call counts | accepted, as "Of the 19 calls that policy allowed ..." |
| 5 | final policy check | accepted as a deletion of the whole bullet: the reader skimmed it, and it corrects no claim. The comparison stays on the live checks page, with its line numbers |
| 6 | "These non-security findings stayed in this tracker." | accepted |
| 7 | "With `USB at .`, the export went into the home folder of `sd-devices`." | accepted |
| 8 | disk check sentence | accepted, keeping "After the three `USB at .` runs" because the one disk check covers all three. This also answers reader point 5.1 |
| 9 | delete "The change was for testing only." | accepted; the name "test change" says it |
| 10 | "Export log line 15 gives the expected SHA-256." | accepted |
| 11 | sync lead: "Inbox code from `main` ran ..." | rejected: it drops "SecureDrop" and puts a code name into the first sentence (D2.1) |
| 12 | item IDs and status codes | accepted |
| 13 | "The message `204` and file `205` came from `gpg --store` ..." | accepted, with the store command of GnuPG named in words so the sentence keeps two code names (W11) |
| 14 | "The gzip header reader stops at 1024 bytes" | accepted |
| 15 | bidirectional text warning | accepted, as "GitHub warns about bidirectional Unicode text on the sync log, because its line 621 contains U+202E." |
| 16 | delete "Two checks of an earlier audit were repeated." | rejected, as in round 1 (cut 27): it scopes the next sentences as another audit's checks |
| 17 | "See the [audit notes][notes] for findings." | accepted, as "for the findings of this audit" |
| 18 | `security-testing` sentence in the active voice | accepted |
| 19 | "The script made 37 calls as root per qube, 111 in all" | accepted |
| 20 | delete "This check repeats one of an earlier audit." (disposable section) | accepted; the heading and the lead say it |
| 21 | "No run found the expected marker in `sd-log` ..." | accepted |
| 22 | viewer lead merged into one sentence | rejected: it removes the plain-words first sentence (D2.1, T1) and puts three code names into one sentence (W11) |
| 23 | "Both returned `NO_LEAK_OF_B` ..." | accepted, and the sentence before it now says where the search looked (reader point 5.2) |
| 24 | split "The log doesn't show where the opened file landed. The script searched a nonexistent path." | rejected: the split cut the link between the missing path and the opened file, and that is what made the reader think the content search used the missing path. Kept one sentence with "because" |

## Reader, answer 5

1. "Does the disk evidence independently establish where each export landed? The installed and reverted runs cite the same disk-check lines." The drive image was created once and reused by all three runs, and the one disk check ran after them. So the same lines show that the folders of the installed and reverted runs never reached the drive. The export log lines in the same rows show those folders in `sd-devices`. The sentence under the table now leads with this (cut 8).
2. "Does the viewer's file search support the claim ...?" and "The results table also says `submission.sd-export` was opened, while the limitations say opening it wasn't covered." Two fixes. The content search ran over the temporary and home folders of each disposable, which the page now says. Only the search for the opened file used the missing path (`/tmp/dispvm-*`), and the page keeps that link. The "Not covered" lines, on the viewer page and in the audit notes, now say that the run sent the file but its log shows neither the file in the disposable nor the export tool starting.
3. "Does the evidence support saying a qube outside SecureDrop reached a new disposable?" No: fixed. The lead of the live checks page now says that policy allowed the call to a new `sd-viewer` disposable. In the audit notes, the "Not covered" line now reads "Whether a disposable started for the qube outside SecureDrop, and what it could do."

## Reader, answer 6 (skimmed sentences)

- The second-review sentence: kept, required by the brief (see cut 3).
- "The live run found no duplicates.": kept. It is a correction the brief requires the page to state, and the sentence after it gives the duplicates.
- "The second review counted 16 calls returning 0.": kept. It is the claim that the next sentence corrects.
- The final-policy sentences: deleted (cut 5).
- "Both were the heads of `main` on 15 December 2026.": kept. It dates the code version, which the workspace rules ask every audit page to state.
- The KSM sentences: kept, required by the workspace rules for every proof.
- The `u58` naming note: kept. It declares names left as they ran in the published raw files.
- The model line and the AI disclosure: kept, as the disclosure rules require.

## Reader, answer 7

These are tracker pages without a "Testing and verification" fold. No change.
