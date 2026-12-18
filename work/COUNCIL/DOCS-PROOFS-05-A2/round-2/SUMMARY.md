# Council DOCS-PROOFS-05-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 36 cuts applied, 0 not found | - | - | 96 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 67 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-05-A2/round-2/cut-docs.patch` (36 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The PR head tested is" WITH "Tested PR head:"
- REPLACE "holds the same traces as folded blocks, one per run." WITH "groups the same traces by run in folded blocks."
- REPLACE "Raw logs: [`run.log`](run.log) is the raw output." WITH "Raw logs: [`run.log`](run.log)."
- REPLACE "Raw logs: [`run.log`](run.log) and [`run-extra.log`](run-extra.log) are the raw output." WITH "Raw logs: [`run.log`](run.log) and [`run-extra.log`](run-extra.log)."
- REPLACE "With #705 the forward chain has `policy drop`. Its two accept rules are" WITH "The two accept rules under `policy drop` are"
- REPLACE "Veth pairs, a bridge and namespaces emulate them, as described above." WITH "Veth pairs, a bridge and namespaces emulate them."
- DELETE "The sha256 sums matched in every integrity transfer."
- REPLACE "Each round runs both clients one after the other and alternates which goes first." WITH "Each round runs the clients sequentially, alternating which goes first."
- REPLACE "There are no screenshots. The applet has no visible window or tray icon while there are no print jobs, so the process list is the evidence." WITH "With no print jobs, the applet shows no window or tray icon, so the evidence is the process list, not screenshots."
- REPLACE "says that the revision ships the same `vm-systemd/mount-dirs.sh` change as the head tested here, and that only the unit test was written again." WITH "says the revision keeps the tested `vm-systemd/mount-dirs.sh` change and rewrites only the unit test."
- REPLACE "In the logs the name of the client ends in `-cl` and that of the upstream qube in `-up`." WITH "In the logs, client names end in `-cl` and upstream qube names in `-up`."
- REPLACE "OLD is the server at 192.0.2.53, and NEW is the one at 198.51.100.53." WITH "OLD is 192.0.2.53 and NEW is 198.51.100.53."
- REPLACE "After the template was upgraded to the package built from the PR," WITH "After the template upgrade to the PR build,"
- REPLACE "A review before posting held it for rework on 13 December 2026, and that is still its state on 18 December 2026." WITH "A review held it for rework on 13 December 2026. It remains on hold on 18 December 2026."
- REPLACE "What the `dnat-dns` chain and `tcpdump` showed behind each result:" WITH "`dnat-dns` and `tcpdump` results by scenario:"
- DELETE "The RPM was not rebuilt, and a Debian template was not tested."
- REPLACE "With the change, forwarding waits for the firewall and comes up without anyone touching it." WITH "With the change, forwarding starts automatically once the firewall is ready."
- REPLACE "Steps 1 to 5 are the steps of `f2-final-mkw`." WITH "Steps 1 to 5 come from `f2-final-mkw`."
- REPLACE "It gives the same results as the proposed change in every case above except one." WITH "Its results differ from the proposed change in one case."
- DELETE "The changed line was applied to the installed file."
- REPLACE "The `Exec=` line of that file writes the output of `id` to a marker file in the home of the target, and the script then checks for the marker." WITH "The `Exec=` line writes the output of `id` to a marker in the target's home directory. The script checks for that marker."
- REPLACE "The point is that it no longer runs as SYSTEM or as another user." WITH "It no longer runs as SYSTEM or another user."
- REPLACE "The Windows qube is the one whose name ends in `-win`." WITH "The Windows qube's name ends in `-win`."
- REPLACE "The maintainer approved head `5c563688`, the head tested here, on 10 December 2026" WITH "The maintainer approved the tested head `5c563688` on 10 December 2026"
- REPLACE "This is the version that follows the maintainer's review of 10 December 2026 on the PR:" WITH "This version follows the maintainer's review of 10 December 2026:"
- REPLACE "So the question is left to the QWT maintainer as an issue rather than a PR:" WITH "The issue asks the QWT maintainer:"
- DELETE "A build with both fixes reverted behaved like stock."
- REPLACE "The caller exited with `caller exit=255` on all three builds." WITH "All three builds logged `caller exit=255`."
- REPLACE "The table shows the second concurrent 1 MiB call, with the gntalloc limit at 1024." WITH "Second concurrent 1 MiB call, gntalloc limit 1024:"
- REPLACE "dom0 kernel 6.18.64-1.qubes.fc41, qube kernel 6.18.64-1.qubes.fc41" WITH "dom0 and qube kernel 6.18.64-1.qubes.fc41"
- REPLACE "whose name plus argument exceeds about 4 KiB in length." WITH "whose name plus argument exceeds about 4 KiB."
- REPLACE "The dom0 policy for the test names only the test qubes. It is shown here with a placeholder for the name of the calling qube:" WITH "The dom0 policy names only the test qubes. The caller's name is a placeholder:"
- REPLACE "After an `ask` prompt or an `allow target=` redirect the two can differ. Then one of two things happens:" WITH "After an `ask` prompt or an `allow target=` redirect, the targets can differ in two ways:"
- REPLACE "The check of each item:" WITH "Checks by item:"
- REPLACE "None of the four re-saves the file with the outside includes, so they don't test the second finding of the review." WITH "None re-saves the file with outside includes, so the second review finding remains untested."
- DELETE "The hashes of `/proc/<PID>/exe` match the `qubesdb-daemon` binaries inside the base and PR RPMs."

### Reader

1. This updates 26 test records for the Qubes Linux and Windows agents, qrexec and QubesDB. It distinguishes the revisions actually tested from later revisions, records which proposals were closed or withheld, and explains what the results establish.

2. Maintainers can mistake a successful test of an earlier revision for evidence that the current revision works. In qrexec#261, for example, the original test passed with both ends patched, but a later test found that an unpatched target lost qrexec connectivity.

3. The revised pages identify the tested commit, link to newer test records where available, and put the observed results and limitations alongside the original logs. They also correct earlier conclusions and explain why some patches were not submitted.

4. Keeping the original runs separately makes the evidence auditable. Readers can see whether a later revision changed only the commit message, retained the tested code or introduced a change that needed another live test.

5. I would check that the revision links lead to the stated commits and that the reported results match the logs. Three passages deserve particular attention:
   - In qrexec#262, does “not root-only as the PR text says” refer to the earlier description? The page says the current revision no longer changes the file mode.
   - In qrexec#263, how was the final tree of the 16 December revision tested on 14 December? Was the tree identical before the commits were split?
   - In the firewall startup record, is the statement that the audit opens upstream items only for security fixes still accurate? The special-target record describes a different criterion involving existing user reports.

6. I would have skimmed these repeated or incidental sentences after their first occurrence:

   - “KSM was off, and the test measures pass or fail, not a timing or memory figure.”
   - “KSM was on at the outer host.”
   - “The test measures pass or fail, not a timing or memory figure.”
   - “There is no KSM in dom0, and the test measures pass or fail, not a timing or memory figure.”
   - “`traces.md` holds the same traces as folded blocks, one per run.”
   - “`traces.md` holds the same traces as folded blocks.”
   - “The window titles show the names of the test qubes.”
   - “All throwaway qubes were removed afterwards.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.”
   - “Written with AI assistance.”

7. There is no collapsed section titled “Testing and verification” in this text. The proof pages already show the results and limitations. I would open the firewall startup tables for the automatic restart and intentional stop cases, because those results explain why the simpler alternative was rejected.
