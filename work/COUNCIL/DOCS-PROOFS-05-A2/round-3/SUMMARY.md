# Council DOCS-PROOFS-05-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 43 cuts applied, 0 not found | - | - | 94 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 66 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-05-A2/round-3/cut-docs.patch` (43 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The three runtime files of the change are byte-identical in `main` and `release4.3`:" WITH "The three changed runtime files are byte-identical in `main` and `release4.3`:"
- REPLACE "The two throughput rows give the min, median and max in Mbit/s of 1 GiB transfers, 6 alternating rounds per direction." WITH "Throughput is the min, median and max in Mbit/s for 1 GiB transfers over 6 alternating rounds per direction."
- REPLACE "The endpoints read from `/dev/zero` and write to `/dev/null`, so they don't limit the rate." WITH "The endpoints don't limit the rate."
- REPLACE "shows that the drop-in has the same bytes as in the head tested here." WITH "shows that the tested drop-in is byte-identical."
- REPLACE "An earlier run against the template's official `qubes-core-agent 4.3.47-1+deb13u1` gave the same picture: the applet was running with 39376 kB" WITH "With the template's official `qubes-core-agent 4.3.47-1+deb13u1`, an earlier run found the applet running with 39376 kB"
- REPLACE "The request came from the unit that mounts the private volume of the qube." WITH "The unit that mounts the qube's private volume requested it."
- REPLACE "The test ran on a live, bare-metal Qubes OS 4.3.2 system, with the agent installed from built RPMs." WITH "The test ran on bare-metal Qubes OS 4.3.2 with the agent installed from built RPMs."
- REPLACE "The runtime files of the change are byte-identical in `main` and `release4.3`:" WITH "The changed runtime files are byte-identical in `main` and `release4.3`:"
- REPLACE "one with the whole run and one with what gpg wrote to stderr during it." WITH "one with the full run and one with gpg's stderr."
- REPLACE "The PR targets `main`, which declares `qubes-vm-qrexec>=4.4.0`." WITH "The PR targets `main`."
- REPLACE "A review held it for rework on 13 December 2026. It remains on hold on 18 December 2026." WITH "A review put it on hold for rework on 13 December 2026. It was still on hold on 18 December 2026."
- DELETE ", as described above"
- REPLACE "The tables of that service, `qubes-firewall`, do not exist then." WITH "The `qubes-firewall` tables are then missing."
- REPLACE "In the tests with the stock files, all three forbidden flows of a client passed for as long as the service kept failing." WITH "With stock files, all three forbidden client flows passed as long as the service kept failing."
- REPLACE "The daemon exits before it creates its tables and before it reports READY, like a `qubes-firewall` with a missing Python module." WITH "The daemon exits before creating its tables or reporting READY, as with a missing Python module."
- REPLACE "The journal of the firewall qube in run `f2-final-once` shows the sequence when only the first start fails" WITH "The firewall qube's journal shows what happens when only the first start fails in `f2-final-once`"
- REPLACE "The numbers behind three of the results:" WITH "Three results in detail:"
- REPLACE "The rows of the stock content written back come from `f2-reverted2-always`, `f2-reverted-always` and the other stock runs." WITH "The restored stock files are from `f2-reverted2-always`, `f2-reverted-always` and the other stock runs."
- REPLACE "The full output of the run in the table is the log whose name ends in `partB.log`, in" WITH "The full output is in the log ending in `partB.log` in"
- REPLACE "The sender set the header with `IPV6_DSTOPTS`, and setting that option needs `CAP_NET_RAW`." WITH "The sender used `IPV6_DSTOPTS`, which requires `CAP_NET_RAW`."
- REPLACE "In this test the cutoff falls inside the name of the directory that holds the file, the fourth `ddd…d`, so the stray file lands one level up." WITH "Here the cutoff falls inside the last directory name, the fourth `ddd…d`, so the stray file lands one level up."
- REPLACE "This page names the qubes by role. The logs use the names the test gave the same two qubes." WITH "This page uses role names; the logs use the two test qubes' actual names."
- DELETE "The test account has no session."
- REPLACE "The handler is `cmd.exe /c whoami > <MARKER>`, so the marker file shows which account really ran it." WITH "The handler runs `cmd.exe /c whoami > <MARKER>` to record which account ran it."
- DELETE "Only Windows 11 Enterprise Evaluation was tested."
- REPLACE "With the PR the caller got back `original line` / `edited in Windows`, and `qvm-open-in-vm` exited 0." WITH "The caller got back `original line` / `edited in Windows`, and `qvm-open-in-vm` exited 0."
- REPLACE "In the test the peer qube first sends a folder that contains a link. The Windows qube then copies only its subfolder `fwd` back." WITH "The peer qube sends a folder containing a link. The Windows qube copies only its subfolder `fwd` back."
- REPLACE "Three throwaway qubes were used, one per daemon build. Each was started while its build was installed, so its daemon ran that build for the qube's whole life." WITH "Each of three throwaway qubes started with a different daemon build installed and ran that build throughout its lifetime."
- REPLACE "The connect message of case C is a `MSG_SERVICE_CONNECT`." WITH "Case C uses `MSG_SERVICE_CONNECT`."
- REPLACE "It passes with the PR in 0.36 s and fails with the fix reverted, again with `TimeoutError`." WITH "It passes in 0.36 s with the PR and times out again with `TimeoutError` after the revert."
- REPLACE "It passes with the PR and fails with the fix reverted, again with an empty ident." WITH "It passes with the PR and fails again with an empty ident after the revert."
- REPLACE "In the logs the name of the stock caller ends in `-cstock` and that of the PR caller in `-c257`. The name of the target ends in `-b`." WITH "Log name endings: `-cstock` for the stock caller, `-c257` for the PR caller and `-b` for the target."
- REPLACE "whose `git patch-id` is identical to that of the PR commit." WITH "with the same `git patch-id` as the PR commit."
- REPLACE "In the logs the name of the calling qube ends in `-reg` and that of the target qube in `-b`." WITH "In the logs the caller's name ends in `-reg` and the target's in `-b`."
- REPLACE "which checks each new rule with the policy parser before it writes the rule, and no longer changes the file mode." WITH "which checks each new rule with the policy parser before writing it and no longer changes the file mode."
- REPLACE "The commit for `main`, on which the unit tests ran, had the same tree as the head of the PR until the PR was revised on 15 December 2026." WITH "The `main` commit used for unit tests had the same tree as the PR head until the revision on 15 December 2026."
- REPLACE "Their final tree, `ce404c67`, is the tree of the single commit of 15 December, and that tree was tested end to end in a later record, run on 14 December" WITH "Their final tree, `ce404c67`, matches the single commit of 15 December. That tree was tested end to end on 14 December"
- REPLACE "The image shows the prompt in run 1, with the target typed. It is the full dom0 screen, and it looks the same in runs 2 and 3." WITH "The full dom0 screen shows the prompt with the target typed in run 1. It looks the same in runs 2 and 3."
- REPLACE "in the folder whose name ends in `-sequence`." WITH "in the folder ending in `-sequence`."
- REPLACE "The patch was not sent upstream, because a code review after the run, on 13 December 2026, found two problems in a scratch probe of the parser, not in a live run:" WITH "The patch was not sent upstream. A 13 December 2026 review after the run found two problems in a scratch parser probe, not a live test:"
- REPLACE "The two findings of the later review, described at the top." WITH "The two review findings described above."
- REPLACE "is the raw output of the test script. It also covers" WITH "contains the test script's output and also covers"
- REPLACE "## A note on the hashes in the log" WITH "## Hashes in the log"

