1. This is a corrected status report on 98 security findings from the Qubes OS audit. It groups outstanding findings by priority and tells maintainers which fixes are under review, which reports have received a response and which have yet to be filed.

2. The previous list contained incorrect or outdated information, so maintainers couldn't reliably tell which findings still needed attention. The individual findings describe risks to Qubes users and users of related projects, although the low-priority section gives only references.

3. The report replaces the earlier list with statuses rechecked on 17 December. It distinguishes fixes merged but not released from the 11 findings counted as fixed upstream. It proposes no code change.

4. The earlier list was inaccurate. Sorting by priority lets maintainers see the most urgent outstanding findings first, and the references let them check individual reports.

5. What qualifies as “fixed upstream” rather than “merged but not released”? The closing sentence mentions two builder fixes that merged on 16 December without saying whether they shipped. I'd also ask when the pause on new reports ends and which of the 16 unreported findings need a decision.

6. I would have skimmed these sentences:

   > Around 02:30 UTC on 17 Dec, we rechecked every item against GitHub, mailing lists, our mail and each project's code.

   > We sent these security reports on 10–12 and 16 Dec, before assigning priorities.

   I'd also have skipped the long list of 17 low-priority references without descriptions.

7. No. There is no “Testing and verification” section, and this is a status report rather than a proposed fix. I'd open the linked evidence for any finding whose status I needed to verify.
