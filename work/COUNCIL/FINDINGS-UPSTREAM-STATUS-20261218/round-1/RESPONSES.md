# Round 1 responses (FINDINGS-UPSTREAM-STATUS-20261218, prose, author Claude Opus 5.5)

Critics: cutter and reader, both openai/gpt-6.3-astra. RESULT: clean (0 open reader points). `git diff --shortstat` before and after this round: 1 file changed, 28 insertions(+), 14 deletions(-) both times; the accepted edits only reworded changed lines and added one sentence to a line the patch already changed.

The brief says this is a delta: "keep the page's structure and wording wherever nothing changed". So a cut on a line that the patch doesn't change is rejected for that reason alone. Changing it would be a rewrite outside this update, and the page's text already passed its earlier councils.

## Cuts

| # | Cut | Outcome | Reason |
|---|---|---|---|
| 1 | Intro, first sentence | rejected | unchanged line (delta rule) |
| 2 | "It was last checked on ... against GitHub, the mailing lists ..." to "Last checked on ..." | rejected | only the date and time changed; the list of sources tells readers what was checked |
| 3 | "The fixed findings follow at the end." | rejected | unchanged line |
| 4 | "Priority is the `[kind:priority]` tag of the report." | rejected | unchanged line |
| 5 | "Findings mailed as security reports on 10 to 12 December ..." | rejected | unchanged line |
| 6 | "The Qubes Forum guides are not rated either ..." to "Qubes Forum guides are unrated because ..." | rejected | "not rated" is the page's own term (the heading "Not rated"), and "either" ties the sentence to the one before |
| 7 | "We sent two pull requests that night. Neither has been reviewed yet." | rejected | unchanged line |
| 8 | "We turned [#1029] into those tests ..." | rejected | unchanged line |
| 9 | "That evening ben-grande said the draft still misses his original concern ..." | rejected | unchanged line; the cut also changes what he said ("overlooked") |
| 10 | "We revised the draft that night, so ..." to "In that night's revision, ..." | rejected | the new fact is that we revised the draft; the cut drops the actor and the act |
| 11 | "We also asked him whether ..." to "We asked whether ..." | rejected | "him" says whom we asked, the reviewer; "also" ties the question to the revision |
| 12 | "We sent the fix as a pull request on 17 December." to "We opened a fix PR ..." | rejected | the same sentence is in the split-gpg row of this page, and the page's prose says "pull request" |
| 13 | "... while the runner pulled a container image." to "... while pulling a container image." | accepted | applied as cut |
| 14 | "Outside CI, the packages from that run install without errors" to "That run's packages install cleanly outside CI" | rejected | "without errors" is what the log shows; "cleanly" is vaguer |
| 15 | "The report to the Xen security team is being rewritten and hasn't been sent yet." to "We're rewriting the report for the Xen security team." | accepted | applied as cut; the heading "not reported yet" already says it isn't sent, and the sentence now names who rewrites it |
| 16 | The forum paragraph's second sentence to "A courtesy note is ready for each thread. On 17 December the audit's owner decided to post them personally." | accepted with changes | now "A courtesy note for each guide below is drafted. On 17 December the audit's owner decided to post them on the forum." "Drafted" is the notes' state in the findings table; "personally" adds nothing that the first sentence ("The audit's agents never post on the Qubes Forum.") doesn't say |
| 17 | "The Qubes Forum WireGuard guide ..." to "The WireGuard guide ..." | rejected | unchanged line |
| 18 | OpenVPN row: drop "Qubes Forum", "that setting" to "it" | rejected | the rows keep the unchanged #35168 row's form; "it" could mean the guide or the setting |
| 19 | sys-dns row: drop "Qubes Forum" and "still" | rejected | the same form as above; "still" carries "despite the guide's promise" |
| 20 | "A later reply's nftables rules work at first, but not after the net qube of `sys-dns` ..." to "A reply's nftables rules work until the `sys-dns` net qube ..." | accepted with changes | now "A later reply's nftables rules work until the net qube of `sys-dns` is set to none and back." "The `sys-dns` net qube" could be read as sys-dns itself; "later" says it isn't the guide's first post |
| 21 | "The Qubes Forum guides were checked on their threads ..." to "We checked the Qubes Forum threads ..." | accepted in part | now "The Qubes Forum threads were checked for edits and new replies.", the shorter object in the passive voice the rest of the section uses |
| 22 | "The xenbits.xen.org web pages showed a bot check, ..." | rejected | unchanged line |

## Reader

| # | Point | Outcome |
|---|---|---|
| 1 to 4 | Summary, what changed, what readers would miss, why the guides are unrated | matches the plan; nothing to change |
| 5 | "How was the Wyng issue checked? Its link now points to Codeberg, but the methodology says every linked issue and PR was read through the GitHub API." | accepted: "How this was checked" now says "The Wyng issue is on Codeberg and was read through the Codeberg API." (closed 13 Dec, updated 15 Dec, by the API at 02:10 UTC). The other three checks the reader names were done: the count script (every heading equals its rows; 104 in both the table and the sections), the unsent state of the three new rows (EXP-U67-ver STATUS and the findings table's Held rows; the forum threads' public JSON at 02:12 UTC shows no post after 21 Nov 2026, 14 Mar 2024 and 20 May 2026), and the proof page's line "Outside CI, the same script then installed that pipeline's packages in the same image". |
| 6 | Sentences the reader would skim: four in the #6829 row and the xenbits sentence | rejected: all five are unchanged lines. The #6829 ones record what marmarek and ben-grande asked and what we did, which is what the page is for; the xenbits sentence says how two rows were checked |
| 7 | No "Testing and verification" fold | n/a: a tracker status page, not a pull request; "How this was checked" holds the method |
