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
