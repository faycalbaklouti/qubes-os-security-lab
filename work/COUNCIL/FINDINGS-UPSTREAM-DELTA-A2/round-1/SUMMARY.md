# Council FINDINGS-UPSTREAM-DELTA-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 53 cuts applied, 0 not found | - | - | 93 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-DELTA-A2/round-1/cut-docs-prose.patch` (53 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Sixteen commits reached the default branches of four audited repositories between 12 December 07:00 UTC and 14 December 05:48 UTC: qubes-core-admin, qubes-core-vchan-xen, qubes-desktop-linux-manager and qubes-mirage-firewall." WITH "Sixteen commits reached four default branches between 12 December 07:00 UTC and 14 December 05:48 UTC."
- REPLACE "Two reliability bugs came out of the review, both confirmed live on Qubes OS 4.3.2 by a second pass, and neither has security impact." WITH "A second pass confirmed two reliability bugs live on Qubes OS 4.3.2. Neither has security impact."
- REPLACE "The first, in the new guest-reboot feature of qubes-core-admin, was fixed in part by its maintainers on the same day, before our note on it was judged." WITH "The maintainers partly fixed the guest-reboot bug that day, before our note was reviewed."
- REPLACE "The second, a gap in the new vchan death watch, is unchanged upstream and stays here." WITH "The vchan death watch bug remains upstream."
- DELETE "Two of our open pull requests conflicted with the new commits. One has since been withdrawn for other reasons and the other was revised."
- REPLACE "Two vchan commits were committed on 28 November but pushed on 13 December, and the manager commit was committed on 11 December but merged on 12 December." WITH "Two vchan commits dated 28 November were pushed on 13 December. The manager commit dated 11 December was merged on 12 December."
- REPLACE "The `release4.3` branch of qubes-core-admin also moved, by 62 commits (versions 4.3.54 and 4.3.55). It is not a default branch, so it is outside the table. What was checked there is under [Other branches](#other-branches)." WITH "The 62 commits on qubes-core-admin's non-default `release4.3` branch (versions 4.3.54 and 4.3.55) are covered under [Other branches](#other-branches)."
- REPLACE "Three smaller slips sit on the same path. The new memory reservation of qmemman for a rebooting qube can never succeed." WITH "Three smaller bugs affect the same path. qmemman can never reserve memory for a rebooting qube."
- REPLACE "The live runs confirmed all of it on `e4f81ba1`, with the 4.3 libvirt rebuilt with the one upstream patch that adds the reboot reason." WITH "The live runs confirmed this on `e4f81ba1` with the upstream reboot-reason patch applied to libvirt 4.3."
- REPLACE "The unit tests of the repository never enter this branch: its libvirt stub has no reboot reason, and no test passes one." WITH "The unit tests miss this branch: the libvirt stub lacks a reboot reason and no test supplies one."
- REPLACE "marmarek hit the `AttributeError` in his own test run. He reported it on #810 at 11:38 UTC on 14 December and pushed the method-name fix to `main` ([54618967][fix1])." WITH "marmarek reported the `AttributeError` from his own test on #810 at 11:38 UTC on 14 December and pushed the method-name fix to `main` ([54618967][fix1])."
- REPLACE "The two remaining slips have no user-visible effect of their own: without the reservation, the restart just asks for memory the normal way." WITH "Neither remaining bug is user-visible on its own. Without a reservation, the restart requests memory as usual."
- REPLACE "These came from reading the code and were not tested live. They matter to whoever touches the same paths next." WITH "These observations come from code review, without live tests."
- REPLACE "The same prohibited-property check exists twice in the Admin API extension after the rebase" WITH "The rebase left two identical prohibited-property checks in the Admin API extension"
- DELETE "It is our own fix, squash-merged by the maintainer"
- REPLACE "The unit tests of qubes-core-admin ran in a container built from the project's CI image, on the old and the new tip." WITH "The qubes-core-admin unit tests ran on both tips in the CI container."
- REPLACE "Each of our 25 open PRs in these repositories was merged into the new tip of its base branch with `git merge-tree`." WITH "We checked all 25 open PRs against their new base tips with `git merge-tree`."
- REPLACE "For 16 of the qubes-core-admin PRs, the test files that each one touches also ran on the PR head and on the merge, with the same failures on both." WITH "For 16 qubes-core-admin PRs, the tests they touch had the same failures on the PR head and the merge."
- REPLACE "withdrawn on 16 December for reasons of its own ([why][w1006])" WITH "withdrawn on 16 December for unrelated reasons ([why][w1006])"
- REPLACE "The one that differs in behaviour is `bf614886`." WITH "Only `bf614886` differs in behaviour."
- DELETE "The proof page says what was observed."
- DELETE "The published page claims only what the log shows."
- REPLACE "The logging module of Python reports a bad format argument as a logging error and drops the line. It doesn't raise into the caller, so the page describes the slip by its effect on the log line." WITH "Python's logging module reports the bad format argument and drops the line without raising an exception in the caller."
- REPLACE "A qube that reboots itself is never restarted and never cleaned up on the qubes-core-admin main branch as merged on 13 December, when libvirt reports the reboot reason." WITH "On `main` as merged on 13 December, a qube that reboots is neither restarted nor cleaned up when libvirt reports the reboot reason."
- REPLACE "The stop handler of qubesd calls a method that doesn't exist, so the shut-down domain stays in Xen." WITH "The qubesd stop handler calls a nonexistent method, leaving the shut-down domain in Xen."
- REPLACE "marmarek reported the same failure from his own test run on #810 at 11:38 UTC on 14 December, shortly before the runs below." WITH "marmarek reported the same failure from his own test on #810 at 11:38 UTC on 14 December, before these runs."
- REPLACE "Two of the four slips are still on `main` at `fb2b66d8`, checked on 16 December." WITH "Two bugs remained on `main` at `fb2b66d8` on 16 December."
- REPLACE "They stay here as a record (rated [`bug:mid`](#models))." WITH "Rating: [`bug:mid`](#models)."
- REPLACE "The logs name the qubes by role, such as `work` and `disp-test1`. They call the scratch directory `/root/repro`. The scripts were edited the same way, and nothing else was changed." WITH "The only edits to the logs and scripts were qube names by role and `/root/repro` for the scratch directory."
- REPLACE "The decisive lines of arm 1:" WITH "Arm 1:"
- REPLACE "The decisive lines of arm 2, for the qube with `allowed_reboots` 1:" WITH "Arm 2, with `allowed_reboots` 1:"
- REPLACE "The unit tests were also run three times in a row against the three packages without the live scenario ([`unit-3arms.log`](unit-3arms.log)): fail, pass, fail." WITH "Three consecutive unit-only runs gave fail, pass, fail ([`unit-3arms.log`](unit-3arms.log))."
- REPLACE "## Must keep working, checked in arm 2" WITH "## Regression checks in arm 2"
- REPLACE "All of these are in [`arm2-patched.log`](arm2-patched.log):" WITH "Results in [`arm2-patched.log`](arm2-patched.log):"
- REPLACE "The runs upgraded a 4.3.2 dom0 in place and rebuilt the 4.3 libvirt with the one patch that matters." WITH "The runs used an upgraded 4.3.2 dom0 and rebuilt libvirt 4.3 with the reboot-reason patch."
- DELETE "None was triggered."
- REPLACE "It is test material from the verification pass (the model is in the table below) and was not sent anywhere." WITH "This test patch was never submitted."
- REPLACE "These files back the general checks on the [audit notes page](../../docs/audits/upstream-delta-2026-12-14.md). They show which branches moved and that the unit tests of qubes-core-admin fail the same way before and after the new commits. They also show that two of our 25 open pull requests conflicted with those commits." WITH "The [audit checks](../../docs/audits/upstream-delta-2026-12-14.md) found the same qubes-core-admin unit test failures before and after the new commits. Two of our 25 open pull requests conflicted with them."
- REPLACE "Nothing here ran on Qubes OS. The checks used git clones of the audited repositories and a container built from the project's CI image, and they make no timing or memory claim." WITH "These checks used git clones and a container built from the project's CI image, not Qubes OS. They make no timing or memory claim."
- REPLACE "In the logs the build host is called `build-host` and the container image `core-admin-ci`, and nothing else was changed." WITH "The only log edits were renaming the build host `build-host` and the container image `core-admin-ci`."
- REPLACE "It comes from the reflog of each clone and shows the commits on each default branch that moved. Four default branches moved, with sixteen commits in all." WITH "The clone reflogs show sixteen commits across four default branches."
- REPLACE "The container was built from the Qubes CI image `sha256:01037ac4` with the test requirements of the repository." WITH "The container used Qubes CI image `sha256:01037ac4` and the repository's test requirements."
- REPLACE "34 of them are device tests that find no `testclass` device class in the container. The other 4 are storage-pool tests that can't set up a loop device." WITH "34 device tests lack the `testclass` device class in the container. Four storage-pool tests can't set up a loop device."
- REPLACE "Each pull request had the same failures on its head and on its merge. Where there are failures, in #1014, #1017, #1019, #1022 and #1029, they are the container limits above." WITH "Each PR had the same failures before and after the merge. Only #1014, #1017, #1019, #1022 and #1029 failed, for the container reasons above."
- REPLACE "The scripts in [`scripts/`](scripts/) produced these files. The lab paths in them are shortened to `/work` and `/repos`, and three comments lost the name of the build host. Nothing else was changed." WITH "The [`scripts/`](scripts/) files were changed only to shorten lab paths to `/work` and `/repos` and remove the build host's name from three comments."
- DELETE "The two live proofs above cover the code paths of the findings."
- REPLACE "The logs name the qubes by role and the scratch directory `/root/repro`. The scripts were edited the same way, and nothing else was changed." WITH "The only edits to the logs and scripts were qube names by role and `/root/repro` for the scratch directory."
- REPLACE "In two logs, lines that the scripts printed also call the qube `work` `v1` and the qube `peer` `v2`." WITH "In two logs, script output also calls `work` by `v1` and `peer` by `v2`."
- REPLACE "The decisive lines of arm 1 and arm 2:" WITH "Arms 1 and 2:"
- REPLACE "This is the case #48 fixed, and it still works" WITH "the case #48 fixed"
- REPLACE "Must keep working, checked on the patched package ([`arm2-direct-patched.log`](arm2-direct-patched.log)):" WITH "Regression checks on the patched package ([`arm2-direct-patched.log`](arm2-direct-patched.log)):"
- REPLACE "The sanitizer build (link failed in the container) and a stubdom build, which is not in the saved logs." WITH "The sanitizer build failed to link. The logs show no stubdom build."
- REPLACE "Models used for each step, from the transcripts and records of the passes, refusal fallbacks included" WITH "Models by step, including refusal fallbacks, from transcripts and review records"

