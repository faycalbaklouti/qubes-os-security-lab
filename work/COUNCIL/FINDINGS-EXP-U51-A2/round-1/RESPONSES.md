# Round 1 responses (author: Claude Opus 5.5)

Result of the round: clean, 42 cuts applied by the script, reader restated the lead. Because the text changed after the round (the cuts, the reader's points and three flow fixes), round 2 runs on the final text.

## Cuts

`apply_edits` replaces only the first occurrence of a cut. Where the same sentence was on several pages (cuts 19, 20, 38), I applied the cut to every page, so the pages stay consistent.

| # | Cut | Answer |
|---|---|---|
| 1 | test-record sentence of the advisory | accepted as written |
| 2 | Salt formula sentence | accepted as written |
| 3 | "state of both files" | accepted as written |
| 4 | "test record installed five packages" | accepted as written |
| 5 | "With the fix, all 15 checks" | accepted, with one clause added: "and the revert followed by a new setup with `ro`" (check 9 of the test record). The reader's answer 5 asked to tell the passing checks apart from the open revert case. |
| 6 | "To remove what the revert leaves" | accepted, worded "To clean up after the revert, both labs ran these commands. Every ... was then refused:", which keeps what the commands are for |
| 7 | "An earlier pass ... first set of pages" | accepted, together with the sentence before it, which the reader quoted in answer 6 |
| 8 | "This pass took eight pages" | accepted as written |
| 9 | "Where the verifier corrected the first report" | accepted. The Finding 03 heading ("narrowed by the verifier") and the section "Corrections to the first report" still show each correction. |
| 10 | "The submission of finding 01 built its fix" | accepted as written |
| 11 | "These are the main results:" | accepted |
| 12 | "Two claims of the page hold there." | accepted, with "as the page says" added to the next sentence so it still reads as the page's claims |
| 13 | "These are its logs and scripts." | accepted |
| 14 | the excerpt sentence | accepted as written |
| 15 | intro of the record of the checks | accepted in substance, worded "This record covers the Qubes OS documentation pages and forum guides that the audit ran or read without finding a problem, with the logs of the runs." The cut's "These logs cover" would call the README a log. |
| 16 | "The audit wrote six patches for qubes-doc." | accepted. The next sentence starts "All six build", because "Each one" lost its antecedent. |
| 17 | "Each log has the script" | accepted as written |
| 18 | templates lead | accepted as written |
| 19 | patch build sentence | accepted, on all five patch pages |
| 20 | "It was not sent upstream" | accepted, on all five patch pages |
| 21 | "The first attempt shows" | accepted |
| 22 | "Its cleanup used `qvm-pci detach`" | accepted, worded "The first run cleaned up with `qvm-pci detach`, which leaves persistent assignments in place on Qubes OS 4.3, and then started the target qube." This keeps that the detach was the cleanup step. |
| 23 | "13 lines added and 2 removed" | accepted ("updates the section") |
| 24 | "Must keep working: the main flow" | accepted. The next sentence opens "The main flow of the page still works:", so the regression check stays visible. |
| 25 | kernel options lead | accepted in substance, worded "explains how a qube can boot the kernel of its template, and how to set kernel options in dom0". The next sentence now says "For a qube that boots its own kernel", because "such a qube" had lost its referent. |
| 26 | "The rest of the section holds." | accepted |
| 27 | pvgrub lead sentence | partly rejected: a shorter lead stays ("The page on managing qube kernels names a dom0 package that doesn't exist."). Without it, the page opens with a command line, and the style check flags a lead that names code. |
| 28 | "The command is ..., and it fails." | accepted as written |
| 29 | "4 lines added and 6 removed" | accepted ("corrects both sections") |
| 30 | "The wrong command is removed." | accepted |
| 31 | Update tool sentence | accepted as written |
| 32 | recommended command sentence | accepted as written |
| 33 | "So after an update from the command line" | accepted, worded "So after a command-line update, the service qubes keep using ..." so that the subject is clear |
| 34 | highstate lead | accepted, with the top file named in words in the first sentence and its identifier in a second one (the lead must not name code) |
| 35 | "the user's own command undoes" | accepted as written |
| 36 | arkenfox lead | accepted, with "the arkenfox preferences file into an AutoConfig file" in words in the first sentence. The second sentence names `user.js`. |
| 37 | stand-in sentence | accepted as written |
| 38 | "This is a note on a community guide" | accepted, on all three forum pages |
| 39 | Kali lead sentence | accepted (it repeated the title) |
| 40 | Kali first-run sentence | accepted as written |
| 41 | live mode protection sentence | accepted as written |
| 42 | "By reading only." | accepted |

## Reader, answer 5

- Row 04 of the findings table read as if the false claim were the confirmed result. Fixed: "Templates page: it says templates reach only the Fedora repositories, but any server answers through the updates proxy".
- The advisory said the revert removes the qube "and nothing else", while the revert record says it also points qubes back to dom0. Fixed: "point the qubes back to dom0 for their GUI and remove the GUI domain. They leave `50-gui-sys-gui.policy` and the domain's lines in the include files."
- Whether the logs support the 15 passing checks as distinct from the open revert case, and whether environments and untested items agree across pages. Checked: the 15 checks come from the published test record, whose check 9 (revert, then a new setup with `ro`) passes with the fix. The open case, a qube created by hand, is stated in the advisory, the revert record and the notes page. The boot IDs, package versions, KSM state and untested items were compared across the pages and agree. The advisory's fix section now names check 9 (cut 5).

## Reader, answer 6 (sentences it would skip)

| Sentence | Answer |
|---|---|
| "The GUI domain is `sys-gui` or one of its variants." | kept: part of the security grounds (who the attacker controls) |
| "The boundary is the Admin API policy in dom0, which the user restricted in pillar." | kept: security grounds (boundary) |
| "The precondition is the opt-in GUI domain ..." | kept: security grounds (precondition) |
| "The pages come from the Qubes OS documentation at one commit." | deleted; the commit is in the table below it |
| "Its host was overloaded for long stretches." | deleted |
| "The first report covered this change and the revert." | deleted; "Corrections to the first report" covers it |
| "The verifier refuted that part." | deleted; the heading and the next sentences say it |
| "These are not findings, and nothing was sent for them:" | deleted |
| "The excerpt omits two unrelated sections ..." | kept: it discloses that a published log is not complete, which the brief requires for verbatim logs |
| "The IDs in the patch's example are made up." | deleted, with the sentence after it |
| "The `-y` was added only to run without a prompt." | deleted |
| "Nothing new was filed for it." | deleted |
| "It was not sent upstream: it fixes documentation and has no security impact." | kept in the cut's shorter form (cut 20): where each finding went is part of what the brief asks the pages to say |
| "This is a note on a community guide, kept in this tracker." | deleted (cut 38) |
| "KSM was on at the host, and nothing here depends on timing or memory." | kept: the brief requires the KSM state in every setup section |
| "Nothing else was changed." | kept: it states that the logs are verbatim apart from the scrub |
| "Written with AI assistance." | kept: always stays |

## Reader, answer 7

The reader looked for a "Testing and verification" fold. These are tracker pages, not a PR description: their tests are in the body and in the proof folders, so there is no fold. No change.

## Changes after the round, beyond the cuts

Three flow fixes, each listed above (cuts 22, 25 and 33), and one term made consistent: the revert record said "interface qube" where every other page says "GUI domain" (W9). The final text goes to round 2.
