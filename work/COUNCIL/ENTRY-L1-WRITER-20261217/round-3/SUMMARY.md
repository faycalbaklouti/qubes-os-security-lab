# Council ENTRY-L1-WRITER-20261217, round 3 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut issue-body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 40 s |
| reader issue-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut proof-README.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 45 s |
| reader proof-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## issue-body.md

Cut text: `/srv/lanes/council/ENTRY-L1-WRITER-20261217/round-3/cut-issue-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Shown with the stock packages: "
- REPLACE "It also accepted the assignment with `ro`." WITH "It also accepted it with `ro`."
- REPLACE "This is separate from #11416: it happens on a new limited setup, and its fix QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 changes only the global lines." WITH "Unlike #11416, this happens on a new limited setup. QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 fixes only the global lines."
- REPLACE "dom0 accepts the call (answer `0`). dom0 saves both options with the assignment in `qubes.xml`." WITH "dom0 accepts the call (answer `0`) and saves both options with the assignment in `qubes.xml`."
- REPLACE "The interface qube can also change the settings of `work`, such as its label." WITH "The interface qube can also change settings such as the label of `work`."
- REPLACE "The steps ran on bare-metal Qubes OS 4.3.2 with the stock packages, among them qubes-core-dom0 4.3.53 and qubes-core-qrexec-dom0 4.3.15." WITH "The steps ran on bare-metal Qubes OS 4.3.2 with stock packages including qubes-core-dom0 4.3.53 and qubes-core-qrexec-dom0 4.3.15."
- REPLACE "The excerpts replace the unique qube names on the shared system with `test-gui` and `work`." WITH "The excerpts use `test-gui` and `work` instead of the original qube names."

### Reader

1. A limited sys-gui still gets write access to its own configuration and to the qubes it displays. The formula restricts global permissions but grants local write access in every mode, even on a fresh installation.

2. An attacker controlling sys-gui can persistently assign dom0 PCI devices to itself or its displayed qubes and change their settings. This affects users who omit `admin-global-permissions` or set it to `ro`, including users of the GPU and VNC variants. The test demonstrated a saved assignment, not actual device passthrough.

3. No fix is proposed. Moving the two local rules to `admin-local-ro` by hand blocked the unwanted changes but also blocked shutdown.

4. The read-only rules were tried because the unconditional local write permissions cause the problem. Which permissions should replace them remains open.

5. Which operations does a limited sys-gui need during normal use? Should `ro` and an omitted key grant the same local permissions? I'd want a real GUI session tested with the proposed policy, including shutdown, and confirmation that reapplying the formula preserves the restrictions.

6. I skimmed these sentences:
   - “main has the same lines.”
   - “The device here is `00_14.2`:”
   - “Written with AI assistance: Claude Opus 5.5 found the bug, ran the steps and wrote this text, Gemini 4 Neon reproduced it and rated its priority, and GPT 6.3 Astra reviewed the text, with no step checked by hand.”

7. Yes. I'd want to see how closely the test interface qube matches an installed sys-gui and how the effective policy was verified in both limited configurations.

## proof-README.md

Cut text: `/srv/lanes/council/ENTRY-L1-WRITER-20261217/round-3/cut-proof-README.md` (17 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Both limited setups are opt-in. The default `rwx` grants full control by design." WITH "Both are opt-in. The default `rwx` grants full control by design."
- REPLACE "A device call checks the policy only for the qube that gets the device, not for the qube that owns it, so dom0's devices are included." WITH "Device policy checks the recipient, not the owner, so dom0's devices are included."
- REPLACE "The excerpts use `test-gui` for the interface qube and `work` for the qube it displays. The log retains their unique names." WITH "The excerpts call the interface qube `test-gui` and the qube it displays `work`. The log keeps their original names."
- REPLACE "Part 1 also checked three calls against the installed qrexec policy without running them." WITH "Part 1 checked three more calls against the installed qrexec policy without executing them."
- REPLACE " With the two lines in `admin-local-ro`, dom0 refused the assignment and the property change, but also `admin.vm.Shutdown`." WITH "Moving the two lines to `admin-local-ro` also blocked `admin.vm.Shutdown`."
- REPLACE "The state appends the two lines in every mode, so the next run of the formula would write them back." WITH "The next formula run would restore both lines in any mode."
- REPLACE "## The steps of the issue, run as written" WITH "## Reproducing the issue"
- REPLACE "[issue-steps.log](logs/issue-steps.log) is its transcript, which prints each step before its output." WITH "[issue-steps.log](logs/issue-steps.log) shows each step before its output."
- REPLACE "Only the qube names differ on this shared system, and the excerpts below use `test-gui` and `work` again." WITH "Only the qube names differ. The excerpts use `test-gui` and `work` again."
- DELETE "The last step and its output:"
- REPLACE "What dom0 holds afterwards, and `work` was never started:" WITH "The saved assignment (`work` never started):"
- REPLACE "The script removed both assignments, deleted both qubes and restored the four include files." WITH "The script removed both assignments and qubes and restored all four include files."
- REPLACE "The second run cleaned up the same way, and the end of its log shows the same checks." WITH "The second run's log ends with the same cleanup checks."
- REPLACE "the complete transcript of the run." WITH "full transcript."
- REPLACE "the script that wrote it." WITH "test script."
- REPLACE "the separate check after the run." WITH "independent cleanup check."
- REPLACE "the transcript of the second run." WITH "second run transcript."

### Reader

1. The proof shows that limiting a GUI qube's global administrative permissions still leaves it with local write access to itself and the qubes it displays. On Qubes OS 4.3.2, that access was enough to save assignments of dom0's PCI devices. The tests demonstrated persistent configuration changes, not actual hardware access.

2. Users who omit `admin-global-permissions` or set it to `ro` can still have a compromised GUI qube change device assignments for the qubes it displays. The default `rwx` configuration grants full control intentionally.

3. Not stated. Moving the two policy entries to `admin-local-ro` was a control experiment, not a proposed fix.

4. Not stated for a fix. The control experiment isolates the effect of the local permissions and shows why simply making them read-only would also prevent legitimate shutdown requests.

5. I'd ask which operations a limited GUI qube must retain, particularly starting and shutting down displayed qubes. I'd want a proposed fix tested with a real GUI session, including normal use and a subsequent Salt run. I'd also confirm whether the intended restrictions apply equally to the omitted key and `ro`.

6. I would have skimmed the long command transcripts after reading the results table. I would have skipped these sentences:

   - “The log keeps their original names.”
   - “Only the qube names differ.”
   - “The excerpts use `test-gui` and `work` again.”
   - “KSM was off.”
   - “The second run's log ends with the same cleanup checks.”
   - “It runs [step1.sh](scripts/step1.sh), [step2.sh](scripts/step2.sh), [step3.sh](scripts/step3.sh) and [step4.sh](scripts/step4.sh), the four steps of the issue with the qube names of the shared system.”

7. There is no collapsed “Testing and verification” section on this page. I'd open one if it contained the results table and test limitations. Those tell me what was actually demonstrated and which questions remain before considering a fix.
