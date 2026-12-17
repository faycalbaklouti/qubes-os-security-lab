# Council MATRIX-TRACKER-UPDATE-20261217-1430, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut matrix-tracker-20261217-1430.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 37 s |
| reader matrix-tracker-20261217-1430.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## matrix-tracker-20261217-1430.md

Cut text: `/srv/lanes/council/MATRIX-TRACKER-UPDATE-20261217-1430/round-1/cut-matrix-tracker-20261217-1430.md` (12 cuts applied, 0 not found in the text).

### Cuts

- DELETE ", highest priority first"
- REPLACE "We rechecked every item on GitHub and in our mail." WITH "We rechecked all items on GitHub and in our mail."
- REPLACE "Under review: the Heads maintainer opened his own draft fix on 15 Dec" WITH "Under review: the maintainer opened his own draft fix on 15 Dec"
- REPLACE "Fix under review: marmarek requested changes on 11 Dec. Our 15 Dec revision awaits his review" WITH "marmarek requested changes on 11 Dec. Our 15 Dec revision awaits his review"
- REPLACE "Fix under review: marmarek queued openQA on 16 Dec. Results came in on 17 Dec" WITH "Fix under review: marmarek queued openQA on 16 Dec. Results arrived 17 Dec"
- REPLACE "Fix under review: omeg proposed another approach on 14 Dec, and we sent test results for it on 16 Dec" WITH "Fix under review: omeg proposed another approach on 14 Dec. We sent its test results on 16 Dec"
- REPLACE "We still owe the regression tests ben-grande requested on 17 Dec for normal and Windows HVMs" WITH "We owe ben-grande the 17 Dec regression tests for normal and Windows HVMs"
- REPLACE "marmarta closed it unmerged on 15 Dec and asked for a shorter version. We rewrote it and asked her to reopen it on 16 Dec" WITH "marmarta closed it unmerged on 15 Dec and asked for a shorter version. On 16 Dec we rewrote it and requested reopening"
- REPLACE "marmarek answered on 17 Dec that restarting the prompt's one-second wait while a qube window covers it is probably the better fix. No fix yet" WITH "On 17 Dec marmarek said restarting the prompt's one-second wait while a qube window covers it is probably better. No fix yet"
- REPLACE "three Xen reports mailed to the Xen security team on 17 Dec" WITH "three reports mailed to the Xen security team on 17 Dec"
- REPLACE "The four Xen reports of 16 Dec (acknowledged privately by the Xen security team)" WITH "The Xen security team privately acknowledged the four Xen reports of 16 Dec"
- REPLACE "Alpine `git-remote-qubes` (the author answered privately and declined)" WITH "Alpine `git-remote-qubes` (the author declined privately)"

### Reader

1. This is a status update on 98 confirmed security findings from the audit. It groups unresolved findings by severity and shows which fixes have merged, which are under review, and which reports still await a response.

2. The findings affect Qubes OS users and users of related projects. Examples include a qube hiding its window’s security markings, firewall rules failing after a restart, and a qube continuing to record after microphone access is revoked. The impact of most low-priority findings is not stated.

3. The update records upstream responses, fixes, release status and outstanding work as of 17 December at 14:30 UTC. It does not propose a code change.

4. Not stated. Grouping findings by severity makes it easy to see the most serious outstanding problems first.

5. I’d check what qualifies as “fixed upstream.” Two builder fixes are counted among the 11 upstream fixes because they merged, while four other merged fixes are counted separately as unreleased. I’d also ask whether the private acknowledgements and details of unreported findings are cleared for publication.

6. I skimmed these sentences and the repeated status labels:
   - “Results arrived 17 Dec.”
   - “We sent these reports on 10–12 and 16 Dec before assigning priorities.”
   - “No reaction yet”
   - “No reply yet”

   I also skimmed the long list of 26 low-priority references because it gives no descriptions of the findings.

7. No. There is no “Testing and verification” section in the rendered text. I’d open the linked evidence page to check individual findings and their status.
