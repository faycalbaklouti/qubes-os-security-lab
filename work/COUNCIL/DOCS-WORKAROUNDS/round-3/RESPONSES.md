# Round 3 (prose): answers to every point, re-derived on 15 December 2026

Artifacts answered here: the round 3 critiques of `docs.patch` (rewrite of `advisories/WORKAROUNDS.md`) and of the proof record `proofs/faycalbaklouti__qubes-os-security-lab__workarounds-undo-steps/README.md`.

Why this file was written again. The first answers (now `RESPONSES-opus-span-20261215T0357.md`) and the page changes behind them were written by Claude Opus 5.5 between 03:09 and 04:02 UTC, after Claude Fable 5.2 had become unreachable and omo's availability chain switched models. The orchestrator asked for that span to be redone. The page and the record were reset to their pre-03:09 text, and every change below was derived again from the critiques, the logs and the sources. Claude Fable 5.1 drafted part of it in a separate copy (09:46 to 10:08 UTC). Claude Opus 5.5, which the writer gate picked under the user's rule of 15 December (Fable 5.1, else Opus 5.5, while Fable 5.2 access is constrained), wrote the changes that are on the page now (10:08 to 10:43 UTC and from 10:57 UTC). Nine lines of the page are identical to lines of the Fable 5.1 draft; all are date updates or edits that a critic spelled out word for word.

Critics with a valid answer in this round: GPT 6.3 Astra (9 blocking), Gemini 4 Neon (4 blocking), and a critic configured as Claude Fable 5.2 that ran on Claude Opus 5.5 (2 blocking). That third critique comes from the author's own model, so the independent critiques of this round are those of GPT and Gemini. It is answered like the others.

Diff size against the base: `1666 insertions(+), 489 deletions(-)` for the pre-03:09 page, `1694 insertions(+), 492 deletions(-)` now. The added lines are restore steps the critics asked for (sections 2, 4, 18.2, 23.2, 24.2, 24.5), the Verify part of 24.5, the order notes of 8 and 21.2, the Windows and Wyng status sentences and the XSA-547 kernel versions.

Outcomes used: fixed in the text that owns it, or rejected with the reason. No point needed a new test. Every original command block is unchanged (`check.py`: 0 of 85 missing or changed, 0 moved to another top-level section, 0 link targets dropped, 0 unresolved inbound or in-page anchors).

## First try of this round (14 December, 23:04 UTC, cut off)

Only GPT answered (ship, three notes); its files are in `cut-off-attempt-20261214/`.

1. "A part is left out where it doesn't apply" adds little. Fixed: the opening paragraph now says "Each section has only the parts that apply to it, in this order: Am I affected?, Workaround, Verify, Undo and Permanent fix."
2. "14 prints" is awkward. Rejected: the text doesn't exist in the page or the record (`grep -c '14 prints'` gives 0 on both).
3. Link `50-vpn-fail-closed` directly. Rejected: 21.2 links the file in its first sentence. The other mentions are paths inside commands and anchors.

## GPT 6.3 Astra

Blocking

