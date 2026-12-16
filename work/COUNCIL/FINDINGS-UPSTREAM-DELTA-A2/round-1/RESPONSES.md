# Round 1 responses (FINDINGS-UPSTREAM-DELTA-A2, prose)

Author: Claude Opus 5.5 (refusal fallback; Claude Fable 5.1 drafted three of the pages). Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points.

Size of the prose diff: 46,393 bytes before the round, 44,579 bytes after it (round-2 input). The text shrank.

## Cuts

Every cut was taken as the new text unless the line below says otherwise.

1. REPLACE "Sixteen commits reached the default branches of four audited repositories between 12 December 07:00 UTC and 14 December 05:48 UTC: qubes-core-admin, qu...  
   Outcome: taken.
2. REPLACE "Two reliability bugs came out of the review, both confirmed live on Qubes OS 4.3.2 by a second pass, and neither has security impact." WITH "A second p...  
   Outcome: taken; the lead was then reworded for reader questions 3 and 4 (packages under test vs the 4.3.2 test system, and why neither is a security issue).
3. REPLACE "The first, in the new guest-reboot feature of qubes-core-admin, was fixed in part by its maintainers on the same day, before our note on it was judged....  
   Outcome: taken.
4. REPLACE "The second, a gap in the new vchan death watch, is unchanged upstream and stays here." WITH "The vchan death watch bug remains upstream."  
   Outcome: taken.
5. DELETE "Two of our open pull requests conflicted with the new commits. One has since been withdrawn for other reasons and the other was revised."  
   Outcome: taken.
6. REPLACE "Two vchan commits were committed on 28 November but pushed on 13 December, and the manager commit was committed on 11 December but merged on 12 Decembe...  
   Outcome: taken.
7. REPLACE "The `release4.3` branch of qubes-core-admin also moved, by 62 commits (versions 4.3.54 and 4.3.55). It is not a default branch, so it is outside the ta...  
   Outcome: taken with a correction: the possessive on a repository name (W12) became "of qubes-core-admin".
8. REPLACE "Three smaller slips sit on the same path. The new memory reservation of qmemman for a rebooting qube can never succeed." WITH "Three smaller bugs affec...  
   Outcome: taken.
9. REPLACE "The live runs confirmed all of it on `e4f81ba1`, with the 4.3 libvirt rebuilt with the one upstream patch that adds the reboot reason." WITH "The live ...  
   Outcome: taken with a correction: "libvirt 4.3" is wrong (the libvirt is 10.5.0, the one of Qubes OS 4.3), so it reads "the libvirt of Qubes OS 4.3".
10. REPLACE "The unit tests of the repository never enter this branch: its libvirt stub has no reboot reason, and no test passes one." WITH "The unit tests miss thi...  
   Outcome: taken.
11. REPLACE "marmarek hit the `AttributeError` in his own test run. He reported it on #810 at 11:38 UTC on 14 December and pushed the method-name fix to `main` ([54...  
   Outcome: taken.
12. REPLACE "The two remaining slips have no user-visible effect of their own: without the reservation, the restart just asks for memory the normal way." WITH "Neit...  
   Outcome: taken.
13. REPLACE "These came from reading the code and were not tested live. They matter to whoever touches the same paths next." WITH "These observations come from code...  
   Outcome: taken.
14. REPLACE "The same prohibited-property check exists twice in the Admin API extension after the rebase" WITH "The rebase left two identical prohibited-property ch...  
   Outcome: taken.
15. DELETE "It is our own fix, squash-merged by the maintainer"  
   Outcome: taken; the stray period and spaces left in the table cell were removed (the audited table still says it is our PR).
16. REPLACE "The unit tests of qubes-core-admin ran in a container built from the project's CI image, on the old and the new tip." WITH "The qubes-core-admin unit t...  
   Outcome: taken with a correction: "the CI container" became "a container built from the project's CI image", which is what build-img.log shows.
17. REPLACE "Each of our 25 open PRs in these repositories was merged into the new tip of its base branch with `git merge-tree`." WITH "We checked all 25 open PRs a...  
   Outcome: taken with a correction: keeps "our" and says the PRs were merged into the new tips of their base branches (one targets release4.3).
18. REPLACE "For 16 of the qubes-core-admin PRs, the test files that each one touches also ran on the PR head and on the merge, with the same failures on both." WIT...  
   Outcome: taken.
