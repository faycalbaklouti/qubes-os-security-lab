# Council FINDINGS-ENTRY-POINTS-20261217, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 30 cuts applied, 0 not found | - | - | 73 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 61 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-ENTRY-POINTS-20261217/round-1/cut-docs.patch` (30 cuts applied, 0 not found in the text).

### Cuts

- DELETE "A test on Qubes OS 4.3.2 with the stock packages showed it."
- REPLACE "The shipped pillar sets `rwx`, which gives the GUI domain full control by design, so a GUI domain with the default setup is not affected." WITH "The default `rwx` setup is unaffected because it grants full control by design."
- REPLACE "Which local rights a limited GUI domain should keep is a design question for the maintainers." WITH "The maintainers must decide which local rights to keep."
- REPLACE "This page is about the local rights, which neither of them covers." WITH "Neither covers local rights."
- REPLACE "In the test, the GUI domain was a throwaway qube named `test-gui` that held the policy of the installed formula, and `work` was a qube it displayed:" WITH "The throwaway qube `test-gui` used the installed formula's policy and displayed `work`:"
- REPLACE "The only tested workaround is the control run of the test, and it has a cost." WITH "Only the control setup was tested as a workaround."
- REPLACE "The test reached the same state by restoring the include files and adding the two lines, so these commands were not run as written." WITH "The test restored the include files and added the two lines instead of running these exact commands."
- DELETE "No fix exists."
- DELETE "The test qube held the formula's policy without being a `sys-gui` built by it."
- DELETE " `main` has the same lines."
- REPLACE "Two security findings came out, both rated low." WITH "Both security findings were rated low."
- REPLACE "Each area had two passes. The first listed and reviewed the entry points and tested what it found. The second reran the tests where it could and tried to refute every claim. The second pass of the GUI, audio and input area had not finished when this page was written." WITH "Each area had an initial review and a verification pass that tried to refute every claim. Verification of GUI, audio and input was still underway."
- REPLACE "An entry point counts as reviewed earlier when this audit's records show that its code was read at file and line, tested or traced. A mention in a list didn't count." WITH "An earlier review counted only if records showed a line-level code review, test or trace."
- REPLACE "Many of those were read again for code that changed since, for example 49 Admin API handlers for the changes on `main`." WITH "Changed code was reviewed again, including 49 Admin API handlers on `main`."
- REPLACE "The first pass and the verification pass of this result ran on the same model family, so a review by a second family is still owed." WITH "Both passes used the same model family. Review by another family is pending."
- REPLACE "None of these crosses a boundary under the Qubes threat model. Most of them affect only availability, which Qubes OS doesn't count as security." WITH "None crosses a Qubes security boundary. Most affect only availability, which the threat model excludes."
- REPLACE "dom0's panel lists the windows that don't fit on it in an overflow menu, and grouped windows in a group menu." WITH "The panel shows excess windows in the overflow menu and grouped windows in the group menu."
- REPLACE "This rests on source reading, because no 4.4 system was reachable for the test that evening." WITH "Source review only: no 4.4 system was reachable for testing."
- REPLACE "No new bug came out of this area. These notes are already known, or have no effect:" WITH "No new bugs. These findings were already known or have no effect:"
- DELETE "Some recorded items are unchanged."
- DELETE "This run adds that icons survive from call to call, and the live numbers."
- DELETE "The first pass proposed `bug:mid`, and the verification pass rated it `bug:low`, like earlier availability bugs that a qube can trigger."
- DELETE "The verification pass found this in a handler that the first pass had marked clean."
- REPLACE "The check also looks at the features of the net qube of the audio qube." WITH "It also checks the audio qube's net qube for those features."
- REPLACE "When an assignment is changed, the same code fires the event first, as it should." WITH "For assignment changes, the same code fires the event first."
- DELETE "Three leads turned out to be reports this audit had already filed:"
- DELETE "The details are below the table."
- DELETE "The netback result in more detail: "
- REPLACE "These entry points had no earlier line-by-line record. They were read now and hold up." WITH "These entry points had no previous line-by-line review on record."
- REPLACE "Video Companion's screen share, which takes no input from the caller, and `sdwdate-gui.ConnectCheck`, which doesn't either." WITH "Neither Video Companion's screen share nor `sdwdate-gui.ConnectCheck` takes input from the caller."

### Reader

1. **What is this about?**

   Six audits examined 377 entry points into trusted Qubes OS components. The report identifies two low-severity security findings and several functional bugs, and a separate advisory explains why a GUI domain configured with limited permissions can still change device assignments.

2. **What goes wrong today, and for whom?**

   Users who configure a limited GUI domain on Qubes OS 4.3.2 may give it more authority than they intended. A compromised GUI domain can change settings and persist PCI device assignments for itself and the qubes it displays. Actual device passthrough was not demonstrated.

   On development builds of Qubes OS 4.4, any qube can learn when unrelated qubes shut down and their domain IDs. Qubes OS 4.3 is unaffected by this second finding.

3. **What does the change do?**

   It adds an audit report and advisory 92. The advisory describes the affected configurations, provides a check and a temporary workaround, and explains what functionality the workaround sacrifices. Neither document changes Qubes OS itself.

4. **Why this approach?**

   The maintainers need to decide which local permissions a limited GUI domain should retain. The tested restriction also prevents legitimate operations such as shutting down displayed qubes. The audit records lesser bugs separately because maintainers prefer user-reported problems over non-security issues found through code review.

5. **What would you check or ask before merging?**

   - Reconcile the coverage figures. The Xen row counts three unreviewed entry points but names five exclusions. The qrexec row includes the separately reviewed Admin API among its nine exclusions. How do these fit the statement that all 14 remaining entries are unreachable or have no implementation?
   - Confirm whether the 231 earlier reviews were all line-by-line reviews. The methodology also accepts a test or trace as evidence.
   - Resolve the conflicting statements about verification being complete and GUI, audio and input verification still being underway.
   - Check whether the maintainers intend `ro` to restrict local permissions. The advisory acknowledges that this remains an open question, but the opening presents both configurations as equally established violations.
   - Check the workaround commands as written, including repeated application, and verify that an actual GUI session remains usable.
   - Check the pending independent review and supporting evidence for the 4.4 finding before presenting it as confirmed.

6. **Which sentences did you skim or would you have skipped?**

   - “See the [proof page][proof] for the scripts and logs, and the [audit notes][notes] for the other findings of that day.”
   - “Neither covers local rights.”
   - “The Xen list also compared the 4.3 and 4.4 patch queues, which earlier work had reviewed.”
   - “The proof page and the issue are in preparation, and an advisory page will follow them.”
   - “That is the maintainers' call.”
   - “That keeps the keyboard's LEDs in step, by design.”
   - “The new numpy conversion adds nothing to either.”
   - “These entry points had no previous line-by-line review on record.”

   I also skimmed the package and commit inventory, the repeated technical references in advisory 92, and most of the “Checked and found clean” inventory. Those are useful references when checking a particular component.

7. **Would you open “Testing and verification”? Why or why not?**

   There is no section with that title in the supplied rendering. I would open the linked proof page and the collapsed 4.4 traces. I want to distinguish the permissions demonstrated on a live system from those inferred from policy, and check the evidence for the second finding while its independent review is pending.
