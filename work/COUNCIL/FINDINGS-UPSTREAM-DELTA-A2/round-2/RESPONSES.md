# Round 2 responses (FINDINGS-UPSTREAM-DELTA-A2, prose)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points.

Size of the prose diff: 44,579 bytes in; the cut text was smaller and the corrections below added back only the facts listed. Per the council's next step, the cut text was taken with those restorations and no third round was run.

## Cuts

Every cut was taken as the new text unless the line below says otherwise.

1. REPLACE "None of them gives a qube a new way to read or change another qube or dom0." WITH "None gives a qube a new way to read or change another qube or dom0."  
   Outcome: taken.
2. REPLACE "The maintainers partly fixed the guest-reboot bug that day, before our note was reviewed." WITH "The maintainers partly fixed the guest-reboot bug that...  
   Outcome: taken with a correction: "before our review" was wrong (the fix came before our note on it was judged, not before the audit) and "that day" had no antecedent; now "on 14 December, before our note on it was judged".
3. REPLACE "The commit list comes from the reflog of each clone since the fetch of 12 December 07:07 UTC, and GitHub's push records for all 204 default branches ag...  
   Outcome: taken.
4. REPLACE "The 62 commits on the non-default `release4.3` branch of qubes-core-admin (versions 4.3.54 and 4.3.55) are covered under [Other branches](#other-branch...  
   Outcome: taken.
5. REPLACE "Where the two passes disagree, the verification pass takes precedence." WITH "Where the passes disagree, the verification pass wins."  
   Outcome: taken.
6. REPLACE "As merged, the stop handler called a method that doesn't exist." WITH "As merged, the stop handler called a nonexistent method."  
   Outcome: taken.
7. REPLACE "This holds for every qube, because the template change is not tied to `allowed_reboots`." WITH "This affects every qube, regardless of `allowed_reboots...  
   Outcome: taken.
8. REPLACE "The reset event for `default_allowed_reboots` names the `netvm` property, and the new integration test waited for the wrong event name." WITH "The `def...  
   Outcome: taken.
9. REPLACE "The qmemman reservation and the event name are still as described on `main` at `fb2b66d8`, checked on 16 December." WITH "Both the qmemman and reset-ev...  
   Outcome: taken.
10. REPLACE "Our planned note on #810 was held because marmarek's report came first." WITH "We held our #810 note because marmarek reported it first."  
   Outcome: taken.
11. REPLACE "These observations come from code review, without live tests." WITH "Code review only, without live tests."  
   Outcome: taken with a correction: the cut was a fragment and, as the reader noted, the last row has a live measurement; now "These notes come from code review. Only the thread and descriptor count in the last row was measured live.".
12. REPLACE "The qubes-core-admin unit tests ran on both tips in a container built from the project's CI image." WITH "We ran the qubes-core-admin unit tests on bot...  
   Outcome: taken.
13. REPLACE "For 16 qubes-core-admin PRs, the tests they touch had the same failures on the PR head and the merge." WITH "For 16 qubes-core-admin PRs, the affected ...  
   Outcome: taken with a correction: "failed identically" read as if all 16 had failures (reader question 1); now "had the same failures on the PR head and on the merge, and only five had any".
14. REPLACE "Each of the 18 was compared with its original by the lines it adds and removes ([details][checks])." WITH "We compared each with its original by added ...  
   Outcome: taken.
15. REPLACE "The draft page of the verification pass claimed a stubdom compile check and a clean sanitizer build." WITH "The verification draft claimed a stubdom co...  
   Outcome: taken.
16. REPLACE "The saved compile log has no stubdom build, and the sanitizer build compiled but did not link because the container lacked `libasan`." WITH "The log sh...  
   Outcome: taken.
17. REPLACE "The reboot feature came from [QubesOS/qubes-core-admin#810][pr810]. It hits every qube, not only the ones that opted into `allowed_reboots`, because th...  
   Outcome: taken.
18. REPLACE "Nothing was posted upstream. marmarek had already reported the failure when our note came up for review, and the two remaining slips are not user-visib...  
   Outcome: taken.
19. REPLACE "What the qube gets is limited to itself." WITH "Only that qube is affected."  
   Outcome: taken.
20. REPLACE "A qube can hold the same memory by just staying running." WITH "A running qube can hold the same memory."  
   Outcome: taken.
21. REPLACE "Three unit-only runs against the three packages gave fail, pass, fail" WITH "The three unit-only runs gave fail, pass, fail"  
   Outcome: not taken: "against the three packages" is the fact that makes the three runs a three-arm check.
22. REPLACE "The fourth slip was checked by reading the installed file in the unit tests, and the restart that test expects was watched live in arm 2." WITH "The un...  
   Outcome: taken.
23. REPLACE "Other exits of the stop handler that the first pass found by reading the code." WITH "Other stop-handler exits found in the first code review."  
   Outcome: taken.
24. REPLACE "This test patch was never submitted. Upstream has since fixed the two slips that its changes to `qubesvm.py` and `misc.py` address." WITH "We never sub...  
   Outcome: taken.
25. REPLACE "Its working note is in [`work/REBASE-1006/followup-main-reboot-path.md`](../../work/REBASE-1006/followup-main-reboot-path.md) (working material, not a ...  
   Outcome: taken.
26. REPLACE "The two findings of the audit were tested live. Their proofs are" WITH "Both findings were tested live. See"  
   Outcome: taken with a correction, merged into one sentence: "The live tests of the two findings are in ..." (reader answer 6).