19. REPLACE "withdrawn on 16 December for reasons of its own ([why][w1006])" WITH "withdrawn on 16 December for unrelated reasons ([why][w1006])"  
   Outcome: taken.
20. REPLACE "The one that differs in behaviour is `bf614886`." WITH "Only `bf614886` differs in behaviour."  
   Outcome: taken.
21. DELETE "The proof page says what was observed."  
   Outcome: taken.
22. DELETE "The published page claims only what the log shows."  
   Outcome: taken.
23. REPLACE "The logging module of Python reports a bad format argument as a logging error and drops the line. It doesn't raise into the caller, so the page describ...  
   Outcome: taken.
24. REPLACE "A qube that reboots itself is never restarted and never cleaned up on the qubes-core-admin main branch as merged on 13 December, when libvirt reports t...  
   Outcome: partly taken: "neither restarted nor cleaned up" taken; the frame "On `main` as merged ..." not taken, because the first sentence states the point and names no code (description skill T1, style-check lead check).
25. REPLACE "The stop handler of qubesd calls a method that doesn't exist, so the shut-down domain stays in Xen." WITH "The qubesd stop handler calls a nonexistent ...  
   Outcome: taken.
26. REPLACE "marmarek reported the same failure from his own test run on #810 at 11:38 UTC on 14 December, shortly before the runs below." WITH "marmarek reported t...  
   Outcome: taken.
27. REPLACE "Two of the four slips are still on `main` at `fb2b66d8`, checked on 16 December." WITH "Two bugs remained on `main` at `fb2b66d8` on 16 December."  
   Outcome: taken with a correction: "Two bugs" became "Two of the four slips", the term the page uses throughout (W9).
28. REPLACE "They stay here as a record (rated [`bug:mid`](#models))." WITH "Rating: [`bug:mid`](#models)."  
   Outcome: taken.
29. REPLACE "The logs name the qubes by role, such as `work` and `disp-test1`. They call the scratch directory `/root/repro`. The scripts were edited the same way, ...  
   Outcome: taken with a correction: the cut wording did not say what the edits were; now "edited only to give the qubes role names, such as `work` and `disp-test1`, and to call the scratch directory `/root/repro`".
30. REPLACE "The decisive lines of arm 1:" WITH "Arm 1:"  
   Outcome: taken as "From arm 1:", so the block reads as an excerpt.
31. REPLACE "The decisive lines of arm 2, for the qube with `allowed_reboots` 1:" WITH "Arm 2, with `allowed_reboots` 1:"  
   Outcome: taken as "From arm 2, with `allowed_reboots` 1:".
32. REPLACE "The unit tests were also run three times in a row against the three packages without the live scenario ([`unit-3arms.log`](unit-3arms.log)): fail, pass...  
   Outcome: taken with a correction: keeps "against the three packages".
33. REPLACE "## Must keep working, checked in arm 2" WITH "## Regression checks in arm 2"  
   Outcome: taken.
34. REPLACE "All of these are in [`arm2-patched.log`](arm2-patched.log):" WITH "Results in [`arm2-patched.log`](arm2-patched.log):"  
   Outcome: taken.
35. REPLACE "The runs upgraded a 4.3.2 dom0 in place and rebuilt the 4.3 libvirt with the one patch that matters." WITH "The runs used an upgraded 4.3.2 dom0 and re...  
   Outcome: taken with a correction: "libvirt 4.3" fixed as above, and "upgraded in place" kept.
36. DELETE "None was triggered."  
   Outcome: taken; a trailing space was removed.
37. REPLACE "It is test material from the verification pass (the model is in the table below) and was not sent anywhere." WITH "This test patch was never submitted....  
   Outcome: taken.
38. REPLACE "These files back the general checks on the [audit notes page](../../docs/audits/upstream-delta-2026-12-14.md). They show which branches moved and that ...  
   Outcome: taken with a correction: the link text "audit checks" misnamed its target and the cut dropped what the files are for; now "These files back the general checks of the audit notes" plus the cut's two findings.
39. REPLACE "Nothing here ran on Qubes OS. The checks used git clones of the audited repositories and a container built from the project's CI image, and they make n...  
   Outcome: taken with a correction: the timing sentence was merged into the first one (reader answer 6); it stays because the proof rules require the KSM or timing state.
40. REPLACE "In the logs the build host is called `build-host` and the container image `core-admin-ci`, and nothing else was changed." WITH "The only log edits were...  
   Outcome: taken with a correction: "renaming the build host `build-host`" became "rename the build host to `build-host`".
