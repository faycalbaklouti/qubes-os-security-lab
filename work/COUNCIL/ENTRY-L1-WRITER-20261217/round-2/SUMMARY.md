# Council ENTRY-L1-WRITER-20261217, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut issue-title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 32 s |
| reader issue-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut issue-body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 39 s |
| reader issue-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut proof-README.md: openai/gpt-6.3-astra | 22 cuts applied, 1 not found | - | - | 47 s |
| reader proof-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## issue-title.txt

Cut text: `/srv/lanes/council/ENTRY-L1-WRITER-20261217/round-2/cut-issue-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE "the "

### Reader

1. A restricted sys-gui can assign PCI devices belonging to dom0 to qubes whose windows it displays. The title identifies this as a low-priority security issue.

2. A restricted sys-gui can make PCI assignments beyond its intended authority. This affects users who rely on those restrictions.

3. not stated

4. Not stated.

5. What restrictions are in place, which devices can sys-gui assign, and does the assignment give the receiving qube access to the hardware? Would the fix preserve legitimate device management?

6. None.

7. Yes. I’d want to see the configured permissions and evidence of what access the receiving qube actually gains. No testing section is visible in the title.

## issue-body.md

Cut text: `/srv/lanes/council/ENTRY-L1-WRITER-20261217/round-2/cut-issue-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Limited here is the setup described in #11323: no `admin-global-permissions` in the pillar of the interface qube." WITH "In #11323, limited means the interface qube's pillar omits `admin-global-permissions`."
- REPLACE "So the bug affects users who opted into sys-gui, or its GPU or VNC variant, and then removed the key." WITH "This affects users who enabled sys-gui or its GPU or VNC variant and removed the key."
- REPLACE "Shown with the stock packages: dom0 accepted the assignment and saved it in `qubes.xml`." WITH "With stock packages, dom0 accepted the assignment and saved it in `qubes.xml`."
- REPLACE "It accepted the same assignment with the key set to `ro`." WITH "It also accepted the assignment with `ro`."
- REPLACE "As #11323 puts it, in this setup the interface qube" WITH "According to #11323, a limited interface qube"
- REPLACE "The assignment keeps both options and is saved in `qubes.xml`." WITH "dom0 saves both options with the assignment in `qubes.xml`."
- REPLACE "The interface qube can also change the settings of `work`, such as its label." WITH "It can also change `work`'s settings, including its label."
- REPLACE "The pillar key only picks the global lines after them." WITH "The key selects only the global lines."
- REPLACE "Device calls check the policy only for the qube that gets the device, as discussed in #11323." WITH "Device calls check policy only for the receiving qube (#11323)."
- REPLACE "One run covered three parts: without the key, with `ro`, and the control." WITH "One run covered the unset key, `ro` and the control."
- REPLACE "The run used unique names for the test qubes on a shared system, and the excerpts below call them `test-gui` and `work`." WITH "The excerpts replace the unique qube names on the shared system with `test-gui` and `work`."
- REPLACE "Attaching the device to a running qube wasn't run either, but the policy engine allows it." WITH "The policy engine allowed attachment to a running qube, but we didn't test it live."

### Reader

1. A limited sys-gui still has permission to change the configuration of qubes it displays, including assigning dom0's PCI devices to them. The Salt formula restricts global permissions but grants local write access in every mode.

2. Users who remove `admin-global-permissions` from the sys-gui, GPU or VNC configuration are affected. A compromised interface qube can make persistent configuration changes despite the intended restriction. The PCI assignment also succeeded with `ro`. Actual device passthrough wasn't tested.

3. Not stated. This is a bug report asking which permissions to retain, rather than a proposed fix.

4. Not stated. The report explains why simply switching to `admin-local-ro` may be too restrictive: it also prevents shutdown.

5. Which operations does a working GUI session require? Should `ro` and an omitted key grant the same local permissions? I'd also check that applying the formula again preserves the restrictions.

6. I would have skimmed or skipped:
   - “main has the same lines.”
   - “Related to #11323.”
   - “Written with AI assistance: Claude Opus 5.5 found the bug and wrote this text, Gemini 4 Neon reproduced it and rated its priority, and GPT 6.3 Astra reviewed the text, with no step checked by hand.”

7. Yes. I'd want to see the evidence that the assignment persisted under both restricted configurations and which operations the read-only control blocked.

## proof-README.md

