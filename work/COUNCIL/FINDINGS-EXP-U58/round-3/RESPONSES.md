# FINDINGS-EXP-U58, council round 3: responses

Author: Claude Opus 5.5 (route ai-gateway-anthropic/claude-opus-5-5). Critic for the cut pass and the reader: openai/gpt-6.3-astra. Result: clean, 0 open reader points. The round's input equals the delivered Markdown part of `docs.patch` (sha256 2925468c1688289d78e723b581ab2bfae8539c8c2b4c09d76a40693f18ca91be).

This was the last round the council allows (three in all). The text that ships is this round's input, unchanged, so that it is exactly what a clean round judged. No cut was applied, and the points below that would improve the text are recorded as follow-ups in the lane's SUMMARY.md.

## Cuts (39 proposed)

All 39 cuts are wording changes that keep the same facts, apart from the ones listed here. None was applied, because any change would ship text that no clean round judged. These cuts would also have been rejected on their merits:

- "The audit ran on Qubes OS 4.3 with emulated USB drives.": drops SecureDrop Workstation and the hostile server data from the first sentence.
- "The repeated checks ... retain the earlier audit's security assessment.": drops that these are another audit's findings (round 1 reader point 5.4).
- "A second review checked the code and live logs and ran three small checks.": drops "These pages follow it where the two disagree", which the brief requires.
- "Inbox code from `main` ran ...": drops "SecureDrop" and puts a code name into the first sentence (D2.1).
- "`sd-proxy`'s 5 MB request limit", "GnuPG's `--store`", "GnuPG's error output", "the download process's `timeout`", "each disposable's temporary and home folders", "another submission's `secret_b.txt`", "Dom0's default disposable template": possessives on program or code names (W12), and in two cases more code names per sentence (W11).
- Deleting the first sentence of the viewer page: removes its plain-words lead (D2.1, T1), as in rounds 1 and 2.
- "Replace `<DISPOSABLE>` with the disposable's name.": drops the example `disp1290`, which ties the command to the results table.

## Reader, answer 5

1. "Does the disk image log distinguish the missing export from each affected run from the successful export left by the test change? The statement that the drive stayed empty needs that qualification." The export folders carry the time of each run (`060831`, `060920`, `061005`), and the sentence under the results table says that only the test change's folder was on the drive image after the three runs. The lead's "The drive stayed empty" describes the run as installed, before the test change is introduced. Follow-up: say "stayed empty of that export" in the lead.
2. "Does the standalone parser check work from the stated checkout?" The command runs from the proof folder, with a `securedrop-client` checkout inside it. The script takes the path of `cli.py` as its argument, so it works from any folder when that path is given. Follow-up: say which folder to run it from.
3. "Does the claim that an honest server never produces the problematic gzip headers hold for all supported server versions?" The claim rests on SecureDrop `develop` at `69452b5`, which the page links. Older server releases weren't read. Follow-up: scope the sentence to that version.
4. "Can the earlier audit's security assessment be linked directly from the USB and disposable repeats?" Not yet: the earlier audit's write-up isn't in the tracker. The EXP-U37 publishing lane owns it. Follow-up for that lane or the documentation lanes: link the two repeat sections to it once it is published.

## Reader, answer 6 (skimmed sentences)

All kept. They are the corrections the brief requires the page to state (the priority change and the duplicates), the version date of the code, the KSM statement the workspace rules require on every proof, the note that the scripts are kept as they ran, the notes on the `u58` names left in the published raw files, and the model line with the AI disclosure.

## Reader, answer 7

These are tracker pages without a "Testing and verification" fold. No change.
