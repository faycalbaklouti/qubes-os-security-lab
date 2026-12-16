# Round 15 (16 December 2026, 01:34 UTC): responses

## What happened in this round

The orchestrator allowed this round (`GRANT-ROUND-15`, 01:20 UTC) after it changed the reader gate of `council.py` for tracker pages. A page of our own tracker now only has to be restated in the reader's own words (answer 1), because what goes wrong today and what the change does are not stated on such a page by design. The input was the page that round 14 left, with one more change in section 2 (below): sha256 `49809ed2`, `s15/WORKAROUNDS.md`. GPT 6.3 Astra made the cut pass in 83 s: 82 cuts, all found in the text. A fresh GPT 6.3 Astra session read the cut page with its folds collapsed, in 48 s, and restated it. The result is clean, with 0 open reader points.

The answers and the page changes were written by Claude Opus 5.5 (`anthropic/claude-opus-5-5`, writer gate of 01:21:25 UTC, rule of 15 December while Fable 5.2 is constrained).

## Section 2 before the round

The round-14 reader (answer 5) said that section 2 has the setting and its undo in one block. A reader who copies that block with GitHub's copy button runs the undo too and ends up without the setting. The two undo lines moved, unchanged, from the Workaround block into a block of their own in the Undo part. The sentence before the Workaround block now says "Then run this in dom0:". The Undo sentence keeps the old placeholder command `qvm-features -D <qube> gui-override-redirect` and points to the block for the qube `untrusted`. No command line changed. `check.py` counts the split block as a second changed original block, after the section 11 search. Round 15 had this change in its input.

## Cuts

75 of the 82 cuts were taken as they are. They shorten sentences that repeat a heading, the introduction or a nearby sentence. A script compared the inline code, link targets, numbers and dates of the round-15 input with the final page: no link target, number or date is gone, and the only inline string gone is the letter `T` of "Note the capital `T` in `Type=oneshot`" (`Type=oneshot` stays). Two mentions of Qubes OS 4.3.2 went, in the opening and in 25.1, where the evidence table and the opening of section 25 still name it. All 124 code blocks are the same as in the round-15 input.

Seven cuts were undone in full or in part. Each restored sentence is word for word from the round-15 input:

| Section | Undone | Why |
|---|---|---|
| 0A | "That was wrong and is retracted." | It is the verdict of the correction note. Without it the note says only what earlier versions offered. |
| 0C | "The evidence was invalid." and the original description of Trace 20, with `-DFIXED=1` | The first is the verdict of the retraction. `-DFIXED=1` is an inline string of the old page, which `check.py` found missing after the cut. |
| 7 | "`'80' <= '443'`" in the sentence on port ranges | An inline string and a number of the old page, and the example with the most common ports. |
| 18.9 | "The command below re-runs the model tests of this repository." | The cut left "It does not scan a running Qubes installation." without its noun. The cut's next sentence stays. |
| 21.2 | "In the model, the file forgets existing forwarded connections so that they can't keep using the `qubes-accel` fast path." | The cut stated a model result as an observation ("The file cleared ..."). The cut's first sentence, "Only the model tested open connections.", stays. |
| 0A | "A qube that boots the kernel of its own distribution needs the update of that distribution." | The cut wording has two possessives in one sentence, which `style-check` flags (W12, high). |
| 22 | The three sentences that say when to check the archive by hand | The cut put three identifiers into one sentence, which `style-check` flags (W11, high). |

Nine deletions left a double, leading or trailing space in eleven places (0D, 0G, 1, 3, 9 twice, 12, 21, 21.1, 24.2 twice). These were removed. The double space in 0A went with the restored sentence.

Four other cuts were weighed and kept, because the context keeps their point. In section 1 the sentence before the deleted "A fixed package doesn't help until dom0 has restarted into it." says to restart dom0. Section 9 still says in its opening that the maintainers decide whether the code or the documentation is wrong, so "If the maintainers want the documented behavior, the code change exists." could go. In 21.1 the sentence before "The expected count is 0." says that no cleartext DNS packet should leave `sys-net`, and the tcpdump command there prints packets, not a count. In 24.2 the heading says "not a bug", and marmarek's closing of #11367 follows.

