# Round 2 (prose): responses

Author: Claude Opus 5.5. Result: clean (reader GPT 6.3 Astra, 0 open points; cut pass GPT 6.3 Astra, 31 cuts). The reader read the cut text, so three of its questions come from cuts (answered under "Reader"). One question found a real error in my text, so a third and final round judges the corrected patch.

Size: before 25 files, 4166 added lines; after 25 files, 4165.

## Cuts

1. Advisory leads, "The qube calls the relay, naming the RemoteVM and service in the argument." Rejected: "instead of the RemoteVM" is the mechanism of the bypass and stays.
2. "The bypass worked on bare-metal Qubes OS 4.3.2 with the v0.2.3 release binaries." Accepted.
3. Delete "The defaults have neither." Rejected: it says the default install isn't affected, and without it "Their only caller" has no antecedent (the reader's question 5c).
4. Shorter rating sentence on Advisory 06. Rejected: the rating must give the reason it is a security issue (it defeats what the project relies on) and the reason it isn't higher (only outside the defaults).
5. "So a direct call skips the prompt and the grants for each target, not a tag." Accepted, keeping "So"; this also removes a cleft.
6. Delete "The desktop stream is different." Accepted, with the next sentence naming "the desktop stream" so that "it" has a referent.
7. Delete "The change was tested as a policy change:" Rejected: it introduces the list and states the evidence tier (a policy change, not an applied Salt state).
8. "All 141 tests of qubes-salt-config pass with and without those lines." Accepted.
9. "The policy identifies such qubes by the tag `remote-work`." Accepted, with "such qubes" so the pronoun has a referent.
10. "The remote Qubes host applies its own policy to the call." Accepted.
11. "The readme of qubes-air also recommends installing through qubes-salt-config rather than this script." Accepted.
12. "You may be affected if either shipped rule matches this line:" Accepted as "You may be affected if the output includes this line:", which says what the reader compares.
13. "Delete line 68 and keep the deny on line 71." Accepted.
14. Shorter lead of the notes page. Accepted as "The audit of five community tools for Qubes OS found one security problem, in Qubes Air, and non-security bugs in the other four.", keeping the scope.
15. "Two policy files from the same maintainer are affected:" Rejected: followed by the two advisory links it reads as if the advisories were the files; the original says why there are two pages.
16. Delete "The audit ran in three passes on 14 December 2026." Rejected: it introduces the list and gives the date of the runs.
17. Shorter opener of "Claims that were corrected". Accepted as "These corrections apply to the records of the first two passes, which this repository keeps in its `work` folder."
18. "Only the first pass checked the following ..." Accepted as "Only the first pass read the following, and it found nothing to report." ("read", because these were source reads).
19. "After installing the release RPM as the script does, the template's AppVM had ..." Rejected: the original states the contradiction with the guide ("did stay").
20. Delete the first "Not shown" bullet of the RF Swift README. Accepted as the deletion of the whole bullet; step 1 of "How the run went" already says that the script itself wasn't run. This removes the empty bullet the reader saw.
21. "The provider's qrexec policy parser accepted both lines." Accepted as "The provider checks policies with qrexec's parser, which accepted both lines."; the parser belongs to qrexec, not to the provider.
22. "Log 2 omits the policy used." Accepted as "Log 2 doesn't include the policy it ran with."
23. One-sentence Kali removal list. Rejected: "The simulation" would have no antecedent, and the original names what the two Qubes packages do.
24. "No connection to sshd was tried." Accepted.
25. "The simulated upgrade didn't test how the removals affect Salt management or updates." Accepted.
26. Shorter first sentence of "How it was made". Accepted as "The first pass evaluated the policy offline with qrexec's policy parser, on a nested Qubes OS 4.3.2 test machine."
27. "No qube was started or call made." Rejected: "so this shows policy decisions only" states the evidence tier.
28. "The full output is in `work/policy-matrix-results.json`." Rejected: that path doesn't exist; the file sits deeper in the first pass's records, and a path with the audit ID can't appear on a public page.
29. "The qubes-task setup page adds unman's repository to dom0." Rejected: it drops the finding (the repository isn't limited to his task packages) and makes the page the actor instead of the user.
30. Delete "dom0 would still check the signature of such a build." Rejected: it is the reason the unsigned metadata matters little.
31. "Only the file lists were saved, so the audit neither compared the contents nor filed a new report." Accepted.

## Reader

Answers 1 to 4: no action; they describe the patch correctly.

Answer 5:
- Opening claims with the installed policies and a real remote host: no change. Both advisories and the proof README say that the live run used a hand-written test policy, agents inside the relay and a stub for `ssh`, and that the parser runs used the real files.
- Approved operations and a full menu sync after the workaround: no change. Advisory 06 lists the calls that still worked and says "A full menu sync with `qvm-sync-appmenus` was not run."
- "Their only caller": comes from cut 3, which is rejected.
- The management qube "sees only dom0 and itself": accepted, a real error. The log shows `VISIBLE DOMAINS: ['dom0', 'tf-vm1']`, so the row now reads "Only dom0 and the qube it created".
- Reproducing the summary: comes from cut 28. The README names where the full output is and says that `summarize.py` on it prints `summary.txt` exactly (checked).
- The empty bullet: comes from cut 20, now a whole-bullet deletion.

Answer 6, skimmed sentences: the translation of 转发 stays, because both evidence blocks show that word. The links to the proof README and to the audit notes stay. "Nothing else was changed." stays: it says the logs are otherwise verbatim. "So is the line in parentheses after the flush." stays: that line is the script's comment, not an observation. The KSM sentence stays (KSM state, and the style check needs its timing context). "The carriage returns of a progress display stay as they were." is deleted.

Answer 7: not applicable; these are tracker pages.

## Own corrections in this revision

A full re-read against the evidence before the final round changed these:

- Advisory 07: "identifies them" had no plural antecedent; now "such qubes".
- Advisory 06: "the test results" is now "the results of the project's tests".
- Notes page: the first pass "read the code or the guide of each tool"; the Kali key row says the guide puts the key in apt's global key directory (sources with their own `signed-by` key don't use it); the "invoked" wording is credited to the second pass, whose planned text has it; the guard check "couldn't read its own output" instead of "failed to run"; the reason the bugs stay in the tracker is that they are not security issues.
- RF Swift README: the inspected devices are named exactly; the NUL edit is the one GitHub needs, the `^[` edit is for reading; the output after the "PROOF ROOTFUL" label "ended with" `Permission denied`.
