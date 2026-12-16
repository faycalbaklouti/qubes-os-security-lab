# Round 14 (16 December 2026, 00:49 UTC): responses

## What happened in this round

The orchestrator allowed this round as a final cut-only round with a reader test (`GRANT-ROUND-14`, 00:42 UTC). The input was the round-13 page with one more fix in section 11 (sha256 `0b40b59a`, `s13/WORKAROUNDS.md`). GPT 6.3 Astra made the cut pass in 65 s: 24 cuts, all found in the text. A fresh GPT 6.3 Astra session then read the cut page with its folds collapsed, in 52 s. The result is blocking with one open reader point (answer 3). This was the last round, so no critic has reviewed anything changed after it.

The answers and the page changes were written by Claude Opus 5.5 (`anthropic/claude-opus-5-5`, writer gate of 00:42:19 UTC, rule of 15 December while Fable 5.2 is constrained).

## Section 11 before the round

As the orchestrator asked, both policy searches now also find indented rules: `grep -rnE '^[[:space:]]*qubes\.Gpg\b'` on `/etc/qubes/policy.d/` and on `/run/qubes/policy.d/`. The test file held an unindented rule, one indented with spaces, one indented with a tab, a `qubes.Gpg2` rule and two comments. The old search found only the unindented rule. The new one found the three `qubes.Gpg` rules, in the C and the en_US.UTF-8 locale, and skipped the other three lines. These are the same lines that the qrexec policy parser of 4.3.15 (`205db68`, `StringPolicy`) loads as `qubes.Gpg` rules. On an empty directory the search prints nothing and exits 1; on a missing one it prints an error and exits 2. The grep 3.11 of a Qubes OS 4.3.2 dom0 (`grep-3.11-9.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`) gave the same matches, read from standard input, with nothing written on that host. Log: `tmp/s13-grep-test.log` (internal).

The sentence after the searches now reads: "They also find rules indented with spaces or tabs, which dom0 applies too. If neither search prints a match or an error, neither directory has a rule for the service `qubes.Gpg` itself." "An indented rule" left the list of what can still allow the service. The first search block comes from the old page, so `check.py` now counts one changed original block. The change is on purpose.

## The reader's gap (answer 3)

The gate marks answer 3 because it contains "not stated": "What changed relative to the previous revision is not stated." The rest of answers 1 to 3 restates the page. It is a guide for Qubes OS 4.3.2 users to check whether known problems affect them and what they can do. Protections can fail without notice, and the reader named the firewall rules of named disposables, VPN leaks and the microphone. The guide gives commands to check exposure, apply a workaround and verify the result. It keeps released fixes apart from proposed patches, marks withdrawn advice and says which steps were tested. So the reader could say what the page is, what goes wrong and for whom, and what the page gives them.

What the reader missed is a list of changes against the previous version of the page. The page keeps none on purpose. Tracker documents describe the current state without an editing diary (communication rules, rule 4, "Current state only, no editing diary"; clear-human-communication, section 4). The change list goes with the publisher's commit and this lane's SUMMARY.md. Rejected for the page. The opening lost one sentence from the reader's skip list (below), and nothing was added to it.

## Cuts

All 24 cuts were taken. None removed a command, a version or a caveat that the page doesn't keep elsewhere, so none was restored:

- Cut 9 removes "The `xen-hypervisor` package 4.19.6-7 of Qubes OS 4.3 adds only XSA-543 to 4.19.6-6." from 0E. The XSA-543 subsection above it keeps "Version 4.19.6-7 adds only XSA-543 to 4.19.6-6."
- Cut 4 drops "two of the three bugs" from 0A. The paragraph still says that only a kernel patch stops the third bug, the `xdp-headroom` loop.
- Cut 21 removes "This is not a check of your system." from 18.9. The paragraph keeps "It does not scan a running Qubes installation."
- Cut 24 removes "You are affected if you run HVM qubes whose system has no Xen PV network driver." from 25.3. The paragraph before it says that the bug concerns HVM qubes without a Xen PV network driver.
- Cut 23 says "The available fixes are still open pull requests." The submissions list of 00:56 UTC confirms it: the four PRs of section 25 (qubes-core-admin#1029, qubes-core-qrexec#263, qubes-dist-upgrade#26, qubes-mgmt-salt#50) are open.

Three cuts left a pronoun without its noun, and these got the noun back. In section 8, "It is for you" pointed to the guides after the cut, so it now reads "This section is for you". In section 14, "Run both in dom0" now reads "Run both checks in dom0". In 18.9 the paragraph now starts "The command below re-runs the model tests of this repository." The cuts also left a leading, trailing or double space in 12 places, which were removed. All 123 code blocks are byte for byte the same as in the round-14 input.

## The reader's skip list (answer 6)

12 of the 16 sentences were deleted: the order of the parts in the opening; "We closed our duplicate `#228`."; "That shows the new check at work."; "Two notes on spelling."; the two lead sentences of 16 and 17, which also held the dates of the audits and the count of 124 repositories; "These checks belong to advisories 45 to 50." and "Since 8 December 2026, 18.2 belongs to `08-MEDIUM` instead."; "The chain suites are `lane-19` to `lane-27`." and "The mechanisms are `M1` to `M12`."; and the lead sentences of 23 and 24. The subsections still link advisories 45 (18.1), 46 (18.3), 49 and 50 (18.7), and 18.2 links `08-MEDIUM` itself. Advisories 47 and 48 had no link of their own before either.

Four were kept, because each holds a caveat:

- "None of the advisories in this table credits us." (0E). Without it, the table and the link to the mapping onto our patches read as if the audit had found these advisories.
- "None is in the Qubes threat-model folder." (16 and 17). This is the classification of those items. It now carries the noun of the deleted lead sentence: "None of the three configuration traps below is in the Qubes threat-model folder." and "None of the four configuration traps below is in the Qubes threat-model folder."
- "It re-runs the model tests of this repository." (18.9). Every pronoun of the section points back to it. It now names its subject, as above.
- "The first version wrote a mirror address that failed." (24.4). It warns readers who ran the first version of script 07. The record shows that this version used `https://deb.devuan.org/merged`, which has no certificate for that name over HTTPS.

## Other reader answers (not gated)

Answer 5, before merging:

- Section 2 has the setting and its undo in one block. The text before the block says to run its first command and that its last command is the undo. The block comes from the old page and stays as it is. Moving the undo line into the Undo part would be clearer; listed in SUMMARY.md as a follow-up.
- Checks that hide errors. The opening of the page says so and how to run a command again without the hiding. 0A has the reader write down `kernelopts` before the change and compare it after. Kept.
- Sections 8 and 21.2. Round 13 ordered the steps for readers who come from section 8. Kept.
- The 25.3 Verify step looks only at the old net qube. A check on the new net qube would be a new step with no test behind it; listed in SUMMARY.md as a follow-up.
- Versions, repositories and PR states. Checked again after the round (below).

Answer 7, the "Testing and verification" fold: that fold belongs to PR descriptions. On this page each section says how its steps were tested and links its record. No change.

## Facts checked again after the round

- QSB-131 (15 December 2026) covers XSA-552 with the Xen packages 4.19.6-9. It is in qubes-secpack as `QSBs/qsb-131-2026.txt`, signed, at `main` `d04c638`. The page still said that 4.19.6-9 came "before any bulletin covered it". Corrected in three places: a QSB-131 row in the updates table, in the form of the QSB-130 row; the paragraph under the table cut to its last sentence, "After the update, check `rpm -q xen-hypervisor` and restart dom0."; and in 0D, "QSB-131 covers that update." These changes came after the last round and were not reviewed.
- Repository listings on yum.qubes-os.org, about 01:00 UTC: dom0 `current` has `xen-hypervisor` up to 4.19.6-7, and `current-testing` and `security-testing` have 4.19.6-9. The dated statements of the page still hold.
- Submissions list (00:56 UTC) and GitHub snapshot (00:55 UTC): none of the 73 cited items changed state, tag, outcome or labels since the round-13 check (list of 20:54 UTC, snapshot of 22:47 UTC).
- Tracker head `30df593d`: 16 commits after the base rewrote other advisories and added advisories 77 to 79. The page itself is the same at the base and at the head. `render_md.py --check` of the final page against the head finds 0 errors and the same 8 warnings, so no link or anchor broke.

## Checks on the final page

`git diff --shortstat` against the round-14 input: 31 insertions and 36 deletions. Against the tracker base: 1744 insertions and 488 deletions (round 13: 1747 and 486). `check.py`: 1 original block changed (the section-11 search, on purpose), 39 new blocks, no link target dropped, 1 added (QSB-131), no anchor unresolved, 76 old inline strings gone (71 before; the deleted sentences took `#228`, `M1`, `M12`, `lane-19` and `lane-27`). `style-check`: 0 FAIL, 1 WARN (S6 on the `Models used:` line, which stays one line). `render_md.py --check`: 0 errors, 8 heuristic warnings, as before. At 390 px the page is 390 px wide, so nothing scrolls sideways. Screenshots of the changed places were looked at: the top and the updates table at 1280 and 390 px in light and dark, section 11 at 1280 px light and 390 px dark, 0D, and the openings of 8, 16, 18 and 18.9 at 1280 px light.