1. Section 4 loses the original rules. Fixed. The Workaround asks to save what `qvm-firewall <named-dispvm> list` prints before Example A. The Undo says that Example B needs no undo. After Example A, `reset` gives back a saved list that showed only the default rule. Other saved rules are added again one at a time in their saved order, after the `drop` rule, which keeps the qube offline meanwhile. Then rule 0 is removed and the list is compared with the saved one. That case is marked as not tested.
2. Sections 2 and 18.2 remove a value instead of restoring it. Fixed in the text around the original blocks, which stay byte for byte. Section 2 asks to write down what `qvm-features <qube> gui-override-redirect` prints. Section 18.2 asks to keep the output of its check, which also prints the global default. Both Undo parts set a printed value again and unset only a value that was not set. 18.2 gives the exact command for the global default again, `qvm-features --unset dom0 gui-default-override-redirect`. Its Verify part says what the first command prints for the global form. The test sentences say that setting an earlier value again was not tested.
3. Two instructions put the exception after the action. Fixed. In 10.2 the package-update case comes before the copy command. 24.4 starts with "The script below has no undo. If you want a way back, clone the template in dom0 first."
4. Section 23.2 can't recover both settings. Fixed. The check reads each template on its own and prints `not set` for an unset feature, and the reader writes the two lines down. The Undo handles each template by what its line said. A note explains why the earlier `&&` check skipped the second read. The new check was run read-only on Qubes OS 4.3.2 with both Whonix templates: it printed `not set` twice, and a plain read of an unset feature exited with status 1 (lane log `labcheck-s7/check-e2e1-lab2.log`, internal).
5. The VPN and DNS alternatives have incomplete instructions. Fixed. In 8 and 21.2, layer 2 now starts with "Layer 1 left the VPN qube shut down. Start it", and the end of the workaround says when to restart it. Each section says in which order the test ran (8: rule file before layer 1, service after it; 21.2: file copied before layer 1). The proof record says the same. 21.1 now says first where the steps go (the qube, or its disposable template, and the template path with `custom-persist`). Its Undo is done "in the same place where you did them", and the template and disposable-template variants are marked as not tested.
6. Section 11 contradicts itself. Fixed. The Workaround resets only "each printed key that you didn't mean to trust". The Verify part says the check "may print only keys that you trust on purpose through a `trusted-key` line".
7. The record overstates the policy-directory check. Fixed: "The last command in the policy log found no file in the policy directory whose name contains `hardened` or `30-user`. That check can't cover the fifth file, `50-config-input.policy`, because dom0 has its own file of that name there. The removal of the work directory is not in the log."
8. The record gives a cause for the failed lookup. Fixed. Row 21.2 says "With both layers loaded and no tunnel, the client could not resolve `example.com`". Row 21.1 says "No resolver was installed in `test-net`, and the client could not resolve `example.com`".
9. The record says the page marks 24.2 as untested, which it didn't. Fixed on both sides. 24.2 now tells the reader to keep a copy of a policy file before editing it, to check it with `qubes-policy-lint`, and to undo by putting the copy back or deleting a new file, and it says "Neither example rule was tested." The record says "The example rules of 24.2 were not run either, and the page says so."

Non-blocking

1. The opening promise doesn't fit retractions and optional settings. Fixed with the new opening paragraph (first try, point 1).
2. Sections 2 and 12 omit the interface-qube template; `kernel-612`. Fixed. Both Workaround parts say "in dom0, and in the template of an interface qube if you use one". 0A checks `rpm -q kernel kernel-latest kernel-612`, and section 1 says that `rpm -q kernel-612` shows the 6.12 package. The package name is in the `security-testing` listing (`kernel-612-6.12.120-2`), and the query was run on Qubes OS 4.3.2.
3. 14.2 "Check 2 of the same block". Fixed: "In dom0, run check 2 of the block at the start of section 14."
4. 18.4 "only remove stale connection entries". Fixed: "The commands clear the DNS connections to the two virtual DNS addresses and set up the DNS redirect rules again."
5. Section 19 "only adds the sticky bit". Fixed: "On a directory in the affected state, `777 root:root`, the change only adds the sticky bit".
6. The record's first sentence delays the result. Fixed: "A script ran the undo steps of twelve sections of the workarounds page on Qubes OS 4.3.2 on 14 December 2026. With the undo steps as the page now gives them, every setting that could be checked went back to its original value." The procedure moved to the next paragraph.
7. The record needs a baseline for 21.2. Fixed: "Both compare with the original state, from before 21.1, when the directory didn't exist yet. Section 21.1 created it, and 21.2 used it again."
8. 18.1 kept 14 December; the 8 December date of the move of `08-MEDIUM` was dropped. Fixed: 18.1 says 15 December, and section 18 says "Since 8 December 2026, 18.2 belongs to `08-MEDIUM` instead."
9. The preservation claim needs a narrower description. Accepted for `SUMMARY.md`. It says that the contents of all 85 original blocks are unchanged within their numbered sections after removing list indentation, that named old anchors are kept, and that GitHub's numbered anchors for repeated headings are not promised.
10. Phone view and the "contents" link. Fixed. The opening links "official updates" and "contents", and the sentence before the scrolling update command names the repository, `qubes-dom0-security-testing`.
11. Style WARN on the model line. Kept as one line, because the disclosure rule asks for one `Models used:` line.

