# Council FINDINGS-FUZZ-R2-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-pages.patch: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 70 s |
| reader docs-pages.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 62 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-pages.patch

Cut text: `/srv/lanes/council/FINDINGS-FUZZ-R2-A2/round-2/cut-docs-pages.patch` (22 cuts applied, 0 not found in the text).

### Cuts

- DELETE "A reader can re-run them from the published files (the qtest scripts, the verification scripts with their hex-dumped inputs, the dom0 reproducer and the patches). The campaigns themselves can be restarted from the published harness scripts, but their corpora, the GUI worker logs and the binary artifacts aren't published, and the qube-side logs of F3 are transcriptions."
- REPLACE "Three fuzzing campaigns on 13 December 2026 fed about 880 million inputs to the code that handles data from other qubes: the QEMU device models of the HVM stubdomain, the qrexec and qubesdb parsers in dom0 with the libxenvchan ring, and the GUI daemon and the GUI agent." WITH "Three campaigns on 13 December 2026 fed about 880 million inputs to code that handles data from other qubes."
- REPLACE "Each verdict rests on the campaign's own harness runs, and for the qrexec client hang also on the campaign's own live runs in a test system." WITH "Each verdict rests on the campaign's own harness runs. Only the qrexec client hang was also tested live."
- DELETE "The campaign hit it twice, once on each Qubes build."
- REPLACE "The shipped `qubes-guid` asserts in `do_shm_update()` that a window's coordinates stay within the limits that `handle_configure_from_vm()` clamps them to." WITH "The shipped `qubes-guid` asserts that window coordinates stay within the limits it enforces on configure requests."
- REPLACE "The buffer can't drain because its descriptor is closed, and no exit code arrives because the remote is gone, so the loop keeps calling `ppoll()` with its 10 s timeout." WITH "With the descriptor closed and the remote gone, neither condition can hold. The loop calls `ppoll()` every 10 s."
- REPLACE "The packages themselves (RPMs) are not included." WITH "RPMs aren't included."
- DELETE "Each campaign log header records the hash of the binary it ran."
- REPLACE "The verdicts of all seven findings of the round are on the [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md) page." WITH "The [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md) give all seven verdicts."
- REPLACE "A limited campaign that finds nothing is negative evidence, not proof." WITH "A clean run doesn't prove the absence of bugs."
- REPLACE "Only this audit wrote and tested the fix. Nobody independently reviewed it." WITH "The audit alone wrote and tested the fix. No independent review."
- REPLACE "The fix was tested by the audit alone. No second party has reviewed it." WITH "Only the audit tested the fix. No independent review."
- DELETE "Advisory 09 covers other bugs of the same file. This one isn't among them."
- REPLACE "Only the statistics file and campaign log remain. The worker logs weren't kept." WITH "Only the statistics file and campaign log remain."
- DELETE "A window-creation message that the GUI daemon rejects leaks the 88-byte record of that window."
- DELETE "Nothing else was changed."
- REPLACE "A later pass on the same host rechecked the campaign. It recounted the signatures," WITH "A later pass on the same host recounted the signatures,"
- REPLACE "The binaries are listed with their hashes in" WITH "Binary hashes are in"
- REPLACE "The campaign pass attached gdb to the three hung wave 3 workers at about 04:17 UTC:" WITH "At about 04:17 UTC, gdb showed that all three wave 3 workers had hung:"
- DELETE "The reproducers were written afterwards from that state."
- REPLACE "The IDE code would have to choose here: wait for that other request, or cancel the waiting one and accept the partial transfer that the function's comment wants to avoid. The IDE maintainers must choose, so no patch is proposed." WITH "The IDE maintainers must decide whether to wait for the other request or cancel the waiting one and accept the partial transfer the function's comment warns against. No patch is proposed."
- REPLACE "`ehci_execute()` checks the PID before it uses it and treats a bad one like its other guest errors: it returns -1, so `ehci_advance_state()` resets the controller, as for other guest errors." WITH "`ehci_execute()` checks the PID before use and returns -1 for a bad one, so `ehci_advance_state()` resets the controller as for other guest errors."

### Reader

1. Three fuzzing campaigns tested how Qubes OS handles data from other qubes, covering QEMU, qrexec, qubesdb, libvchan and the GUI. They found seven low-priority problems across roughly 880 million inputs, with no demonstrated security impact. The audit documents the findings, proposed fixes and limits of the evidence.

2. An HVM can crash or hang its own device model. A qrexec client can hang after its local reader and remote qube disappear. The upstream qubesdb fuzzer never reaches the parser it is supposed to test. The GUI bugs can make a qube lose its windows, send uninitialized bytes from its agent or leak a small allocation in its daemon.

3. It adds an audit overview and supporting proof pages with affected versions, explanations, reproductions, before-and-after results and links to patches. It also corrects several claims from the original campaigns. The documentation itself doesn't change the shipped software.

4. The findings stay in the tracker because none demonstrated a security impact and nobody had reported them. Separate proof pages let readers inspect individual findings without working through every campaign log.

5. I'd ask for these corrections before merging:

   - Remove the 19 duplicate copies of the final two sentences under “Not covered.”
   - Correct the F5 evidence column. It says the campaign's own patch was verified the same way as advisory 23's patch, but the detailed results say it wasn't tested on the 22 campaign artifacts.
   - Reconcile the opening claim that nothing else triggered a sanitizer report with the known bugs and suppressed checks described later.
   - Clarify the F2 scope. The summary limits exposure to standalone HVMs without PV drivers, while the proof also includes the period before other HVMs unplug their emulated disks.
   - Check that the linked evidence supports each claim of reproducibility, particularly where original artifacts are missing or logs are transcriptions.

6. I skipped the remaining 19 copies of each of these sentences:

   > A reader can re-run them from the published files (the qtest scripts, the verification scripts with their hex-dumped inputs, the dom0 reproducer and the patches).

   > The campaigns themselves can be restarted from the published harness scripts, but their corpora, the GUI worker logs and the binary artifacts aren't published, and the qube-side logs of F3 are transcriptions.

   I also skimmed these recurring sentences after their first appearance:

   > The export tool added a `Co-authored-by` trailer that anyone taking the patches should drop.

   > A limited campaign that finds nothing is negative evidence, not proof.

   > Only this audit wrote and tested the fix.

   > Nobody independently reviewed it.

   > Nothing else was changed.

   > Written with AI assistance.

7. There's no “Testing and verification” section to open. I'd follow the F5 proof link first to resolve the conflicting descriptions of what was tested, then the F3 proof because it's the only finding reproduced on a live Qubes system.