### Reader

1. This updates 26 proof pages for Qubes OS networking, file handling, Windows Tools, qrexec and QubesDB. It explains what each test demonstrated, which revision it covered and whether the proposed fix is still under consideration.

2. Maintainers and users reading the older records could mistake results from an earlier revision for evidence that the current fix works. In particular, the original qrexec#261 record drew a conclusion about long command lines that its test didn't support.

3. The pages identify the tested revisions, link newer results, distinguish closed and unsent patches from open ones, and put the observed results and limitations alongside the supporting logs. They also correct earlier claims and add model disclosures.

4. Keeping the original evidence available lets readers check what actually ran. Linking newer records separately avoids attributing those results to code that changed afterwards.

5. I'd check that the revision links point to the right tests, that the reported PR states are accurate as of 18 December 2026, and that the corrected claims match the logs. I'd particularly check qrexec#261's distinction between standard input and command-line arguments, and QubesDB#88's replacement binary hashes. Why do some pages repeat the model credits after an existing per-step table?

6. I would have skipped these sentences, counting repeated wording once:

   - “The test measures pass or fail, not a timing or memory figure.”
   - “KSM was off, and the test measures pass or fail, not a timing or memory figure.”
   - “There is no KSM in dom0, and the test measures pass or fail, not a timing or memory figure.”
   - “`traces.md` groups the same traces by run in folded blocks.”
   - “`traces.md` holds the same traces as folded blocks.”
   - “The window titles show the names of the test qubes.”
   - “The Windows qube's name ends in `-win`.”
   - “All throwaway qubes were removed afterwards.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no “Testing and verification” fold in the supplied text. These pages are themselves the testing records. I'd open the linked logs for the corrected or disputed results rather than read every run.
