# Responses, council FINDINGS-HELD-EVIDENCE-A2 round 2 (prose, author anthropic/claude-opus-5-5)

Critic and reader: openai/gpt-6.3-astra for all four texts. Result: clean (every reader restated the page).
The final texts take the cut texts as the base; adjusted or rejected cuts are listed with the reason.

## held-findings-evidence-2026-12-12.md (15 cuts)

1. "documented design except for a hang like one already tracked": adjusted. Reader point 5 asked why the hang reads as an
   established result although no output survives, so the lead now says "a reported hang", and "an open issue" stays.
2. "The verifier's corrections take precedence": accepted as "The corrections of the verifier take precedence over the first
   reports and are listed below" (the brief requires the page to say the verifier's verdict wins).
3. Tag sentence: accepted, with "where no verifier ran" instead of "if unverified".
4. Upstream sentence: accepted, with "the symlink part of U8-03" instead of "the U8-03 symlink behavior".
5. Versions moved to the table: accepted ("the restore code versions listed below").
6. "found discrepancies between the log and raw output": accepted, with "that log" and "of its run".
7. "remains unpublished and unused here. Nobody reran the test.": accepted.
8. "The FIFO hangs at that step": adjusted to "The reported FIFO hang happens in that step" (same reader point 5).
9. "all three reviewers' notes": rejected; the finder isn't a reviewer. The text names the finder, the verifier and the
   submission reviewer.
10. qubes-dist-upgrade intro: accepted.
11. IndexError sentence: accepted, with "that stops stage 5" (the crash stops stage 5, not the whole upgrade run).
12. "corrected the finder's patch": accepted, with "a package manager started by the script" ("it launched" was ambiguous).
13. Model family sentences: accepted, with "and was the independent check" so the second sentence says why it matters.
14. Environment terms: adjusted to two sentences without a semicolon, keeping what KVM means and "As on the coverage page".
15. Verifier results sentence: accepted.

Reader point 5 also asks whether "five are small bugs" mixes confirmed bugs with reports that lack output: the table gives
each verdict and its evidence; U8-06 rests on the verifier's code review, which the U8-06 section says.

## harden-network-interfaces-ipv6-limits.md (13 cuts)

1. Lead naming the service in sentence 1: adjusted. The first sentence keeps the cut's direct wording but stays free of code
   names (style-check lead rule); the service name moved to the next paragraph.
2. Delete the rerun sentence: accepted (the table and the Debian log show it).
3. "qubes-core-agent-linux's optional sysctl file": rejected; a possessive on a program name (D0 W12).
4. "filters the file by prefix": accepted.
5. "silently skips them": accepted.
6. Commit sentences: adjusted. "Commit" kept as the subject, and "behind the optional file's prefix filter" changed to "into
   the optional file, behind the prefix filter"; the filter belongs to the script, not the file.
7. Debian log sentence: accepted except the line numbers, which stay so a reader can find the lines in the raw log.
8. Report sentence: accepted.
9. "appears in the first command's output": rejected (possessive on a command); kept "The output of the first command lists".
10 to 13: accepted.

Reader point 5 (independent review, packaged test, missing Fedora logs, Debian run unpatched): all four are stated on the page.

## preload-keeps-old-features.md (15 cuts)

1 to 5: accepted ("the waiting disposable" kept in 1).
6. "except preloading bookkeeping": adjusted to "except the ones that track preloading" (plain words).
7. "fixed then": rejected; kept "fixed in the same run".
8. Second run sentence: accepted.
9. Drop "defeating preloading for that template": rejected. That consequence is why the patch was rejected, so it stays as
   "so preloading would stop working for that template".
10 to 12: accepted.
13. "Run [scripts/] as root in a test system's dom0": adjusted; kept "Run the scripts in scripts/" (a folder isn't run) and took
    "They create throwaway qubes".
14. Delete "The test changed both at once.": accepted (the Result section says so).
15. Files entry: accepted.

Reader point 5 (separate tests per change, a stock run with an unchanged template, Whonix and menu evidence): the first is
under "Not tested", the second shows as "not run" in the table, the third is the reason for the rejection.

## initialize-home-chown-and-nautilus-recent.md (11 cuts)

1. Lead "Both qubes-core-agent-linux bugs stay in this tracker as `bug:low`": rejected; it puts code in the first sentence
   (style-check lead rule). The current lead already gives the tag in its second sentence.
2. Accepted.
3. Accepted (the trace shows the file name example), with "In the Recent view".
4. "It contained a symlink": rejected; "It" would point at the function. Kept "The directory belonged to UID 1002 and held a
   symlink...", then "The function moved its owner to UID 1000".
5 to 7: accepted.
8 and 9: accepted, with a comma before "so a leading dash".
10. Accepted.
11. "[audit runner][work]": adjusted; the link is the work mirror README, so the text says the runner is kept in the working
    data instead of labelling the link as the runner.

Reader point 5 (separate patches, the #684 overlap, end-to-end tests, why xargs and `--`): stated on the page; the xargs and
`--` changes are hardening without an observed failure, which the patch section shows by giving only their effect.
