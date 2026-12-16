# Council FINDINGS-UPSTREAM-DELTA-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose-r2.patch: openai/gpt-6.3-astra | 46 cuts applied, 0 not found | - | - | 78 s |
| reader docs-prose-r2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose-r2.patch

Cut text: `/srv/lanes/council/FINDINGS-UPSTREAM-DELTA-A2/round-2/cut-docs-prose-r2.patch` (46 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "None of them gives a qube a new way to read or change another qube or dom0." WITH "None gives a qube a new way to read or change another qube or dom0."
- REPLACE "The maintainers partly fixed the guest-reboot bug that day, before our note was reviewed." WITH "The maintainers partly fixed the guest-reboot bug that day, before our review."
- REPLACE "The commit list comes from the reflog of each clone since the fetch of 12 December 07:07 UTC, and GitHub's push records for all 204 default branches agree with it." WITH "GitHub's push records for all 204 default branches match the clone reflogs since the 12 December 07:07 UTC fetch."
- REPLACE "The 62 commits on the non-default `release4.3` branch of qubes-core-admin (versions 4.3.54 and 4.3.55) are covered under [Other branches](#other-branches)." WITH "See [Other branches](#other-branches) for the 62 qubes-core-admin `release4.3` commits (versions 4.3.54 and 4.3.55)."
- REPLACE "Where the two passes disagree, the verification pass takes precedence." WITH "Where the passes disagree, the verification pass wins."
- REPLACE "As merged, the stop handler called a method that doesn't exist." WITH "As merged, the stop handler called a nonexistent method."
- REPLACE "This holds for every qube, because the template change is not tied to `allowed_reboots`." WITH "This affects every qube, regardless of `allowed_reboots`."
- REPLACE "The reset event for `default_allowed_reboots` names the `netvm` property, and the new integration test waited for the wrong event name." WITH "The `default_allowed_reboots` reset event names `netvm`. The integration test waited for the wrong event name."
- REPLACE "The qmemman reservation and the event name are still as described on `main` at `fb2b66d8`, checked on 16 December." WITH "Both the qmemman and reset-event bugs remained on `main` at `fb2b66d8` on 16 December."
- REPLACE "Our planned note on #810 was held because marmarek's report came first." WITH "We held our #810 note because marmarek reported it first."
- REPLACE "These observations come from code review, without live tests." WITH "Code review only, without live tests."
- REPLACE "The qubes-core-admin unit tests ran on both tips in a container built from the project's CI image." WITH "We ran the qubes-core-admin unit tests on both tips in a container built from the project's CI image."
- REPLACE "For 16 qubes-core-admin PRs, the tests they touch had the same failures on the PR head and the merge." WITH "For 16 qubes-core-admin PRs, the affected tests failed identically on the PR head and the merge."
- REPLACE "Each of the 18 was compared with its original by the lines it adds and removes ([details][checks])." WITH "We compared each with its original by added and removed lines ([details][checks])."
- REPLACE "The draft page of the verification pass claimed a stubdom compile check and a clean sanitizer build." WITH "The verification draft claimed a stubdom compile check and a clean sanitizer build."
- REPLACE "The saved compile log has no stubdom build, and the sanitizer build compiled but did not link because the container lacked `libasan`." WITH "The log shows no stubdom build. The sanitizer build compiled but failed to link because the container lacked `libasan`."
- REPLACE "The reboot feature came from [QubesOS/qubes-core-admin#810][pr810]. It hits every qube, not only the ones that opted into `allowed_reboots`, because the libvirt template now keeps every rebooting domain instead of destroying it." WITH "[QubesOS/qubes-core-admin#810][pr810] added the reboot feature. The bug affects every qube regardless of `allowed_reboots`, because the libvirt template now keeps every rebooting domain instead of destroying it."
- REPLACE "Nothing was posted upstream. marmarek had already reported the failure when our note came up for review, and the two remaining slips are not user-visible on their own." WITH "We posted nothing upstream because marmarek had already reported the failure and neither remaining slip is user-visible on its own."
- REPLACE "What the qube gets is limited to itself." WITH "Only that qube is affected."
- REPLACE "A qube can hold the same memory by just staying running." WITH "A running qube can hold the same memory."
- REPLACE "Three unit-only runs against the three packages gave fail, pass, fail" WITH "The three unit-only runs gave fail, pass, fail"
- REPLACE "The fourth slip was checked by reading the installed file in the unit tests, and the restart that test expects was watched live in arm 2." WITH "The unit tests checked the installed file for slip 4. Arm 2 showed the expected restart live."
- REPLACE "Other exits of the stop handler that the first pass found by reading the code." WITH "Other stop-handler exits found in the first code review."
- REPLACE "This test patch was never submitted. Upstream has since fixed the two slips that its changes to `qubesvm.py` and `misc.py` address." WITH "We never submitted this test patch. Upstream has since fixed the slips in `qubesvm.py` and `misc.py`."
- REPLACE "Its working note is in [`work/REBASE-1006/followup-main-reboot-path.md`](../../work/REBASE-1006/followup-main-reboot-path.md) (working material, not a reviewed page)." WITH "See the [unreviewed working note](../../work/REBASE-1006/followup-main-reboot-path.md)."
- REPLACE "The two findings of the audit were tested live. Their proofs are" WITH "Both findings were tested live. See"
- REPLACE "It names the same four repositories and the same final commits." WITH "It names the same four repositories and final commits."
- REPLACE "The container was built from the Qubes CI image `sha256:01037ac4` and the test requirements of the repository." WITH "The container used the Qubes CI image `sha256:01037ac4` and the repository's test requirements."
- DELETE "The new tip has 8 more passing tests."
- REPLACE "For 16 of the qubes-core-admin pull requests, the test files that each one touches ran on its head and on its merge into the new tip." WITH "For 16 qubes-core-admin PRs, we ran the affected test files on each PR head and its merge into the new tip."
- REPLACE "The results are in [`runtests.out`](runtests.out), with the lists of failed tests in [`tests.json`](tests.json)." WITH "See [`runtests.out`](runtests.out) for results and [`tests.json`](tests.json) for failed tests."
- REPLACE "Only the runs of #1014, #1017, #1019, #1022 and #1029 had failures, all from the container limits above." WITH "Only #1014, #1017, #1019, #1022 and #1029 had failures, all from the container limits above."
- REPLACE "The `release4.3` branch of qubes-core-admin moved by 62 commits, up to version 4.3.55." WITH "qubes-core-admin `release4.3` advanced 62 commits to version 4.3.55."
- REPLACE "They expect clones of the repositories with the heads of the pull requests fetched." WITH "They expect repository clones with the PR heads fetched."
- REPLACE "Tests of the pull requests in the other three repositories, beyond the merge." WITH "Tests beyond merge checks for PRs in the other three repositories."
- REPLACE "The runs below show it on the stock qrexec-daemon of Qubes OS 4.3.2 and on each of the four blocking calls, with libvchan built from `main` at `866285a`." WITH "The runs show it on the stock Qubes OS 4.3.2 qrexec-daemon and all four blocking calls, with libvchan built from `main` at `866285a`."
- REPLACE "The actor is a compromised qube acting as the vchan peer." WITH "The vchan peer is a compromised qube."
- REPLACE "It can only affect the dom0 helper that serves that same qube with a blocking call." WITH "It can affect only its own dom0 helper during a blocking call."
- REPLACE "Under the Qubes threat model a denial of service of this kind is not a security issue." WITH "The Qubes threat model excludes this kind of denial of service."
- REPLACE "marmarek reported two things while reviewing #48 that he could not reproduce later:" WITH "While reviewing #48, marmarek reported two problems he couldn't reproduce later:"
- REPLACE "With #48 the daemon ran with two threads, the second being the watch reader of libxenstore." WITH "With #48 the daemon had two threads, including libxenstore's watch reader."
- REPLACE "The verification pass read how they use the select descriptor and `fork()` and found nothing to report, but ran no guest program against them." WITH "The verification pass found nothing in their use of the select descriptor and `fork()` but ran no guest program against them."
- REPLACE "The sanitizer build failed to link. The logs show no stubdom build." WITH "The logs show no stubdom build."
- REPLACE "It is test material from the verification pass (the model is in the table below) and was not sent anywhere." WITH "The verification pass used it only for testing and never submitted it."
- REPLACE "Models used for each step, from the transcripts and records of the passes, refusal fallbacks included" WITH "Models by step, including refusal fallbacks, from transcripts and review records"
- REPLACE "the prose critique of this page: see the [audit notes](../../docs/audits/upstream-delta-2026-12-14.md)" WITH "prose critique: see the [audit notes](../../docs/audits/upstream-delta-2026-12-14.md)"

### Reader

1. This documents an audit of 16 commits across four Qubes OS repositories between 12 and 14 December 2026. It reports two reliability bugs confirmed on a live system, explains which parts upstream has fixed, and records the effects on existing pull requests.

2. On the affected development version, a qube that rebooted could leave a dead Xen domain behind and become impossible to start again. Upstream fixed that failure, but two related bugs remain. Separately, a misbehaving qube can still leave its own dom0 helper stuck after destruction, requiring manual cleanup. Neither finding demonstrated a loss of isolation.

3. It adds an audit report and three supporting evidence pages. The test patches demonstrate possible fixes but aren't submitted as part of this documentation change.

4. Comparing the original packages, patched packages and original packages again helps establish whether the changes explain the observed results. Keeping the evidence on separate pages lets readers check individual findings without reading every log.

5. I'd check four points before merging:
   - The audit says the affected tests failed for 16 PRs, but the supporting page says only five PRs had failures. Which is correct?
   - The reboot proof describes five tests as “one per slip plus the two reboot scenarios.” Four slips plus two scenarios suggests six tests.
   - “Neither crosses a qube boundary” is confusing when one finding affects a dom0 process. I'd distinguish the observed effect from the absence of an isolation breach.
   - The hardening section says “Code review only, without live tests.” Its last row includes live measurements. Which observations does that qualification cover?

6. I would have skipped these sentences:

   > Where the passes disagree, the verification pass wins.

   > The "name protection" in the subject is the leading underscore of a Python name.

   > The three unit-only runs gave fail, pass, fail.

   > These files back the general checks of the [audit notes](../../docs/audits/upstream-delta-2026-12-14.md).

   > Both findings were tested live.

7. There is no “Testing and verification” fold in the supplied text. I'd open the two linked proof pages instead, particularly to check which package versions reproduced each failure and what remained untested.
