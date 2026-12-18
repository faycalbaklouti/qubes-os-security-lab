1. This rewrites 26 proof READMEs for Qubes OS fixes and investigations. It explains what each test showed, identifies the version tested and points readers to separate results for later revisions.

2. A maintainer following an old proof link could mistake the results for evidence about the current pull request. For example, the Gentoo tests cover firewall fixes that are no longer in PR #41.

3. The pages put the observed result first, give the upstream status as of 18 December 2026, and distinguish live tests from container and harness checks. They also identify what wasn't tested and link to the raw evidence.

4. Keeping the original results alongside links to newer tests lets readers trace a claim back to the code that produced it. The reason for updating these 26 pages together is not stated.

5. I'd check that the revision links resolve and the recorded commits match the builds in the logs. I'd also check whether the earlier results are clearly labelled in every title. For example, the title for #366 describes the PR generally, although this run covered the menu change before the notification fixes were added.

6. I skimmed these sentences after their first occurrence:

   - “Both builds ran on bare-metal Qubes OS 4.3.2.”
   - “KSM was off in dom0.”
   - “No result here is a timing or memory figure.”
   - “KSM is off in this dom0, and no result here is a timing or memory figure.”
   - “The upstream unit tests pass: 355 on `main` and 356 with the whole series, which adds one test for another record (`logs/unit-tests.log`).”
   - “On the `v4.3.26` tag the same 11 tests of other pages fail with and without the commits in this test container.”
   - “The `release4.3` branch head has the test updates for them.”
   - “`black` 26.5.1 and `pylint` with the repository's settings report nothing on the changed files.”
   - “The unit tests ran on trees that contain all eleven commits of this check.”
   - “Written with AI assistance.”

7. No “Testing and verification” section appears in the supplied text. The results are already visible. I'd open the linked logs where the distinction between the original and revised tests matters, particularly for Gentoo #41.