## Gemini 4 Neon

Blocking

1. Paragraph 1 makes a blanket promise. Fixed (first try, point 1).
2. The record claims the page marks 24.2 as untested. Fixed (GPT blocking 9).
3. The record overstates the policy check. Fixed (GPT blocking 7).
4. 25.1 and 25.3 don't say where to run the commands. Fixed. 25.1 says "Run this in dom0. It changes nothing." and "remove it in dom0", and 25.3 says "In dom0, shut the qube down". A scan of every Am I affected?, Workaround, Verify and Undo part for a command without a stated place found five more, now fixed: 4 Undo, 6, 18.1, 25.2a and 25.2b. The sixth hit, 21.1, opens with a diagram, and its next paragraph names the place.

Non-blocking

1. 18.1 date. Fixed (GPT non-blocking 8).
2. The contents table is hard to scan on a phone. Fixed. Each entry now starts with its section number as plain text, before the link, so entries stay apart when they wrap. A phone render was checked, and all 10 tables fit 390 px.
3. Sections 2 and 12 and the interface-qube template. Fixed (GPT non-blocking 2).
4. 0A Undo template wording, and the layer order in 8 and 21.2. Fixed. 0A says to shut the template down, then the qubes that use the net qube, then restart the net qube. The layer order is as in GPT blocking 5.
5. The record's untested variants and the 23.2 Undo. Fixed. The record lists the default-only starting states of 2, 17.2, 18.2, 23.2 and 24.5, and the default rules of 4, 8 and 21.2. It lists the `netvm` step of 24.5 and the `unbound.conf` line of 24.6 among the steps that were not run. 23.2 says "Setting an earlier value again was not tested."
6. W9, bare "Qubes" for the system. Fixed where the word names the operating system: 0D, the 0E heading and text, 6 (twice), 8, 11 and its fold, 17.2, 18.1, 18.4 (twice), 20, 21.1 and 25.3 now say "Qubes OS". The project name stays where it works as an adjective, as in "Qubes security update", "the Qubes threat model" and "the Qubes scripts". The 0E heading is new in the rewrite, and nothing links to it.
7. W11, line 455. Fixed: "gets root in the target qube on the next `qubesctl` run".
8. S1 and T1, openings with a frame. Fixed. 0E now opens with "The Qubes XSA tracker marks each advisory in the table below ..." and gives the date in the next sentence. 14.2 opens "Intel hybrid CPUs have clusters of four E-cores that share one L2 cache", 15.1 "Xen does not flush the branch predictor by default ...", 15.2 "Xen uses the short version of a sequence ... on Intel CPUs of the 12th generation or newer", 16.1 "Only the last `rd.qubes.hide_pci=` option on the dom0 kernel command line takes effect" and 17.2 "Xen in Qubes OS 4.3 hands out each domain ID only once per boot".
9. S2 in the record, lines 3 and 74. Fixed. The first sentence starts with "A script ran". The long list of steps that were not run is split into short sentences with at most two code names each.
10. S6, W7 and W10. Fixed. The 18.2 sentence is split at the colon. "All of these are open." became "The three fix PRs below are open.", placed before the table. The person is now consistent: "we" and "our" for what the audit did, in six places that said "this audit". "This audit used third-party AI services" stays, because there it names the whole effort.

## Claude Opus 5.5 (configured as Claude Fable 5.2)

Blocking