### Reader

1. The audit covers 16 commits that reached four Qubes OS repositories between 12 and 14 December 2026. It reports two reliability bugs confirmed on live systems, no demonstrated security impact, and two conflicts with existing pull requests.

2. On the unreleased 4.4 branch, a guest reboot could leave a qube unable to start again. Upstream fixed that failure, but memory reservation and a property reset event remain incorrect. Separately, a misbehaving qube can leave its own dom0 helper stuck after shutdown. The latter problem remains upstream.

3. This change adds an audit report and three proof pages documenting the findings, test results, upstream fixes, remaining problems and verification limits. It doesn't change the affected software.

4. Comparing the original package, a patched package and the original package again helps establish whether the test patch accounts for the observed difference. Keeping the findings in the tracker avoids duplicating an existing maintainer report or opening another issue without a user report.

5. Before merging, I'd ask:

   - Why does the results table say “Fourteen other commits” when several commits contributed to the two findings?
   - Why does “Checked and found clean” include commits with confirmed bugs? Does “clean” mean no security impact?
   - Can the opening distinguish the affected development packages from the Qubes OS 4.3.2 system used to test them? Otherwise, the later statement that 4.3 is unaffected sounds contradictory.
   - Does the evidence support the categorical statement that neither bug has security impact, or only that none was demonstrated?
   - Do all the proof links, logs and referenced files resolve?

6. I skimmed or would have skipped these sentences:

   - “Where the two passes disagree, the verification pass takes precedence.”
   - “The raw lists and the checks below are in the proof folder [QubesOS__qubes-core-admin__upstream-delta-2026-12-14][checks].”
   - “The staging branch of qubes-desktop-linux-menu holds one commit, `3ecbd21f`, that is not on its main branch yet.”
   - “We have no open PR there.”
   - “They make no timing or memory claim.”
   - “The first line of each log names them.”
   - “Some merges pass more tests than their heads because they include the new upstream tests.”
   - “The only edits to the logs and scripts were qube names by role and `/root/repro` for the scratch directory.”

7. Yes. I'd want to check which packages were actually installed, which failures returned after reverting the test patches, and what remained untested. There is no collapsed “Testing and verification” section in the supplied text, though. The verification material is already visible, and only the model disclosures are collapsed.
