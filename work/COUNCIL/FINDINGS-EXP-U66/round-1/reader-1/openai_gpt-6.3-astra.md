1. This updates the advisory for the community OpenBSD 8.0 template after two live tests of tester drop 2. It confirms that the missing security patches and disabled update check persist, documents seven other findings, and corrects several conclusions from the first run.

2. People who follow the tester guide for either drop can end up running OpenBSD qubes without security patches and without a prompt to install them. One missing patch fixes a DNS resolver buffer overflow that an untrusted net qube could try to exploit. The audit did not demonstrate exploitation.

3. It replaces predictions based on the drop 2 image with live results where available, adds the audit notes and supporting evidence, updates the existing proof pages, and records the upstream report. It doesn't change the template itself.

4. The second run checks which findings hold on another system and narrows claims that the first run's evidence didn't support. Keeping the missing patches and failed update check in one report makes sense because the latter explains why testers get no reminder to install the former.

5. Before merging, I'd ask:

   - Why did `syspatch -c` offer 17 patches in drop 2 versus 35 in drop 1? The distinction matters when reading the release notes.
   - Does “nothing prompts that update” go beyond what was checked? The audit confirms the missing update flag but says nobody observed the widget.
   - Why does the audit say no result depends on timing when the installation finding concerns a 120-second timeout and the two runs had different recovery outcomes?
   - Can the drop 1 notes reconcile “This audit publishes findings 2 to 8 here only” with the next sentence saying finding 2 was included in the public report?
   - Can the findings table distinguish the suspected USB race from the reproduced bugs more clearly?

6. I would have skipped these sentences:

   - “Tester drop 2 followed drop 1 by a day.”
   - “The project had released only the two OpenBSD tester drops.”
   - “Rows 1 to 3, 6 and 7 continue drop 1 findings.”
   - “A second run on another system challenged the findings.”
   - “Both runs removed their qubes and the template afterwards.”
   - “The sound and USB code didn't change between the two drops, so these results probably hold for drop 1 too.”
   - “So these live results probably hold for drop 1's sound and USB code too, but drop 1 itself was not run.”
   - “The drop 2 logs were prepared as the drop 2 notes say.”

7. There is no “Testing and verification” fold in the supplied text. If there were one, I'd open it to check the two patch counts, the evidence for the missing update notification, and whether the workaround was actually tested on drop 2. The last distinction matters because the advisory recommends an update that only ran on drop 1.
