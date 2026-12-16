DELETE "The Qubes OS security updates in the table below fix several problems on this page. QSB-130, also in the table, fixes two other Xen bugs." because the table lists exactly which bugs each update fixes.
DELETE "The command above enables a repository that has it." because the preceding sentence says both dom0 testing repositories have the package.
REPLACE "The other undo steps were not tested, and each of them says so." WITH "All other undo steps are marked untested." because the shorter sentence preserves the testing limit.
REPLACE "If you can't update yet, two options of the driver gate two of the three bugs in the source code. The options `max_queues=1` and `hash_cache_size=0` gate the multicast race and the hash cache bug." WITH "If you can't update yet, `max_queues=1` and `hash_cache_size=0` gate the multicast race and the hash cache bug in the source code." because the first sentence previews the second.
DELETE "There is nothing to do here." because the heading and linked retraction already establish that the claim was withdrawn.
DELETE "There is nothing to do here either." because the retraction and explicit patch warning already tell readers what to do.
REPLACE "No qube triggered either in our tests on a Qubes host, so our tests demonstrated neither effect." WITH "No qube triggered either effect in our tests on a Qubes host." because the second clause repeats the test result.
DELETE "The table shows which configurations each advisory concerns." because the column heading already says this.
DELETE "The `xen-hypervisor` package 4.19.6-7 of Qubes OS 4.3 adds only XSA-543 to 4.19.6-6." because the preceding subsection gives the same version comparison.
DELETE "PVH qubes cannot reach it." because the preceding sentence already limits XSA-549 to HVM qubes.
REPLACE "These commands show the setup this section is about. Run them in your VPN qube. They change nothing, and they can't prove a VPN leak." WITH "Run these checks in your VPN qube. They change nothing and can't prove a VPN leak." because the heading already explains the purpose of the checks.
DELETE "This section tests your VPN qube and adds a kill switch in two layers." because the title and Step 2 heading already say this.
DELETE "The test steps and results are unchanged." because it describes the editing history rather than the firewall behavior.
REPLACE "Step 1 below tells you for certain whether you are affected, Step 2 is the workaround and Step 3 the check." WITH "Step 1 tells you whether you're affected." because the headings identify the workaround and verification steps.
REPLACE "A preloaded disposable is started ahead of time and waits until you need it. It keeps the firewall rules and tags that its disposable template had when it started." WITH "A preloaded disposable keeps the firewall rules and tags its disposable template had when it started." because the definition of preloading adds nothing to the explanation of stale rules.
DELETE "The steps below replace it." because the correction already identifies the ineffective command and the new instructions follow immediately.
DELETE "The commands below replace both." because the correction already explains why the old check and cleanup failed.
DELETE "Two unrelated dom0 checks share this section." because the heading names both checks and the next sentence says where to run them.
DELETE "The text `False` counts as true." because the preceding sentence states exactly what both PCI options do.
DELETE "Each subsection says how it was tested." because the introduction already explains how testing is reported.
DELETE "This is not a check of your system." because the paragraph ends by explicitly saying the tests do not scan a running Qubes installation.
DELETE "Each subsection says what its record covers." because the linked records and their individual scope notes already do this.
REPLACE "Where a fix exists, it is an open pull request, so until it ships, these checks and workarounds are what you can do." WITH "The available fixes are still open pull requests." because the section heading already identifies the checks and workarounds.
DELETE "You are affected if you run HVM qubes whose system has no Xen PV network driver." because the preceding paragraph already states that condition.
