# Council DOCS-ADV-02-3-A2, round 2: responses

Round 2 (prose, on the combined `docs.patch` after the round-1 changes) was clean: the reader restated the change. The cut critic and the reader were `openai/gpt-6.3-astra`. The author is `anthropic/claude-opus-5-5`. The same rule as in round 1 applied: no cut may remove the statement that a page is not a security vulnerability under the Qubes OS threat model and why it is still worth fixing, or a first sentence that says what breaks.

## Cuts

| # | Cut, by its opening words | Decision |
|---|---|---|
| 1 | README, "They describe crashes and other denial of service ..." | Not taken. The replacement joins the list with semicolons, which the style rules ask to avoid. |
| 2 | README, "That folder needs a default or very common setup ..." | Taken with wording ("It requires ..."), keeping "a live before-and-after run" and "both review models". |
| 3 | README, "Some of these problems need an opt-in feature, such as" | Taken. |
| 4 | README, "The bulletins section has the details." | Taken ("See the bulletin details."). |
| 5 | README, "Ratings apply to the users of that software, and the ranking rule is the same as above." | Not taken. The reader marked the replacement, "The same ranking rule applies.", as skippable. |
| 6 | README, "All 87 reports in this folder on 18 December 2026 ..." | Taken in part ("as of 18 December 2026"), keeping "the software the bug is in". |
| 7 | README, intro of "Newer patches for older reports" | Not taken. The reader marked the replacement, "Other reports still have their latest patch.", as skippable. |
| 8 | README, "They cover the 56 reports this folder had then." | Not taken. "The original 56 reports" is vague: the folder didn't start with 56. |
| 9 | 46, first sentence | Taken with wording: "A compromised HVM qube can crash its own QEMU device model, or read and write outside buffers inside it." ("its buffers" would be ambiguous.) |
| 10 | 46, "The device model runs in a small stubdomain of its own, and ..." | Taken (two sentences). |
| 11 | 47, "Every review of the fix passed it, all of them lab-assisted, and ..." | Taken in part: split into two sentences. "Every lab-assisted review" would change the meaning, so "all of them lab-assisted" stays. |
| 12 | 47, "these earlier statements of this page about it were withdrawn" | Taken with wording: "these earlier claims of the page were withdrawn". |
| 13 | 48, first sentence | Taken with wording, keeping "to another qube": "A qube that serves a disk or a USB device to another qube can crash the receiving qube's kernel." |
| 14 | 48, "Both reviews are complete, and both are ..." | Taken. |
| 15 | 48, review IDs and table order | Taken. |
| 16 | 49, "After you tighten a disposable template, ..." | Taken. |
| 17 | 50, "They are other bugs in the same repositories, ..." | Taken. |
| 18 | 50, "Applying both fails." | Taken: the sentence before says the two sets don't combine. |
| 19 | 51, "If you use Whonix, check the status directory ..." | Taken. |
| 20 | 51, "The upstream line of this page used to list" | Taken ("This page previously listed"). |
| 21 | 52, "There is no separate workaround: the fixes need updated packages." | Not taken. "Update the packages" would say that fixed packages are out, and they aren't. |
| 22 | 53, placement sentence on community templates | Taken. |
| 23 | 54, "If you use one of these packages, ..." | Taken. |
| 24 | 55, placement sentence on Wyng | Taken with wording: "The page is here because Qubes OS doesn't ship Wyng, a third-party project, and issues no bulletins for it." |
| 25 | 55, "Two statements of this page are narrower now." | Taken ("Two claims have been narrowed."), which keeps the meaning that round 1 worried about. |
| 26 | "A separate check asked whether any of these bugs gives control of the instruction pointer. None does:" | Taken. |
| 27 | "They change no file modes (0 mode changes across all 58 changed files)" | Taken ("They preserve file modes across all 58 changed files"). |
| 28 | 56, "Later, from 12 to 16 December 2026, ..." | Taken. |
| 29 | 57, first sentence | Taken. |
| 30 | "The container test scripts depend on container images ..." | Taken with wording: "The test scripts won't run unchanged elsewhere: only the lab host has the container images and cached upstream tarballs they need." |
| 31 | 58, placement sentence | Taken. |
| 32 | 59, "There is no pull request from this audit, ..." | Taken. |
| 33 | 60, "The harness numbers above are the evidence." | Taken. |
| 34 | 61, "That exhaustion was calculated from the limit and never run live." | Taken. |
| 35 | 62, "After this report was first written, many items were run ..." | Taken with wording: "Many items were later run in their real environment, each linked in its section." ("Later tests ran in the actual environments" would say every item.) |
| 36 | 62, "Some of these projects appeared in earlier reports in this folder." | Taken: the heading says it. |
| 37 | 63, "If you use `qvm-create-windows-qube`, verify the tip ..." | Taken. |
| 38 | 63, placement sentence | Taken. |
| 39 | 64, "These are community projects, not Qubes OS itself, ..." | Taken. |
| 40 | 65, "The installer bug is on Windows hosts, outside Qubes." | Not taken. It is the one reason the placement paragraph gives for the installer item. |

## Reader, answer 5

- 49: fixed. The placement paragraph now opens with "Apart from the one Whonix item described next, these are not security vulnerabilities under the Qubes OS threat model as shown."
- README, index row 61: fixed. It now says the grant-page exhaustion is "a result calculated from the limit and not run live", as page 61 says.
- README, index row 34: fixed. The three other `onion-grater` profiles are "covered by 49-MEDIUM, whose fix is still an open pull request upstream".

## Reader, answer 6

- "It is still worth fixing." (46) and "They are still worth fixing: ..." (65) stay: they are the required statements.
- "The other fixes are robustness and hardening." (56) stays: it tells the reader that the remaining fixes aren't security bugs, just before the paragraph with the security grounds.
- "The same ranking rule applies." and "Other reports still have their latest patch." are the critic's replacements, which were not taken.

## Reader, answer 7

As in round 1: tracker advisories have no "Testing and verification" fold; "How it was shown" is their evidence section.

Round 3 runs on the revised text.