## The reader's skip list (answer 6)

All nine sentences stay, because each holds a fact that the round's instructions keep:

| Sentence | Why it stays |
|---|---|
| "Our packaging PR `qubes-linux-kernel#1427` was closed without a merge because the maintainer applied XSA-546 directly." | fix status, with its link |
| "We closed #11328 on 12 December 2026 after that update." | state of the issue, with its date and link |
| "None of the advisories in this table credits us." | caveat: without it the table reads as if the audit found them |
| "The fix was also queued for Linux stable on that day." | fix status |
| "So the maintainer removed the packaging patch again on 15 December 2026 as "Already included upstream" (commit)." | fix status, with its date and commit link |
| "The commit is unit-tested and was reviewed by two models." | evidence tier of the fix |
| "Until 14 December 2026 this section called the behavior a leak." | correction of an earlier claim, which stays visible |
| "We closed our own PR `#242` in its favor." | which PR is the fix, with its link |
| The `Models used:` line | the AI disclosure, which always stays |

## Other reader answers (not gated)

Answer 5 asks three questions. In 0A the loop that sets `kernelopts` goes on when its read fails. The loop is an original block of the old page, and the text after it says that the loop hides read errors, to compare each new line with the saved one, and how to set the whole value again. In 8 and 21.2 the Layer 1 blocks go on after a failed `qvm-shutdown`. The text before each block says to shut down the qubes that use the VPN qube first, because `qvm-shutdown` refuses otherwise. Section 8 adds that the other commands would then change the rules of a running qube. In 25.2a the page doesn't say how to tell a loop device that a qube controls from a loop-backed volume of your own. Each of the three would be a change to a command or a new step, which needs a test first. All three are listed in SUMMARY.md as follow-ups.

Answer 7, the "Testing and verification" fold: that fold belongs to PR descriptions. On this page each section says how its steps were tested and links its record. No change.

## Facts checked again around the round

- The submissions list (00:56 UTC) and the GitHub snapshot (00:55 UTC) were not refreshed after the round-14 check, so the 73 cited items stand as checked then.
- Repository listings on yum.qubes-os.org, dom0 fc41, at 01:35 UTC: `current` has `xen-hypervisor` 4.19.6-7, `qubes-gui-daemon` 4.3.18, `qubes-core-dom0` 4.3.53 and the kernels 6.18.64, 7.3.5 and 6.12.118. `current-testing` has Xen 4.19.6-9, `qubes-gui-daemon` 4.3.20, `qubes-core-dom0` 4.3.55 and the kernels 6.18.68, 7.3.9 and 6.12.122. `security-testing` has Xen 4.19.6-9, `qubes-gui-daemon` 4.3.20 and the QSB-129 kernels 6.18.66-2, 7.3.7-2 and 6.12.120-2. Every dated sentence of the page still holds.

## Checks on the final page

Final page: sha256 `b4e6f141`, 213,037 bytes, 2,798 lines. `git diff --shortstat` against the round-15 input: 75 insertions and 75 deletions. Against the round-15 cut text: 18 and 18. Against the tracker base: 1746 insertions and 486 deletions (round 14: 1744 and 488).

- `check.py`: 2 original blocks changed (section 2 and section 11, both on purpose), 41 new blocks, no link target dropped, no anchor unresolved, 76 old inline strings gone, as before the round. The 3 old numbers the check no longer finds stand in words.
- `style-check --kind issue`: 0 FAIL, 1 WARN (S6 on the `Models used:` line, which stays one line).
- `render_md.py --check`: 0 errors and the same 8 heuristic warnings, against the base `2354e669` and the head `130337a5`.
- `phone_tables.py` at 390 px: 10 tables, none scrolls sideways, page 390/390.
- Screenshots looked at: the top at 1280 px dark and 390 px light, section 2 at 1280 px light and 390 px dark, the correction note of 0A, 0C, 18.9 at 390 px, and 21.2 at 1280 px light.
- `docs.patch` (sha256 `b0d16fa2`) applies cleanly to the base and to the head `130337a5`, and both give the final page byte for byte.