1. Section 4 Undo can leave a named disposable open. Fixed (GPT blocking 1).
2. The record's clean-up paragraph says more than the log shows. Fixed (GPT blocking 7).

Non-blocking

1. The `qubes-core-agent-windows#21` paragraph. Rewritten from the snapshot: "On `qubes-core-agent-windows#21`, the maintainer proposed another design on 14 December 2026 (comment link). A received file would open in the program that Windows has for its type if that program is on a list of approved programs, and in a text editor otherwise. The current commit of the PR opens every received file in Notepad, or in the editor set in the registry." It makes no claim about our plans. The link names the maintainer.
2. "if a policy allows it that call". Fixed.
3. 18.1 date. Fixed (GPT non-blocking 8).
4. 18.2 "4.3.20 was the newest package" is ambiguous. Fixed: "On 15 December 2026 the newest package was 4.3.20, in the testing repositories, and the fix PR was open."
5. One dated status line at the top instead of eight dated sentences. Rejected. 76 links from other tracker pages land directly in sections, and a reader who arrives in section 2 or 11 has to see there whether the fix is installable (GPT non-blocking 2 makes the same point for the template note). The top table already gives the dated state of the three updates. The tracker's documentation refresh rewrites these dates when the packages move.
6. The top table names the interface-qube template but gives only the dom0 command. Fixed: "That command updates dom0 only. A template has its own testing repositories, and the Qubes documentation explains how to enable them." The link goes to the documentation's `#testing-repositories` anchor, which exists (fetched 15 December).
7. The first command scrolls sideways on a phone. Fixed (GPT non-blocking 10).
8. 0A Verify names only `sys-firewall`. Fixed: "Run this in each net qube you changed".
9. 24.5 has no Verify part. Fixed. It says that the two `qvm-prefs` commands print lines ending in `-  None`, and that `qubes-policy-lint` reports no error. It also says that the check was not run as a whole.
10. The record's 17.2 row. Fixed: "The default on this system was already `None`, so only the `D` marker of the property line changed."
11. The record's section 4 row. Fixed: "Whether `reset` leaves `firewall.xml` in place was not checked."
12. "ended by hand". Fixed: "The second one was stopped, which is the `Terminated` line in the log."
13. The record's first sentence. Fixed (GPT non-blocking 6).
14. The KSM row gives no reason. Fixed: "because the test compares settings, not timing or memory."
15. 0E XSA-545 and the systemd sentence of 8. Fixed. 0E says "XSA-545 is a read of PCI config space, not a crash", and that the tracker marks all of these advisories as not affecting Qubes OS. Section 8 says "systemd ignores a lower-case `type=` and only logs a warning about it in the journal."
16. The model lines. Fixed on the page: "text and undo tests by Claude Fable 5.2, revisions by Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, review of the plan also by Gemini 4 Carbon". The record's line names its writers and reviewers the same way. Both lines are checked against the critics of the final round before publication.

## Changes that no critic asked for

From the fact check of 15 December (sources in `SUMMARY.md`):

- The eight dated repository sentences say 15 December. All still held at 11:09 UTC: the package listings were byte-identical to those read at 10:17 UTC.
- XSA-547 and XSA-545 are fixed in Linux 6.18.68, 6.12.122 and 7.3.9 (the stable changelogs say "This is XSA-547." and "This is XSA-545."). Only `kernel-6.18.68-1` had reached a Qubes repository, dom0 `current-testing`. This shows in the 0A table, 0A Am I affected? and the 0E paragraph. The packaging patch of #1426 was removed again as "Already included upstream" (section 1).
- Section 22 names the tested Wyng versions from Advisory 55 (release v0.8.1, and the `09alpha` branch at commit `f2cf5bd566` from 8 December 2026). The maintainer's change is in `main` and `08beta` (both commits) and `09alpha` (the first one). No tagged release has it, and we haven't tested it. This also answers point 4 of the cut-off round 4.
- Seven sentences with three code names or two parentheticals were split, after the style checker flagged them (W11, S11).
