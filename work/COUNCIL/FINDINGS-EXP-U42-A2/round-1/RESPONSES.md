# Responses to council FINDINGS-EXP-U42-A2, round 1 (prose)

Round 1 ran the cut pass and the reader test with `openai/gpt-6.3-astra`: 21 cuts, all deletions, all found; the reader restated what the pages are about, so `RESULT: clean`. The author (anthropic/claude-opus-5-5) took the cut text as the text, page by page (each cut landed in the page where the council's cut text has it, checked by comparing every section), and then made the changes below. Round 2 runs on the result.

## Cuts

20 kept, and one (13) restored in merged form. Where a cut left a pronoun without its noun or a fact without its source, the sentence next to it was adjusted:

1. "Users can check for the first new bug today." Kept; the next sentence still points to the one-line check.
2. "verified the audit. It". Kept: "A second, independent pass confirmed all six findings and changed no verdict." The three sentences after it still say what the verifier did and didn't repeat.
3. "The script has three faults." Kept, and "It names a GRUB module" became "The script names a GRUB module", so the first sentence of that section has its subject.
4. "No PR for it was sent upstream." Kept; the findings table says "already in this tracker, no PR sent".
5. ", and the verifier was asked to weigh the two". Kept.
6. "The working notes of the audit made these claims. These pages don't:" Kept, and the table header now names the source: "Claim in the working notes of the audit".
7. "The option matters in two cases." Kept.
8. ", and the second one wins". Kept; the numbered list and the timestamps show the order.
9. "The installed ESP shows that order." Kept.
10. "The stub stays that way." Kept, and "rewrites it" became "rewrites the stub", because the noun is in the paragraph before.
11. The first sentence of the GRUB entry page, which repeated the title. Kept, and the next sentence now says what the script adds: "a GRUB entry for that image".
12. ", so a default install isn't affected". Kept; "isn't part of a default install" says it.
13. "The rest is on the screen." Restored in merged form, "The screen shows the rest: dom0 asks ...". It is the one place that tells a reader checking the logs that the serial log of run 16B stops early and that the passphrase prompt and the emergency shell come from the screenshots. Evidence sources stay distinct on these pages (lane rules).
14. ", as said above". Kept.
15. ", so the `bootx64.efi` it writes has 0 bytes". Kept; the first sentence and the Result table say it.
16. "This tracker already had this bug." Kept; the next sentence names advisory 53.
17. "A section with the flags cleared skips the checks." Kept; the sentence before says the checks run only for sections with those flags.
18. ", in both builds". Kept; the section's first sentence says stock and prototype agree.
19. "The steps:" Kept.
20. ", as it should". Kept.
21. "So this run did not boot the default entry itself." Kept; the sentence before says the script moved to another entry, and "Not covered" lists the default entry.

## Reader, answer 6 (sentences the reader would skim)

Deleted: "`bug:low` is the tag an issue title would carry (title-suffix.md)." and "Each page says what was not tested." Shortened: "The evidence comes in four kinds:" (without "and each page says which one it uses"). Merged: the three sentences on the empty line and the 144 bytes of the stub are now two. They stay because they are the evidence that the installer wrote the stub: the package script drops that newline, the installer code keeps it, and the file size matches the installer's output.

Kept, each because it holds a fact the page must carry:

- The two scope sentences of the audit lead: they say what was audited and define "ESP", which the findings table uses.
- "KSM was on at the KVM host." and "Nothing here depends on timing or memory (accounting)." Every proof states the KSM state, and the style check fails a KSM mention without the timing and memory statement.
- "Lab host names and directories are replaced in the logs." and "Markers that start with `U42` are this audit's test strings." They tell a reader which strings in the raw logs are not verbatim output of the software.
- "It was written to test the finding." and "It was not reviewed or sent anywhere." They keep a prototype patch from being read as a tested fix (evidence tiers).
- "The helper scripts are in the install folder." Needed to reproduce the runs.

## Reader, answer 5 (what to check before merging)

- The lead said none of the six "is a security issue". Fixed: "None of them was shown to be a security issue under the Qubes threat model.", and "No security impact was shown for them" in the paragraph on where they went. The finding-1 section keeps the conditions under which it would be judged again.
- The command that adds `--root-dev-only` came before the warning about the missing NULL-pointer fix. Fixed: the warning now comes before the command.
- "A second, independent pass confirmed all six findings": the three sentences that follow it say that the verifier didn't repeat the boots and reran two of the seven `pecheck` cases. Kept as is; "confirmed" is the verifier's own verdict for all six.

## Reader, answer 7

The pages are proof records in our own tracker, not a PR: the testing details are the content, and there is no "Testing and verification" fold by design. No change.

## Diff size

Markdown only, against the base: 16 files, 1,198 insertions and 1 deletion before this round; after it, see round 2's `RESPONSES.md`.