27. REPLACE "It names the same four repositories and the same final commits." WITH "It names the same four repositories and final commits."  
   Outcome: taken.
28. REPLACE "The container was built from the Qubes CI image `sha256:01037ac4` and the test requirements of the repository." WITH "The container used the Qubes CI i...  
   Outcome: not taken, as in round 1: "used" loses that the container was built from the CI image plus the test requirements.
29. DELETE "The new tip has 8 more passing tests."  
   Outcome: taken.
30. REPLACE "For 16 of the qubes-core-admin pull requests, the test files that each one touches ran on its head and on its merge into the new tip." WITH "For 16 qub...  
   Outcome: taken.
31. REPLACE "The results are in [`runtests.out`](runtests.out), with the lists of failed tests in [`tests.json`](tests.json)." WITH "See [`runtests.out`](runtests.o...  
   Outcome: taken.
32. REPLACE "Only the runs of #1014, #1017, #1019, #1022 and #1029 had failures, all from the container limits above." WITH "Only #1014, #1017, #1019, #1022 and #10...  
   Outcome: taken.
33. REPLACE "The `release4.3` branch of qubes-core-admin moved by 62 commits, up to version 4.3.55." WITH "qubes-core-admin `release4.3` advanced 62 commits to vers...  
   Outcome: taken with a correction: the sentence started with a lowercase repository name; now "The `release4.3` branch of qubes-core-admin advanced 62 commits, to version 4.3.55.".
34. REPLACE "They expect clones of the repositories with the heads of the pull requests fetched." WITH "They expect repository clones with the PR heads fetched."  
   Outcome: taken.
35. REPLACE "Tests of the pull requests in the other three repositories, beyond the merge." WITH "Tests beyond merge checks for PRs in the other three repositories....  
   Outcome: taken.
36. REPLACE "The runs below show it on the stock qrexec-daemon of Qubes OS 4.3.2 and on each of the four blocking calls, with libvchan built from `main` at `866285a...  
   Outcome: taken with a correction: "all four blocking calls" (and the author's own "each of the four" before it) overstated the logs: `write` never stayed blocked; now "on three of the four blocking calls", as on the audit page.
37. REPLACE "The actor is a compromised qube acting as the vchan peer." WITH "The vchan peer is a compromised qube."  
   Outcome: taken.
38. REPLACE "It can only affect the dom0 helper that serves that same qube with a blocking call." WITH "It can affect only its own dom0 helper during a blocking cal...  
   Outcome: taken.
39. REPLACE "Under the Qubes threat model a denial of service of this kind is not a security issue." WITH "The Qubes threat model excludes this kind of denial of se...  
   Outcome: taken with a correction: "excludes" became "doesn't count this kind of denial of service as a security issue", the project's own framing.
40. REPLACE "marmarek reported two things while reviewing #48 that he could not reproduce later:" WITH "While reviewing #48, marmarek reported two problems he could...  
   Outcome: taken.
41. REPLACE "With #48 the daemon ran with two threads, the second being the watch reader of libxenstore." WITH "With #48 the daemon had two threads, including libxe...  
   Outcome: taken.
42. REPLACE "The verification pass read how they use the select descriptor and `fork()` and found nothing to report, but ran no guest program against them." WITH "T...  
   Outcome: taken.
43. REPLACE "The sanitizer build failed to link. The logs show no stubdom build." WITH "The logs show no stubdom build."  
   Outcome: not taken: dropping the sanitizer item removes one of the untested items; now "A sanitizer run, because the build failed to link, and a stubdom build, which the logs don't show.".
44. REPLACE "It is test material from the verification pass (the model is in the table below) and was not sent anywhere." WITH "The verification pass used it only f...  
   Outcome: taken.
45. REPLACE "Models used for each step, from the transcripts and records of the passes, refusal fallbacks included" WITH "Models by step, including refusal fallback...  
   Outcome: taken on all four pages (the tool applied it to one occurrence per round).
46. REPLACE "the prose critique of this page: see the [audit notes](../../docs/audits/upstream-delta-2026-12-14.md)" WITH "prose critique: see the [audit notes](../...  
   Outcome: taken on all three proof pages.

## Reader

- Question 1 (audit says the affected tests failed for 16 PRs, checks page says five had failures): fixed, see the cut on that sentence; both pages now agree that five of the 16 runs had failures, all from the container limits.
- Question 2 (five tests described as "one per slip plus the two reboot scenarios"): fixed. The test file holds five tests: the two reboot scenarios (`test_01`, which also covers the first slip, and `test_02`) and one test for each of slips 2 to 4 (`test_03` to `test_05`, names from `unit-3arms.log`). The page now says so.
- Question 3 ("Neither crosses a qube boundary" is confusing when a dom0 process is affected): fixed. The lead now says each bug only affects the qube that triggers it and what dom0 keeps for that qube, so neither is a security issue under the Qubes threat model.
- Question 4 (the hardening section says code review only, but its last row has live measurements): fixed, see the cut on that sentence.
- Answer 6, sentences the reader would skip: deleted the "name protection" sentence (the verdict cell already says qube names don't change); merged "Both findings were tested live" into the sentence with the links; moved the purpose sentence of the checks page after its two findings. Kept "Where the passes disagree, the verification pass wins" (the task requires the page to say so) and the three unit-only runs (three-arm evidence).
- Answer 7 (no Testing and verification fold): not applicable, as in round 1; these are proof pages, not a PR body.
