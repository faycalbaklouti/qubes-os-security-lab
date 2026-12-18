# Council DOCS-ADV-02-3-A2, round 1: responses

Round 1 (prose, on the combined `docs.patch`) was clean: the reader restated what the change is about. The cut critic and the reader were `openai/gpt-6.3-astra`. The author is `anthropic/claude-opus-5-5`.

How the cuts were judged: the lane brief requires every page to say plainly in its first lines that it is not a security vulnerability under the Qubes OS threat model and why it is still worth fixing, and the description skill requires the first sentence to state what breaks. Cuts that removed either were not taken. All other cuts were taken, as given or with a small wording change where the critic's text changed a fact.

## Cuts

| # | Where | Decision |
|---|---|---|
| 1 | README lead, "not security vulnerabilities under the Qubes OS threat model" | Kept. The brief asks for this statement; "fall outside the threat model" is vaguer. |
| 2 | README lead, "They are still worth fixing: ..." | Kept. It is the required statement of why the reports are still worth fixing. |
| 3 | README lead, "miss the bar of folder `01`" | Kept. The replacement puts a possessive on a link, and the original is as short. |
| 4 | README, "Two bulletins fix bugs that reports here describe" | Kept. "Bugs reported here" would credit this audit with XSA-537 and XSA-538, which the Xen Project found. |
| 5 | README, "For a first look, start with ..." | Taken. |
| 6 | README, ranking rule of the first table | Taken. |
| 7 | README, intro of the second table | Taken with wording: the critic's "with the same ranking" garbled the rule. Now "These need software or settings that Qubes OS doesn't install by default. Ratings apply to the users of that software, and the ranking rule is the same as above." |
| 8 | README, intro of the index | Taken with wording: "All 87 reports in this folder on 18 December 2026, grouped by the software the bug is in." |
| 9 | README, "Rows of the ranked reports above are short." | Taken. |
| 10 | README bulletins section, first sentence | Taken. The next paragraph's "Two more" became "Two other bulletins", so it no longer refers to the deleted count. |
| 11 | README bulletins section, folder-01 criteria repeated | Taken. |
| 12 | README, intro of "Newer patches for older reports" | Taken with wording: "each report links its latest patch" changed the fact. Now "The table names newer patches, checked with strict `git am`, that replace older ones in `patches/`. For the other reports, their own patch is still the newest." |
| 13 | 46, "It is still worth fixing." | Kept. Required statement; the reasons follow it. |
| 14 | 47, first sentence | Kept. It states what breaks (every qube window disappears); the replacement drops the effect. |
| 15 | 47, "It is still worth fixing as a reliability bug: ..." | Kept. Required statement. |
| 16 | 47, moved-issue note | Taken with wording: "The title-bar issue formerly on this page moved to". |
| 17 | 47, "This page keeps its address so that existing links still work." | Kept. "The address" loses whose address; the reader also marked the replacement as skippable. |
| 18 | 48, first sentence | Kept. It states what breaks and for whom; the title alone is not the lead. |
| 19 | 50, USB helper sentence | Taken: split into two sentences with the original words. |
| 20 | 50, "and the standard detach command isn't affected" | Taken. The lead already says that the one-argument `qvm-usb detach` is unaffected. |
| 21 | 50, "Each item has its own evidence, described above:" | Taken with wording: "The items were shown with unit tests ...". |
| 22 | 51, title | Taken: the package list is in the page. |
| 23 | 51, "None crosses a boundary between qubes." | Taken on 51. On 52 the same sentence stays, because there it is the one statement that covers the optional-package items too. |
| 24 | 53, intro of "How it was shown" | Taken. |
| 25 | 54, intro of the withdrawn claims | Taken with wording: "Reviewers refuted these claims of the first round, which are withdrawn:". |
| 26 | 55, "Two statements of this page are narrower now." | Kept. "Need qualification" would say they are still wrong; they were already narrowed. |
| 27 | 56, sentence on the audit's and the reviewers' evidence | Taken. |
| 28 | 56, "The kinds of evidence were:" | Kept. Without it the list would follow a sentence about logs and traces and read as a list of traces. |
| 29 | 57, placement sentence | Taken. |
| 30 | 59, placement sentence | Taken with wording: "Heads is outside Qubes OS, so it gets no Qubes security bulletin, and its page belongs in this folder." |
| 31 | 61, pointer to Corrections | Taken with wording: "[Corrections](#corrections) lists the claims of the first audit pass that review refuted or downgraded." |
| 32 | 62, placement sentence | Taken. |
| 33 | 62, pointer to the corrections | Taken with wording: "The last section lists the first-pass claims that didn't survive review." ("Refuted" alone would drop the downgraded ones.) |
| 34 | 63, re-check instruction | Taken. |
| 35 | 65, "They are still worth fixing, because ..." | Partly taken: the required statement stays, shortened to "They are still worth fixing: each is code that trusts input it shouldn't, in tools people use around Qubes." |

## Reader, answer 5

- 48: fixed. The lead now says that a third fix, `0013`, was tested on bare metal with a test module.
- 49: fixed. The status row and "What wasn't tested live" now include the live `onion-grater` test on bare-metal Qubes-Whonix 18, with its proof link.
- README, split-gpg2 row: fixed. It now says the attack also works when a user approves a decryption prompt, and the advice adds checking which key a decryption request names before approving it, as page 58 says.

## Reader, answer 6

- "The address stays the same for existing links.", "This reliability bug has a small fix." and "These tools trust input they shouldn't." are the critic's replacements, which were not taken.
- "They are still worth fixing, because each is a kernel bug on a path that another qube feeds." (48) and "They are still worth fixing, because people install these packages to prevent exactly this kind of leak." (54) stay: they are the statements of why each page is still worth fixing that the brief requires.
- "The table above is sorted by importance instead." (48, review fold) was merged into the sentence before it, because it says that the table order differs from the numbering of the review files.
- "That work is in the published files (round 2 PASS)." (49, review fold) now reads "That work went into the published files, and round 2 passed.", because it holds the round-2 result.

## Reader, answer 7

These are tracker advisories, not pull request descriptions, so they have no "Testing and verification" fold. "How it was shown" is their evidence section in the tracker's layout.

Round 2 runs on the revised text.
