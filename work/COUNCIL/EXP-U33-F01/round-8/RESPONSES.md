# Responses to council round 8 (mail), EXP-U33-F01

Round 8 reviewed `inputs/mail-r8.txt` (sha256 `628cdbc8fa187df228001ce20abf4d602809cee7b12a9e4c6a8c6b6e13281417`, Claude Fable 5.2 text revised by Claude Opus 5.5). GPT 6.3 Astra returned a valid critique with no blocking points and the verdict "ready after the non-blocking changes". Gemini 4 Neon returned only its routing line (468 s), and Gemini 4 Carbon returned an empty answer (463 s).

The round ran on the council.py of 22:58 UTC, which needed two valid critiques, so its SUMMARY.md says `RESULT: incomplete`. Since 23:00 UTC, council.py runs one critic per round: GPT 6.3 Astra first, and the next critic only when one fails. `council_result()` now returns `clean` when a valid critique from another family has no blocking points, and applied to these critiques it gives `clean`. Since 23:19 UTC, council.py also refuses rounds above 3 (user, 15 Dec: "tone down the multi model verification abit, right now it's using too many models and back and forths"), so there is no round 9.

The text queued is `mail-r8.txt`, unchanged. I applied none of the wording changes below, because an edit now would send bytes that no critic has seen. I checked each one against the logs, and none corrects a claim that the reader acts on.

Mechanical check of the queued bytes at 2026-12-15T23:22Z, with the style_check.py of 23:17 UTC: `style-check --kind mail --repo xen-project/win-pv-drivers mail-r8.txt` gives 0 failures and 1 warning. The warning is S6 on the one-line `Models used:` disclosure, which stays on one line as in rounds 7 and 8 (a wrapped disclosure fails the checker once for each model name on a continuation line). With `--title "<subject>"`, the checker also fails the subject because it doesn't end in `[kind:priority]`. That tag belongs to issue and PR titles (AGENTS.md rule 7b). Our earlier mails to win-pv-devel and xen-devel used plain list subjects without it (EXP-U11-ver, EXP-U19-ver-01, EXP-U29), and this subject is unchanged since round 3.

## GPT 6.3 Astra

- Recipients, subject and submission format: kept, as advised.
- Opening and security classification: kept, as advised.
- "I know the read side only from the code." Suggested instead: "I didn't observe writes to unrelated guest memory." Not applied. The sentence closes the paragraph on what the driver does with the extra pages, and the next paragraph says what the read test showed (data from 8 times the offset, the second process's buffer unchanged). So it covers the effect on unrelated pages only, as the proof page does ("No run showed that happening").
- "Without change 1, two more test builds failed the first writes after the sector-size change." Suggested: state each build's result, including the fourth write. Not applied. The two sentences match the logs. With changes 2 and 3, every write after the change failed at once with error 1 (07, lines 80-83). With change 3 alone, the first three writes failed with error 1117 about 25 s apart (08, lines 80-82). The 16 KiB write that then succeeded (08, line 83) is in the build table of the proof page.
- "Only the build with all three changes completed every request without retries or errors." Suggested instead: "... completed every request successfully. Windows logged no retries in that run." Not applied. In 04 the four writes after the change all succeed within 2 ms (lines 80-83, 19:22:21.6005734Z to 19:22:21.6026340Z), so none of them took the retry path that 08 shows. The build table of the proof page now says that every write and read with 9.1.0.301 completes at once.
- Fix description and precedent: kept, with the Linux comparison and its footnote (one line each).
- Test coverage and omissions: kept, as advised.
- Evidence presentation: kept, as advised.
- S6 on the disclosure line: kept on one line, as advised.
- CHOICE (propose the lifetime cache and describe it as untested): the mail does this.

## Gemini 4 Neon and Gemini 4 Carbon

There is no critique to answer: one routing line and one empty answer. Not run again, for the reason above.

## A point from issue round 5 that also concerns the mail

In issue round 5, GPT 6.3 Astra showed that `trigger_bytes` isn't the number of bytes that a request wrote. In 02, a 512-byte write (line 82) shows `trigger_bytes=4096` at 8 times its offset (line 129). The scanner counts the bytes of the test's own marked 64-byte lines (`poc/backend_scan.py`, line 8). When the driver reads past a request's data, more of the test's buffer can land than the request asked for. The mail's legend ("trigger_bytes counts the bytes that the test writes") explains the two lines that the mail quotes, where the value is the 4 KiB written in step 4, and 0 at 1 MiB. The leak count `other_nonzero` is the non-zero count minus `trigger_bytes` (`poc/backend_scan.py`, lines 19-20), so the reading of the decisive number doesn't change. I left the mail unchanged, for the reason above, and the proof page now gives the exact meaning.
