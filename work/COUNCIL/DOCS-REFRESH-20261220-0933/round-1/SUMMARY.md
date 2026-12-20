# Council DOCS-REFRESH-20261220-0933, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.round1.patch: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 43 s |
| reader docs.round1.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.round1.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261220-0933/round-1/cut-docs.round1.patch` (16 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Kicksecure fixed the sdwdate finding on its own in `master` on 20 December 2026, and no release has the fix yet." WITH "Kicksecure independently fixed sdwdate in `master` on 20 December 2026. No release has the fix yet."
- REPLACE "No sdwdate release has the fix yet: the newest tag, `29.7-1`, doesn't contain it." WITH "No sdwdate release has the fix, including the latest tag, `29.7-1`."
- REPLACE "Both tested the pull request at commit b4f3f4ce." WITH "Both tested commit b4f3f4ce."
- REPLACE "The pull request as reworked on 20 December." WITH "The 20 December rework."
- REPLACE "Zrubi, who wrote the pull request, [reworked it][rework] on 20 December and wrote that this point is" WITH "The author, Zrubi, [reworked it][rework] on 20 December and wrote that this point is"
- REPLACE "On 20 December Zrubi, the author of the pull request, [reworked it][rework] so that it changes no core code, and kept it for disposables only." WITH "On 20 December Zrubi [reworked the pull request][rework] to avoid core changes and kept it limited to disposables."
- REPLACE "On this point the author wrote:" WITH "Zrubi wrote:"
- REPLACE "The author will add a rule if the maintainers say which one they want." WITH "Zrubi will add a rule if the maintainers choose one."
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "Confirmed security findings still open upstream appear in priority order, highest first, with each project's response."
- REPLACE "On 20 December Zrubi, who wrote the pull request, reworked it and wrote that this point is" WITH "On 20 December the author, Zrubi, reworked the pull request and wrote that this point is"
- DELETE "No fix yet."
- REPLACE "Kicksecure merged its own fix for the same bug into `master` on 20 December 2026." WITH "Kicksecure merged its own fix into `master` on 20 December 2026."
- REPLACE "Five are in what the pull request adds, and four are in existing qubes-core-admin code that it relies on." WITH "Five affect new code and four affect existing qubes-core-admin code the pull request relies on."
- REPLACE "The first pass used container tests, a spec check and two CI jobs of the pull request." WITH "It used container tests, a spec check and two pull request CI jobs."
- REPLACE "On 20 December 2026 the author force-pushed a reworked version, commit 2a475361, and none of these tests ran on it." WITH "On 20 December 2026 the author force-pushed commit 2a475361. None of these tests ran on the rework."
- REPLACE "The author announced a move of the assignment to the `domain-create-on-disk` event, and made it on 20 December 2026." WITH "The author moved the assignment to `domain-create-on-disk` on 20 December 2026, as announced."

### Reader

1. This updates the audit’s account of two upstream changes on 20 December 2026. Kicksecure fixed the sdwdate bug but hasn’t released the fix, and the author of qubes-core-admin#1013 reworked the proposed SR-IOV extension without resolving the paranoid-restore concern.

2. Released sdwdate versions still lack the fix. The effect on users isn’t stated in the visible text. With the proposed SR-IOV extension, an untrusted backup can cause disposables created from a restored template to receive a PCI virtual function. Only the unmerged proposal is affected.

3. It updates the advisories, upstream status and patch index. It identifies the revision tested for #1013, distinguishes those results from the untested rework, and records the author’s explanation about named disposables.

4. Readers need to distinguish a fix on `master` from one they can install, and results on an earlier revision from evidence about the current proposal.

5. I’d check the sdwdate commit and latest release tag, and compare the account of #1013 with the author’s comment. The upstream status entry should make clear that the extension is unmerged and the rework untested. Why does the patch index still introduce its table as the state on 18 December when it includes a 20 December fix?

6. I skimmed these sentences:

   - “It was last checked on 18 December 2026 at 05:57 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects.”
   - “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53 UTC.”
   - “The fixed findings follow at the end.”
   - “No fix yet.”

7. There’s no “Testing and verification” section in the supplied text. I’d follow the upstream links instead. The question for this documentation change is whether the recorded status and limits of the earlier tests are accurate.
