# Council DOCS-UPSTREAM-STATUS-20261217-1430, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 58 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 55 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-UPSTREAM-STATUS-20261217-1430/round-3/cut-docs.patch` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The fix is in `qubes-gui-daemon` 4.3.21 in the R4.3 testing repositories, and there is no Qubes bulletin yet." WITH "`qubes-gui-daemon` 4.3.21 contains the fix and is in R4.3 testing. No Qubes bulletin yet."
- REPLACE "On the pull request, marmarek asked for a regression test." WITH "marmarek asked for a regression test there."
- REPLACE "Three of the other checks need 4.4 code, one didn't show the problem, and one got no verdict." WITH "Three checks need 4.4 code, one didn't show the problem, and one got no verdict."
- REPLACE "That afternoon the issue's labels showed the fixed package in the R4.3 and R4.4 testing repositories and in no stable one, and there was no Qubes Security Bulletin yet." WITH "That afternoon the issue's labels showed the fix in R4.3 and R4.4 testing, not stable. No Qubes Security Bulletin yet."
- REPLACE "Bug report without a patch, sent to the Xen security team on 17 December 2026." WITH "Reported without a patch to the Xen security team on 17 December 2026."
- REPLACE ", and there is no reply yet." WITH ". No reply yet."
- REPLACE "The report went to <email> on 17 December 2026" WITH "The report went there on 17 December 2026"
- REPLACE "Reported, and no maintainer has answered yet." WITH "Reported; no maintainer has answered yet."
- REPLACE "He then asked for regression tests of the switch on a normal HVM and on a Windows HVM, which are worth having even once those two fixes are merged." WITH "He then asked for regression tests of the switch on normal and Windows HVMs even after both fixes merge."
- REPLACE "That fix is in progress. No fix is posted yet." WITH "The fix is in progress but not posted yet."
- REPLACE "No reply yet. Private report to the Xen security team, 17 December," WITH "Private report to the Xen security team, 17 December,"
- REPLACE "No reply yet. Private report to the SecureDrop security team, 17 December," WITH "Private report to the SecureDrop security team, 17 December,"
- REPLACE "Mailed to the SeaBIOS list on 17 December, no reply yet." WITH "Mailed to the SeaBIOS list on 17 December."
- REPLACE "It also used a snapshot of the open issues and pull requests of this audit taken at 14:45 UTC." WITH "It also used a 14:45 UTC snapshot of the audit's open issues and pull requests."
- REPLACE "The GitHub API gave the state of the merged title-bar fix and of qubes-issues#6768 and #11420, and the tags of qubes-gui-daemon gave the fixed version." WITH "The GitHub API showed the status of the merged title-bar fix, qubes-issues#6768 and #11420. The qubes-gui-daemon tags identified the fixed version."
- REPLACE "Finding 4 showed on 4.3.2 too." WITH "Finding 4 reproduced."
- REPLACE "Values of 3,072 bytes and more gave an error on a running qube and were stored anyway, and a halted qube with a 4,096-byte value failed to start." WITH "A running qube stored values of 3,072 bytes or more despite an error. A halted qube with a 4,096-byte value failed to start."
- REPLACE "The report of the USB finding went to <email> on 17 December 2026." WITH "The USB report went to <email> on 17 December 2026."
- REPLACE "The three Xen reports went to the Xen security team without patches on 17 December 2026." WITH "The three reports went to the Xen security team without patches on 17 December 2026."

### Reader

1. This updates the Qubes OS security audit’s upstream status as of 17 December 2026. It records 13 newly submitted reports, the merged GUI daemon fix, other maintainer responses, and which fixes users can actually install.

2. People consulting the audit see outdated information about which findings have been reported and which fixes are available. For example, the README still describes the window frame fix as proposed even though it’s now in R4.3 testing.

3. It updates the README, upstream status table, individual advisories and audit reports. It also records the latest bare-metal test results, distinguishes unreleased fixes from available updates, and lowers the qubes-salt-config finding’s priority.

4. Readers can check a finding’s status wherever they encounter it and follow links to the upstream discussion. The distinction between merged and released fixes matters when deciding whether to keep a workaround.

5. I’d check three things before merging:

   - Why are the Xen MSI-X reports rated medium or low while the Xen FRED and SecureDrop reports are unrated? The stated exception for untagged private reports doesn’t explain that distinction.
   - Does the package repository confirm that `qubes-gui-daemon` 4.3.21 is available in `current-testing`, beyond the tag and issue labels?
   - Do the 98 findings reconcile across the status and priority tables, and do the new links resolve to the intended reports and proofs?

6. I would have skipped these sentences:

   - “On 15 December 2026 the qubes-mcp repository had no issue or pull request about this, and its `main` branch was still version 1.2.0.” (Repeated in three advisories.)
   - “On 16 December 2026 neither slchris/qubes-salt-config nor slchris/qubes-air had an issue or pull request about this.”
   - “Neither repository has a `SECURITY.md`, and on 14 December GitHub showed private vulnerability reporting as off for both.”
   - “On 16 December 2026 slchris/qubes-air had no issue or pull request about this.”
   - “No upstream issue or pull request was about this.”
   - “A fixed test plan covered all six findings on bare metal.”
   - “A second model judged each from the recorded output alone ([live run][p-live43]).”

7. Yes, if available. I’d want to see how the status counts and package availability were verified. There’s no “Testing and verification” fold in the supplied text, but the “How this was checked” section covers part of that question.
