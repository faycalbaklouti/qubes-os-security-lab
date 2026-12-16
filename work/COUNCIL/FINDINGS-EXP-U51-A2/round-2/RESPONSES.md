# Round 2 responses (author: Claude Opus 5.5)

Result of the round: clean, 62 cuts applied, 3 not found, and the reader restated the lead. The text changed after the round: the cuts, restorations, four clarifications for the reader's questions, and four factual fixes from my own check of claims against the logs. So round 3 runs on the final text.

## Cuts

| # | Cut | Answer |
|---|---|---|
| 1 | "The GUI domain is `sys-gui` or one of its variants." | accepted as written |
| 2 | advisory, "A test ... showed it" | accepted in substance, but "showed" is kept: "A test on Qubes OS 4.3.2 with the stock package showed this: Salt reported success after the change to `ro`, but `sys-gui` created a qube in dom0 and changed a global property." The cut dropped the word for "what was shown" from the security grounds, and the style check then fails the advisory. |
| 3 | pillar key sentence | accepted as written |
| 4 | "Then the lines of both files stay." | accepted |
| 5 | "With the lines left in place, ..." | accepted, opened with "In the tests," and "the global property" kept, because the paragraph had lost its subject's context |
| 6 | "The first lab and the verifier ran the command" | accepted as written |
| 7 | "The state adds the lines ... removes those for the other value." | rejected in its wording "The state keeps only the lines for the permission in pillar": read alone, it says that the fix deletes users' own rules. It now says "With the fix, the state adds the lines for the permission in pillar and removes the ones it wrote for the other permission." (a behaviour change, from the PR's commit message) |
| 8 | "After the update, apply the state once more" | accepted, with "pillar top" and its reason kept: "reapply the state with its pillar top enabled, so that it reads the configured value and removes the stale lines". The reader asked in answer 5 why the pillar top must be enabled. |
| 9 | "This needs the user to give a new qube the old name" | accepted as written |
| 10 | notes lead, "That is the audit's one security finding" | accepted as written |
| 11 | notes lead, the scope sentence | accepted; the section "What was audited" has the scope |
| 12 | "The other pages and guides held, within the limits" | accepted as written |
| 13 | "Each page was run as written where it could be" | accepted as written |
| 14 | "The forum guides came from the guides category" | accepted as written |
| 15 | "The fix for finding 01 was built as RPMs" | accepted as written |
| 16 | notes, the Salt formula sentence | accepted, with the possessives as `of` phrases: "The Salt formula of the GUI domain adds the current permission to the policy in dom0 without removing old entries." (W12: one possessive per sentence) |
| 17 | "The pull request fixes these cases" | accepted as written |
| 18 | finding 02 bullet | accepted as written |
| 19 | finding 06 bullet | accepted as written |
| 20 | Salt cache note | accepted as written |
| 21 | "The first report proposed a change to the documentation." | accepted as written |
| 22 | revert record, opening two sentences | not applied by the script (escaped quotes), so the reader read them; kept. Without them, the page opens with "that name" and "the revert" and no antecedent. |
| 23 | revert record, "The pull request for the advisory's first part doesn't change this." | accepted, with "for the first part" kept, because no PR is named in that paragraph |
| 24 | "The first lab also ran the lowering case" | accepted as written |
| 25 | "The space after the name in the pattern" | accepted as written |
| 26 | verification runs, first sentence | accepted as written |
| 27 | "It confirmed eight findings ..." | accepted as written |
| 28 | "The findings themselves are on the audit notes page." | accepted as written |
| 29 | "The look at another lab's USB qube" | accepted, with the possessives as `of` phrases (W12) |
| 30 | record of the checks, intro | rejected in its wording "These logs cover": the page is a README, not a log, as in round 1 (cut 15). It now says "This record covers the documentation recipes and forum guides that passed the audit's checks, with the logs of the runs." |
| 31 | secondary storage, the failed header write | accepted. The sentence after it was split: "The next run built the header in dom0 and had the qube write it (71-secondary-guest-vg.log):", because the file names had confused the sentence check. |
| 32 | "So on Btrfs, the devices file is the only thing" | accepted as written |
| 33 | "These guides were read on 14 December 2026." | accepted as written |
| 34 | "The five that fix the pages" | accepted as written |
| 35 | templates, "a template has no net qube at all" | accepted. The next sentence now says "Their package managers", to agree with the plural. |
| 36 | templates, what the patch says | accepted as written |
| 37 | USB lead | not applied by the script (escaped quotes), so the reader read the original; kept |
| 38 | "In the test, that device was dom0's own console device" | accepted as written |
| 39 | "The target qube stayed halted" | accepted as written |
| 40 | "On real hardware, the address found inside the qube" | accepted as written |
| 41 | the main flow of the page | accepted, with "The main flow of the page still works:" kept in front. This sentence is the page's regression check, which the proof rules ask for. |
| 42 | kernel options lead | accepted |
| 43 | "For a qube that boots its own kernel" | accepted, with "kernel" kept in "kernel command line" for precision |
| 44 | kernel arms 2 and 2b | accepted, with "were set-up mistakes" kept, so that no reader counts them as tests of the patch |
| 45 | "Then they show how to add an option" | accepted as written |
| 46 | pvgrub lead sentence | rejected, as in round 1 (cut 27): without it the page opens with a command line, and the style check warns about a lead that names code |
| 47 | "Its notes for PV mode also name the PVH boot loader." | accepted; the title and the quoted notes show it |
| 48 | "The repository metadata of Qubes OS 4.3 and Fedora 41 agrees" | accepted as written |
| 49 | update page lead | not applied by the script (escaped quotes), so the reader read the original; kept |
| 50 | "So after a command-line update" | accepted as written |
| 51 | "Each arm records the Xen domain ID" | accepted as written |
| 52 | "The patch below recommends plain `--restart`" | accepted |
| 53 | highstate lead with the top file's name | rejected: it puts a code name into the first sentence, which round 1 had moved out for the lead rule |
| 54 | "That is wrong." | accepted; the bold label says it |
| 55 | "The source for the corrected precondition is" | accepted as written |
| 56 | "The arkenfox file, a `user.js`" | accepted as written |
| 57 | "The point is the trust the guide adds" | accepted, worded "can run code in Firefox", because "run Firefox code" reads as running Firefox's own code |
| 58 | "The test used a stand-in." | accepted |
| 59 | Kali, "The same key fetched from another keyserver" | accepted as written |
| 60 | Kali, "The risk is what a reader does next" | accepted as written |
| 61 | "The verifier repeated every step" | accepted as written |
| 62 | live mode, "The guide's own text and its script show" | accepted as written |
| 63 | live mode, storage and read-only mount | accepted as written |
| 64 | "The only assumption is the one the sentence makes" | accepted |
| 65 | live mode, what the live modes do keep | accepted. The next sentence now says "The live modes don't stop ...", because "They" then pointed at the qubes of the `varlibqubes` pool. |

