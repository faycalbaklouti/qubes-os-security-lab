# Council DOCS-WORKAROUNDS, round 14 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut WORKAROUNDS.md: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 65 s |
| reader WORKAROUNDS.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 52 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 14, so hold the item for the orchestrator with the reader's gaps.

## WORKAROUNDS.md

Cut text: `/srv/lanes/council/DOCS-WORKAROUNDS/round-14/cut-WORKAROUNDS.md` (24 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The Qubes OS security updates in the table below fix several problems on this page. QSB-130, also in the table, fixes two other Xen bugs."
- DELETE "The command above enables a repository that has it."
- REPLACE "The other undo steps were not tested, and each of them says so." WITH "All other undo steps are marked untested."
- REPLACE "If you can't update yet, two options of the driver gate two of the three bugs in the source code. The options `max_queues=1` and `hash_cache_size=0` gate the multicast race and the hash cache bug." WITH "If you can't update yet, `max_queues=1` and `hash_cache_size=0` gate the multicast race and the hash cache bug in the source code."
- DELETE "There is nothing to do here."
- DELETE "There is nothing to do here either."
- REPLACE "No qube triggered either in our tests on a Qubes host, so our tests demonstrated neither effect." WITH "No qube triggered either effect in our tests on a Qubes host."
- DELETE "The table shows which configurations each advisory concerns."
- DELETE "The `xen-hypervisor` package 4.19.6-7 of Qubes OS 4.3 adds only XSA-543 to 4.19.6-6."
- DELETE "PVH qubes cannot reach it."
- REPLACE "These commands show the setup this section is about. Run them in your VPN qube. They change nothing, and they can't prove a VPN leak." WITH "Run these checks in your VPN qube. They change nothing and can't prove a VPN leak."
- DELETE "This section tests your VPN qube and adds a kill switch in two layers."
- DELETE "The test steps and results are unchanged."
- REPLACE "Step 1 below tells you for certain whether you are affected, Step 2 is the workaround and Step 3 the check." WITH "Step 1 tells you whether you're affected."
- REPLACE "A preloaded disposable is started ahead of time and waits until you need it. It keeps the firewall rules and tags that its disposable template had when it started." WITH "A preloaded disposable keeps the firewall rules and tags its disposable template had when it started."
- DELETE "The steps below replace it."
- DELETE "The commands below replace both."
- DELETE "Two unrelated dom0 checks share this section."
- DELETE "The text `False` counts as true."
- DELETE "Each subsection says how it was tested."
- DELETE "This is not a check of your system."
- DELETE "Each subsection says what its record covers."
- REPLACE "Where a fix exists, it is an open pull request, so until it ships, these checks and workarounds are what you can do." WITH "The available fixes are still open pull requests."
- DELETE "You are affected if you run HVM qubes whose system has no Xen PV network driver."

### Reader

1. This is a guide for Qubes OS 4.3.2 users who want to check whether known problems affect their systems and what they can do about them. It starts with official updates, then covers individual workarounds, their limitations and how to undo them.

2. Several protections can fail without the user noticing. Named disposables can lose firewall rules, VPN users can send traffic outside the tunnel, and a qube can keep recording after the microphone appears detached. Other problems affect only particular hardware, optional software or configurations. Each section identifies the affected users.

3. The guide gives users commands to check their exposure, apply a workaround and verify the result. It distinguishes released fixes from proposed patches, identifies withdrawn advice and explains which steps were actually tested. What changed relative to the previous revision is not stated.

4. Official updates fix some problems outright. Others have no released fix, and some proposed workarounds have side effects or lack live testing. The guide gives readers enough information to decide whether to change their configuration or wait.

5. I'd check these points before merging:
   - Section 2 puts the workaround and its undo in the same command block. A reader who copies the whole block immediately removes the protection.
   - Several checks suppress errors and then ask readers to repeat the commands without suppression. Why not show errors in the first place? Section 0A even changes `kernelopts` after a potentially failed read.
   - Sections 8 and 21.2 send readers back and forth between two VPN procedures. Can someone using a named disposable or `custom-persist` follow one complete sequence without accidentally changing other qubes?
   - Section 25.3 checks that traffic disappears from the old net qube. Does the verification also establish that traffic reaches the new one?
   - Do the package versions, repository availability and open PR statuses still match the linked records?

6. I skimmed or would have skipped these sentences:

   - “Each section has only the parts that apply to it, in this order: Am I affected?, Workaround, Verify, Undo and Permanent fix.”
   - “We closed our duplicate `#228`.”
   - “None of the advisories in this table credits us.”
   - “That shows the new check at work.”
   - “Two notes on spelling.”
   - “Three configuration traps from the audit of 3 December 2026.”
   - “Four configuration traps from the audit of 124 repositories on 4 December 2026.”
   - “None is in the Qubes threat-model folder.”
   - “These checks belong to advisories 45 to 50.”
   - “Since 8 December 2026, 18.2 belongs to `08-MEDIUM` instead.”
   - “It re-runs the model tests of this repository.”
   - “The chain suites are `lane-19` to `lane-27`.”
   - “The mechanisms are `M1` to `M12`.”
   - “Three separate items from 10 December 2026.”
   - “Six separate items from 11 December 2026.”
   - “The first version wrote a mirror address that failed.”

7. There is no collapsed section titled “Testing and verification”. I would open the linked test records for workarounds that change firewall policy, authentication or stored keys. For those, I want to see that normal use still worked afterwards and that the recovery instructions were tested.
