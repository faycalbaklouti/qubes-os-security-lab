# DOCS-PROOFS-10-A2, round 1: responses

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`), cut pass and reader test. Result: clean, lead restated.
`git diff --shortstat` against the base before this round: 26 files changed, 948 insertions(+), 693 deletions(-).

## Cuts

Taken as written unless the line says otherwise. "In part" means the cut is taken with a change that keeps a fact or
a rule the cut text loses.

1. DELETE "One known limit was reproduced and remains." In part: merged into the next sentence ("A known limit was reproduced: if the watcher ..."), so the fact that it reproduced and remains stays.
2. Workstation A/B sentence: in part. "Workstation A listens for `HS_DESC` events, and workstation B performs the actions below. Runs 1 and 2 gave identical counts." Keeps the names the table uses.
3. Evidence tier sentence: in part. "Evidence tier: live, with a real Whonix gateway and workstations on the real Tor network, under KVM rather than Qubes-Whonix." The tracker keeps evidence tiers explicit (workspace rules, section 3), and "real" separates this from a model.
4. Whonix-Workstation sentence: in part, keeps "qube" (project term, W9): "a Whonix-Workstation qube rewrites ... including two in the user's home directory."
5. DELETE "The test ran on Qubes OS 4.3.2 with Debian packages built from the base and from the PR head." Rejected: the lead must say on what the claim was shown (brief: lead with what was shown), and this is the only place in the lead that says it.
6. Taken.
7. Taken.
8. Taken.
9. In part: keeps "real" (evidence tier): "The tests ran the real qubes-whonix IP rewrite script as root against nine edge cases."
10. and 11. In part: "were replaced" would claim that replacements happened; the base says "would be replaced". Now "Only host names, addresses and instance IDs would be replaced for publication."
12. Taken.
13. Taken.
14. Taken.
15. Taken.
16. Taken.
17. Taken.
18. Taken.
19. Taken, and applied to the same phrase on the five other pages that use it.
20. Taken.
21. In part: keeps "screenshot script" (which script): "Asked for the windows of qube `user`, the screenshot script on `main` returned a dom0 terminal window."
22. Taken.
23. In part: no "we" (qubes-description-quality W10). "After the patches were mailed, the packages and the template were built with the project's own build steps and tested on bare-metal Qubes OS 4.3.2."
24. Taken.
25. Taken. The summary table at the top of the page carries the verdict.
26. Taken.
27. Taken.
28. Taken. "How it ran" already says that a dummy `wg0` stands in for the tunnel.
29. Taken.
30. Taken.
31. In part: keeps the word "patch" so the hash is named: "With the patch, `1be6093`, the vault opens the rofi prompt, ..."
32. Taken.
33. Taken.
34. Taken.
35. Taken.
36. In part: keeps "full test suite" (which tests): "In the full test suite, upstream and `sdw-v1` had the same 3 failures, 120 passes and 18 skips."
37. Taken.
38. Taken.
39. Taken.
40. In part: "missed" claims more than the base ("do not show"). Now "The Xen boots showed one detail that user-space sanitizer harnesses do not:".
41. Taken.
42. Taken.
43. Taken.
44. Taken.
45. Taken.
46. DELETE "One path stays open with it." Rejected: it is the verdict on the first version of the patch, and the next two sentences describe that open path. Without it the paragraph reads as more praise for the patch.
47. Taken.

## Reader

Answer 5:

- Alpine page, attempt 8: fixed. The page now says that runs cut short are kept as `raw/*attempt*.log`, and that one part of one of them is used: the firewall part of attempt 8, which finished before its git part failed.
- qusal#148 lead: fixed. The lead now says a subscriber acting as the audio qube received the events, which is what the run shows; "Not covered" already says there was no running audio qube.
- usbip patch 1, `discard_ok=1999/2000`: fixed. The log line is `patch1_race summary: target=2000 submitted=2000 discard_ok=1999 reaped=2000`, so "2,000/2,000 racing unlinks pass" overstated it. The page now gives the log's numbers: 2,000 submitted, 1,999 discards accepted, 2,000 reaped.

Answer 6:

- "The branch has been reworked since, as the top of this page says." Deleted: the status paragraph says it.
- "This live KVM run used Whonix on the Tor network." and "The Qubes-Whonix results are above." These came from cut 3, which was taken in a different form (see above).
- "It is kept for completeness." Deleted.
- "No claim in the mailed series was contradicted." Kept: it is the answer to the one question a reader of the GRUB mails has.
- "Both KVM hosts were full when this pass started." Deleted: why TCG was used doesn't change what the pass shows.
- "Nothing here depends on timing or memory (accounting)." Kept: the workspace rules require every proof to state the KSM state and whether timing or memory mattered.
- The `Models used:` lines and `Written with AI assistance.` Kept: required on every page.

Answer 7: these are proof pages, not PR descriptions, so they have no "Testing and verification" fold.
after round 1 edits:  26 files changed, 949 insertions(+), 696 deletions(-)
