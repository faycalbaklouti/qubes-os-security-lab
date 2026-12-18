# Council DOCS-PROOFS-05-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 33 cuts applied, 1 not found | - | - | 90 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 78 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-05-A2/round-1/cut-docs.patch` (33 cuts applied, 1 not found in the text).

### Cuts

- DELETE "This page records the earlier head."
- REPLACE "the test measures pass or fail, not a timing or memory figure." WITH "the test measures only pass or fail."
- REPLACE "The test measures pass or fail, not a timing or memory figure." WITH "The test measures only pass or fail."
- REPLACE "The stock run was done a second time on a Qubes OS 4.3.2 system nested under KVM, with the same result" WITH "A second stock run on Qubes OS 4.3.2 nested under KVM gave the same result"
- DELETE ", as the PR itself says"
- REPLACE "The printer tray applet starts at session start" WITH "The printer tray applet starts at login"
- DELETE "The table shows whether `applet.py` was running."
- DELETE "On stock the reload request came from `qubes-mount-dirs.service` in both boots."
- DELETE "The visible difference is that the IPv6-disabled net qube itself takes an address and a route from its upstream."
- REPLACE "The counts are the queries from the UDP socket of the client, as logged by each upstream server." WITH "Each upstream server counted queries from the client's UDP socket."
- DELETE "All 83 trusted Arch and Qubes package signing keys remained trusted."
- DELETE "Details behind the table:"
- DELETE "This was an offline test."
- DELETE "The three scenarios:"
- DELETE "The review finding above is about this case."
- DELETE "Each table is folded, and its line says what it shows."
- DELETE "The numbers behind three of the results:"
- DELETE "When the cutoff falls inside a directory name, the temporary file for the edited content is created in a parent directory under a truncated name, then renamed over the original."
- REPLACE "This is a real regression with very low impact. It is recorded here with a 4-line patch and was not sent upstream." WITH "This very low-impact regression has a 4-line patch that was not sent upstream."
- REPLACE "The effect stays inside the Windows qube: it is between local accounts of that qube." WITH "The effect is confined to local accounts in the Windows qube."
- DELETE "The point is that it no longer runs as SYSTEM or as another user."
- DELETE "The title of the window that opened starts with `Administrator:`."
- REPLACE "The test itself used VMShell, Filecopy and the seamless GUI mode throughout, and they kept working." WITH "VMShell, Filecopy and seamless GUI mode worked throughout the test."
- REPLACE "The test itself used qrexec and the seamless GUI mode throughout, and both kept working." WITH "qrexec and seamless GUI mode worked throughout the test."
- DELETE "In the run it was still running after 15 s, when the test stopped it."
- REPLACE "The build with both fixes reverted gave the same result as stock in every case, so they share a column." WITH "Stock and reverted builds share a column because all results matched."
- REPLACE "The exact lines of the run log behind the table:" WITH "Run log excerpts:"
- REPLACE "Each caller ran these commands. To run them yourself, replace `<TARGET_QUBE>` with the name of the target qube, without the angle brackets:" WITH "Each caller ran these commands. Replace `<TARGET_QUBE>` with the target qube's name, without angle brackets:"
- REPLACE "Stock is the stock agent with the stock daemon, and PR is the PR agent with the PR daemon." WITH "Stock and PR each pair the agent with its matching daemon."
- REPLACE "Rows 2 to 5 ran against a scratch policy directory, as described below." WITH "Rows 2 to 5 used a scratch policy directory."
- REPLACE "The three new tests were run three ways. On `main` with only the tests added, 3 failed. On the fix commit, 3 passed. On the fix commit with `qrexec/policy/parser.py` reverted, 3 failed." WITH "All 3 new tests failed on `main` with only the tests added, passed on the fix commit and failed again with `qrexec/policy/parser.py` reverted."
- DELETE "That review used a scratch probe of the parser, not the live service."
- REPLACE "The daemon in the qube forwards each write to the daemon of that qube in dom0." WITH "The qube's daemon forwards each write to its counterpart in dom0."

### Reader

1. This updates 26 test records for the Linux and Windows agents, qrexec and QubesDB. It explains what each test showed, which version it covered and what happened to the proposed fix afterwards.

2. Maintainers and users reading older test records could mistake a successful test of an earlier revision for verification of the current PR. Some records also overstated what the tests established. For example, the qrexec#261 test sent long commands over standard input, so it didn't establish that long qrexec command lines worked.

3. The change labels earlier revisions, links newer test records, identifies closed and unsent fixes, and puts the observed results before the test setup. It also corrects earlier claims and makes untested cases explicit.

4. Keeping the original results alongside the revision history lets readers check the evidence without attributing it to code that wasn't tested. The comparison tables make it easier to see whether the fix worked and whether ordinary use still worked.

5. I'd check that the revision links point to the right tests and that the tables agree with the raw logs. I'd also ask about three apparent inconsistencies:

   - Linux agent #709 says the shipped script is byte-identical to the one tested live, but later describes differences between the installed script and the PR head. Which two files were identical?
   - qrexec#262 says the tested script matched the PR head byte for byte, then says the installed file differed in its first line.
   - The firewall startup record says the audit sends only security fixes upstream since 14 December. Is that still accurate, or was it the reason this particular fix was held?

6. I would have skipped these sentences where they repeat information already given in the heading, table or preceding paragraph:

   - “This page records the earlier head.”
   - “Each check sent 4 pings in the net qube under test.”
   - “The last two rows are the regression checks.”
   - “The script is `logs/s705.sh`.”
   - “Raw logs: `run.log` is the raw output.”
   - “`traces.md` holds the same traces as folded blocks, one per run.”
   - “KSM was off, and the test measures pass or fail, not a timing or memory figure.”
   - “The test measures pass or fail, not a timing or memory figure.”
   - “All throwaway qubes were removed afterwards.”
   - “The window titles show the names of the test qubes.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no section labelled “Testing and verification” in the supplied text. The test results are already visible. I'd open the individual firewall run tables to check automatic recovery and the distinction between a failed start and an intentional stop.
