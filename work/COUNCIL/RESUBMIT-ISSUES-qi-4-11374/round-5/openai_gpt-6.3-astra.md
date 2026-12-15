BLOCKING: none

NON-BLOCKING:
- Disclosure (S6) | Keep Gemini 4 Carbon under review. Round 4 records its first completed review. The single warning concerns the required attribution line. [Marek’s disclosure guidance](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338) favors stating who did what; the user’s rule requires every model.
- Policy qualification (W4, T3, T7) | Keep the deletion. The summary already specifies both policy conditions, and the test limitation remains explicit. Repeating the qualification adds no evidence. [Ben’s feedback on repetition](https://github.com/QubesOS/qubes-core-admin/pull/905) supports cutting it.
- Release wording (W7, S6, T2) | Keep “That code came with QubesOS/qubes-core-admin@c62902d2bb4b.” The subject now identifies what the commit introduced without ambiguity. Retain the development package version and R4.3 distinction, consistent with [#11086](https://github.com/QubesOS/qubes-issues/issues/11086) and [#11046](https://github.com/QubesOS/qubes-issues/issues/11046).
- Issue structure and evidence (W1, S1, T1, T7) | Keep the existing issue and title, six headings, symptom first, both API names, numbered commands, linked Shutdown precedent, first failing assertion and shared parser link. The source supports both calls; the failing run establishes only the first. Keep that distinction. See [#11042](https://github.com/QubesOS/qubes-issues/issues/11042), [#11414](https://github.com/QubesOS/qubes-issues/issues/11414) and [#11298](https://github.com/QubesOS/qubes-issues/issues/11298).
- Publication prerequisites | Replace `PROOF_URL` with the published test record before posting. Keep the existing classification check and release-label discrepancy with the judge. Neither is introduced by these edits. The unit test alone does not establish a policy violation. See [#9044](https://github.com/QubesOS/qubes-issues/issues/9044).

CHOICE: A. Keep all three edits. The visible assertion and linked test record establish the unit-test result. Leave the live traces with [the fix PR](https://github.com/QubesOS/qubes-core-admin/pull/1017). B duplicates evidence; C retains superseded claims and unnecessary detail.

VERDICT: ready