41. REPLACE "It comes from the reflog of each clone and shows the commits on each default branch that moved. Four default branches moved, with sixteen commits in al...  
   Outcome: taken.
42. REPLACE "The container was built from the Qubes CI image `sha256:01037ac4` with the test requirements of the repository." WITH "The container used Qubes CI imag...  
   Outcome: not taken: "used" loses that the image was built from the CI image plus the test requirements; the original stays, with "the test requirements of the repository".
43. REPLACE "34 of them are device tests that find no `testclass` device class in the container. The other 4 are storage-pool tests that can't set up a loop device....  
   Outcome: taken with a correction: "34 device tests lack the testclass device class" was wrong (the container lacks it); now "find no `testclass` device class in the container".
44. REPLACE "Each pull request had the same failures on its head and on its merge. Where there are failures, in #1014, #1017, #1019, #1022 and #1029, they are the c...  
   Outcome: first sentence taken; the second corrected: the PRs did not fail, their test runs had the container failures, so "Only the runs of #1014, #1017, #1019, #1022 and #1029 had failures, all from the container limits above".
45. REPLACE "The scripts in [`scripts/`](scripts/) produced these files. The lab paths in them are shortened to `/work` and `/repos`, and three comments lost the na...  
   Outcome: taken.
46. DELETE "The two live proofs above cover the code paths of the findings."  
   Outcome: taken.
47. REPLACE "The logs name the qubes by role and the scratch directory `/root/repro`. The scripts were edited the same way, and nothing else was changed." WITH "The...  
   Outcome: taken with a correction, as on the #810 page.
48. REPLACE "In two logs, lines that the scripts printed also call the qube `work` `v1` and the qube `peer` `v2`." WITH "In two logs, script output also calls `work...  
   Outcome: taken with a correction: "calls `work` by `v1`" became "names `work` as `v1`".
49. REPLACE "The decisive lines of arm 1 and arm 2:" WITH "Arms 1 and 2:"  
   Outcome: taken as "From arms 1 and 2:".
50. REPLACE "This is the case #48 fixed, and it still works" WITH "the case #48 fixed"  
   Outcome: taken with a correction: the cut left a lowercase fragment; now "This is the case #48 fixed".
51. REPLACE "Must keep working, checked on the patched package ([`arm2-direct-patched.log`](arm2-direct-patched.log)):" WITH "Regression checks on the patched packa...  
   Outcome: taken.
52. REPLACE "The sanitizer build (link failed in the container) and a stubdom build, which is not in the saved logs." WITH "The sanitizer build failed to link. The ...  
   Outcome: taken.
53. REPLACE "Models used for each step, from the transcripts and records of the passes, refusal fallbacks included" WITH "Models by step, including refusal fallback...  
   Outcome: taken.

## Reader

- Question 1 ("Fourteen other commits" although several commits feed the findings): fixed. The results row is now "The other commits" and links "Every commit and its verdict"; the How table says "the commits outside the two leads" (the verification pass spot-checked the 14 commits other than the two lead commits).
- Question 2 ("Checked and found clean" lists commits with confirmed bugs): fixed. The section is now "Every commit and its verdict" with a Verdict column, so the commits behind the findings no longer sit under "clean".
- Question 3 (affected development packages vs the Qubes OS 4.3.2 test system): fixed. The lead says the bugs were confirmed with packages built from the new commits on a Qubes OS 4.3.2 test system; the #810 page already says 4.3 itself is not affected.
- Question 4 ("no security impact" categorical vs "none demonstrated"): fixed. The lead now says neither bug crosses a qube boundary, so neither is a security issue under the Qubes threat model; each proof page gives the grounds (the qube affects only itself and its own dom0 helper).
- Question 5 (do links resolve): checked. render_md.py --check reports 0 errors on all four pages (links, anchors, alt text, tables).
- Answer 6, sentences the reader would skip: deleted the staging-branch note and "We have no open PR there", "The first line of each log names them" and the extra-passes note. Kept, with a required fact: "Where the two passes disagree, the verification pass takes precedence" (the task requires the page to say so); the evidence link, shortened to "The raw lists are in the checks folder" (every number must be on the page or the page it links); the timing and memory clause (proof rules), merged into the sentence before; the scrubbing sentence, rewritten so it says what was edited.
- Answer 7 (no bold Testing and verification fold): not applicable. These are proof pages in our own tracker, where the verification is the content; that fold is the rule for PR descriptions.
