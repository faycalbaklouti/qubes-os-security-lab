REPLACE "This page is not an official Qubes Security Bulletin or Xen Security Advisory, and neither is any other advisory in this repository." WITH "No advisory in this repository is an official Qubes Security Bulletin or Xen Security Advisory." because the repository-wide statement includes this page.
REPLACE "This page is not an official Qubes Security Bulletin, and neither is any other advisory in this repository." WITH "No advisory in this repository is an official Qubes Security Bulletin." because the same shorter notice works across all seven reports.
REPLACE "This page does not claim that code execution is impossible. It only states that no way to reach it was identified or demonstrated." WITH "No way to execute code was identified or demonstrated, but that doesn't rule it out." because the distinction between absence of evidence and impossibility needs only one sentence.
REPLACE "This read-only check in dom0 does not trigger the bug and changes nothing:" WITH "This read-only check in dom0 does not trigger the bug:" because read-only already means it changes nothing.
REPLACE "It is for source trees up to `v4.3.18` (`<= v4.3.18`)." WITH "It is for source trees up to and including `v4.3.18`." because the version limit appears twice.
REPLACE "The patch exists for `main` and for `release4.3`:" WITH "Patches for `main` and `release4.3`:" because the linked files immediately follow.
REPLACE "The standalone patch exists for `main` and for `release4.3`:" WITH "Standalone patches for `main` and `release4.3`:" because the linked files immediately follow.
DELETE "Nothing warns you." because the preceding sentence already says the fallback is silent.
DELETE "There were two series of runs." because the next sentences explicitly distinguish the first and second series.
DELETE "Three binaries were tested:" because the table immediately lists all three binaries and their hashes.
DELETE "The qube read in one of two modes." because the next two sentences name and describe both modes.
DELETE "There were four scenarios:" because the four-row table immediately follows.
REPLACE "The next two tables compare stock `v4.3.20` with the same version plus the minimal patch `01`, the change of the pull request." WITH "Both tables compare stock `v4.3.20` with that version plus the pull request's minimal patch `01`." because the comparison needs only one description of the patch.
REPLACE "The first table gives two latencies: until the detach was handled, and until `/audio-input/<vm>=0`." WITH "Latencies: time to handle the detach and time to `/audio-input/<vm>=0`." because the table's position is obvious but the order of measurements matters.
REPLACE "The second table says whether the PipeWire capture was active 3 s after the detach, and how many unauthorized frames were delivered after the detach." WITH "Each cell shows whether PipeWire was capturing 3 s after detach and how many unauthorized frames arrived after detach." because readers need the two measurements, not the table number.
REPLACE "After the last commit the tree is the same as that of the single commit `31f2251218f7`, so the code that `qubesd` runs is unchanged." WITH "The final tree is identical to that of `31f2251218f7`." because identical trees already establish that the code is unchanged.
REPLACE "This read-only check runs inside `sys-firewall` or `sys-net`. It does not trigger any bug or modify anything:" WITH "This read-only check inside `sys-firewall` or `sys-net` triggers no bug:" because read-only already rules out modifications.
DELETE "The comments in the block say the same with the labels of this audit." because it describes the comments rather than adding a limitation.
REPLACE "These things were not shown:" WITH "Not demonstrated:" because the heading and preceding table establish the subject.
REPLACE "In that state, counted on screenshots of the screen:" WITH "In that state, measured from screenshots:" because screenshots already identify what was captured.
REPLACE "This folder lists the active reports about Qubes isolation, most important first." WITH "These reports are still active." because the title identifies the subject and the next heading explains the ranking.
REPLACE "The table also says which live tests on Qubes OS 4.3.2 needed help from the lab." WITH "The table identifies assisted live tests on Qubes OS 4.3.2." because the shorter wording preserves the distinction between assisted and unassisted tests.
REPLACE "The last column gives the state of the fix on 18 December 2026. The sections below the table give the traces, the upstream state and the fix for each report." WITH "Fix status is as of 18 December 2026. Each report below includes traces, upstream status and the fix." because the column heading already identifies the fix.
REPLACE "The table below lists the four bulletins of the Qubes Security Team that cover active reports of this audit." WITH "Four Qubes Security Team bulletins cover active reports in this audit." because the heading and table supply the navigation.
REPLACE "The page for QSB-127 keeps its path in folder `02`. That keeps links stable, and this repository showed that bug only in a test harness, not live." WITH "The QSB-127 page stays in folder `02` to preserve links and because this audit showed the bug only in a test harness, not live." because both reasons fit in one sentence.
REPLACE "To run the proof from a clone of this repository:" WITH "Run the proof from a repository clone:" because the command immediately follows.
DELETE "There is a related case." because the following sentence identifies the related DNS behavior directly.
DELETE "The results below distinguish live captures, a model in Linux network namespaces, and source reading." because the three immediately following subheadings make exactly that distinction.
DELETE "The number after each is its view count." because the table column is already labelled "Views".
REPLACE "These commands are a safe, read-only self-check. Run them inside a VPN or proxy qube that you created." WITH "Run this read-only check inside a VPN or proxy qube you created." because the instruction and its scope need only one sentence.
DELETE "The review of the patch is limited." because the paragraph specifies the accepted scope and the incomplete review.
REPLACE "These tests are still missing:" WITH "Tests still needed:" because the heading already identifies the open work.
REPLACE "They do not cover the default networking of Qubes OS. They do not cover `sys-whonix` either." WITH "They cover neither default Qubes OS networking nor `sys-whonix`." because both exclusions belong together.
DELETE "The page records one template difference as well." because the next two sentences state the difference directly.