## Reader, answer 5

- Does the Salt fix cover every transition, and why must the pillar top be enabled? The test record's 15 checks cover `rwx` to `ro`, the key removed, `ro` back to `rwx`, another value, the pillar top disabled and the revert with a new setup. The fix section now gives the reason for enabling the pillar top (cut 8).
- Is a separate upstream report planned for the revert case? The advisory says "This part has not been sent upstream." Whether to send it is a judge's decision, and SUMMARY.md lists it as a follow-up. No change.
- Do the scripts, logs and patches exist at the paths? Yes: they are in the full `docs.patch` (82 new files). The council saw only its Markdown part, and `render_md.py --check` found no broken link on any page.
- Does the kernel evidence show that AppArmor was lost, or only that the options were absent? Only that the options were absent from the kernel command line. The kernel options record now says so: "loses those kernel options when following this section. The test checked the kernel command line, not whether AppArmor was active afterwards."
- Does the Firefox test show the privilege level, or only that JavaScript ran? The statement created the file through `nsIFile`, an internal interface that the sandboxed AutoConfig of regular releases doesn't offer (bug 1455601, comment 0 lists that API). The arkenfox record now says this in one clause.
- Can the Kali correction and the case of two identical USB controllers be verified? The Kali record already says "These steps were not run in a template." The USB record's "Not tested" list now includes two controllers with the same ID.

## Reader, answer 6

Every quoted sentence is kept. Each one holds a fact that the brief requires on these pages, or the reader quoted a heading or list intro:

- KSM state and scrub statements: the brief requires both in every setup section.
- The patch build sentence and "It stayed in the tracker ...": whether the patch is valid, and where the finding went.
- The guides' read date, rank and last-edit date: the version of the source.
- The scope sentences of the notes page: what was audited.
- The excerpt sentence: it discloses that a published log is not complete.
- "Except for two logs ...": it introduces the two exceptions named after it.
- "The rest of the labs:": it introduces the version list.
- The disclosure lines.

## Reader, answer 7

Tracker pages have no "Testing and verification" fold: the tests are in the body and in the proof folders. No change.

## Factual fixes from checking the claims against the logs

These came from my own check, not from the council:

- The revert cleanup blocks in the advisory and the revert record listed `/usr/share/xsessions/sys-gui.desktop`. The first lab's arm R2 didn't remove that file, only the verifier's did. The blocks now list what both labs removed.
- USB incident: the sessions closed between 2200.35 s and 2201.01 s, so "In the same second" became "Within a second".
- USB incident: the failed start, the device held by pciback and the recovery come from the finder's notes and unpublished screenshots, not from a published log. The record now says so.
- Bind-dirs: "nothing was created under `/rw/bind-dirs`" claimed more than the log shows. It now says "no copy of it existed under `/rw/bind-dirs`".

Whitespace left by deletions was cleaned up outside code blocks; verbatim log lines in code blocks were not touched.
