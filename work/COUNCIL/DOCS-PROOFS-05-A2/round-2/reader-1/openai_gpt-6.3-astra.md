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