Cut text: `/srv/lanes/council/ENTRY-L1-WRITER-20261217/round-2/cut-proof-README.md` (22 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "Limited here means an interface qube such as `sys-gui` whose pillar has no `admin-global-permissions` key, the setup described on [QubesOS/qubes-issues#11323](https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918). The other limited setup sets that key to `ro`." WITH "The two limited setups omit `admin-global-permissions` from the pillar, as described in [QubesOS/qubes-issues#11323](https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918), or set it to `ro`."
- REPLACE "The shipped pillar sets `rwx`, which gives the interface qube full control by design, and both limited setups are opt-in." WITH "Both limited setups are opt-in. The default `rwx` grants full control by design."
- REPLACE "The Salt macro behind `sys-gui` and its GPU and VNC variants gives it more. It adds the interface qube" WITH "The Salt macro for `sys-gui` and its GPU and VNC variants adds the interface qube"
- REPLACE "The pillar key only picks the global lines after them" WITH "The key controls only the global rules"
- REPLACE "[live-run.sh](scripts/live-run.sh) ran three parts on one system, and [live-run.log](logs/live-run.log) is its complete transcript." WITH "[live-run.sh](scripts/live-run.sh) ran all three tests on one system ([full transcript](logs/live-run.log))."
- REPLACE "The interface qube sent every call from inside, with `qrexec-client-vm`." WITH "Every call ran from the interface qube via `qrexec-client-vm`."
- REPLACE "The excerpts on this page call the test interface qube `test-gui` and the qube it displays `work`. The log keeps the unique names that the shared test system needs." WITH "The excerpts use `test-gui` for the interface qube and `work` for the qube it displays. The log retains their unique names."
- REPLACE "In part 1 the script also asked the policy engine of the installed qrexec about three calls that it didn't run." WITH "Part 1 also checked three calls against the installed qrexec policy without running them."
- DELETE "Part 3 is a control run."
- DELETE "No GUI session ran with this change."
- REPLACE "The answers of the policy engine for calls that weren't run:" WITH "Policy decisions without executing the calls:"
- REPLACE "`work` was halted when the script asked to shut it down. `Request refused` is the answer of the qrexec policy, which decides before qubesd sees the call, so the state of the qube played no part." WITH "`work` was halted, but qrexec policy refused the shutdown before qubesd could check its state."
- DELETE "The system and the packages, from the start of the log:"
- REPLACE "The system is bare metal. KSM was off, and nothing here depends on timing or memory. No package was changed, and the macro file belongs to the installed package." WITH "KSM was off. The test doesn't depend on timing or memory. The installed package owns the macro file."
- REPLACE "The name has no pillar, so `admin-global-permissions` is missing, as in the limited setup of #11323." WITH "The test name has no pillar, so `admin-global-permissions` is absent."
- REPLACE "`work` has `test-gui` as its interface qube. That gives it the tag `guivm-test-gui`, which the policy lines match." WITH "Using `test-gui` as the interface qube gives `work` the `guivm-test-gui` tag that the policy matches."
- REPLACE "`test-x` is only the name that the refused create call asked for, and `default-dvm` is the default disposable template." WITH "The refused create call requested `test-x`. `default-dvm` is the default disposable template."
- REPLACE "`work` was never started with the device. So no device was passed through, and nothing here shows what a qube can do with one of dom0's devices." WITH "`work` never started with the device, so the test shows neither passthrough nor what a qube could do with the device."
- REPLACE "Attaching the device to a running qube wasn't run. The policy engine allows it (part 1)." WITH "Policy allowed attachment to a running qube, but the test didn't attempt it (part 1)."
- REPLACE "The in-qube part of the formula and a GUI session weren't run. The GPU and VNC variants call the same macro and weren't set up." WITH "The test ran neither the in-qube part of the formula nor a GUI session. It didn't set up the GPU or VNC variants."
- REPLACE "The run used the 4.3.19 package. `main` has the same lines, by reading the source." WITH "The test ran on 4.3.19. Source inspection confirmed the same lines on `main`."
- REPLACE "The table lists the model of each step, counted from the assistant messages in the session transcripts." WITH "Counts come from assistant messages in the session transcripts."

### Reader

1. **What is this about?**

   A limited `sys-gui` retains permission to change its own configuration and that of every qube it displays. On Qubes OS 4.3.2, dom0 accepted and saved PCI device assignments despite the intended restrictions.

2. **What goes wrong today, and for whom?**

   Users who omit `admin-global-permissions` or set it to `ro` can give a compromised interface qube more authority than intended. The default `rwx` configuration already grants full control by design. The test demonstrates persistent configuration changes, not actual PCI passthrough.

3. **What does the change do?**

   Not stated. The page documents a bug and a control experiment, not a proposed fix.

4. **Why this approach?**

   Moving the two policy entries to `admin-local-ro` isolates the source of the excess permissions. It also demonstrates why that change alone is insufficient: it blocks legitimate operations such as shutting down a qube, and the next Salt run would restore the original entries.

5. **What would you check or ask before merging?**

   - Which operations must a limited interface qube retain to support normal desktop use?
   - Is the intended restriction the same for an absent key and an explicit `ro` value?
   - Does the proposed fix preserve those operations in an actual `sys-gui` session, including after reapplying the Salt state?
   - Does it preserve the default `rwx` behavior and handle existing installations?

6. **Which sentences did I skim or would I have skipped?**

   - “Calls outside its scope were refused.”
   - “The log retains their unique names.”
   - “KSM was off.”
   - “The test doesn't depend on timing or memory.”
   - “The installed package owns the macro file.”
   - “The refused create call requested `test-x`.”
   - “`default-dvm` is the default disposable template.”
   - “The `qubesctl` lines keep its terminal color codes.”
   - “Counts come from assistant messages in the session transcripts.”
   - “Models used: finding and a first live check by Claude Opus 5.5, this run by Gemini 4 Neon, kind and priority judgement by Gemini 4 Neon, duplicate check, this page and the issue text by Claude Opus 5.5, review of the plan and of the issue text by GPT 6.3 Astra.”

   I also skimmed the repeated command blocks after reading the results table.

7. **Would I open “Testing and verification”?**

   Yes, if it were collapsed. I would want to establish whether the test used a real interface qube and whether the device was actually passed through. Both distinctions matter to the security claim. This rendering already exposes the evidence and limitations; the only collapsed section I see is “Models used for each step.”
