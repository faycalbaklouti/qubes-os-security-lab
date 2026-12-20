# Council DOCS-REFRESH-20261220-0933, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.round2.patch: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 68 s |
| reader docs.round2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.round2.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261220-0933/round-2/cut-docs.round2.patch` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Kicksecure fixed the sdwdate finding on its own in `master` on 20 December 2026. No release has the fix yet." WITH "Kicksecure merged its own sdwdate fix into `master` on 20 December 2026. No release has it yet."
- REPLACE "Zrubi, who wrote the pull request," WITH "Zrubi, the pull request author,"
- REPLACE "On 20 December Zrubi, the author of the pull request, [reworked it][rework] so that it changes no core code, and kept it for disposables only." WITH "On 20 December Zrubi, the pull request author, [reworked it][rework]. It now changes no core code and still applies only to disposables."
- REPLACE "Kicksecure fixed the sdwdate bug on its own in `master` on 20 December 2026." WITH "Kicksecure merged its own sdwdate fix into `master` on 20 December 2026."
- REPLACE "The author writes that the reworked handler acts only on disposables with `auto_cleanup`, so it doesn't change named disposables." WITH "The author says the revised handler acts only on disposables with `auto_cleanup`, so named disposables are unchanged."

### Reader

1. **What is this about?**  
   The audit documentation catches up with two upstream changes on 20 December 2026. Kicksecure independently fixed the sdwdate problem, and the author of qubes-core-admin#1013 revised the proposed SR-IOV extension without addressing the restore permission question.

2. **What goes wrong today, and for whom?**  
   Readers could mistake an unreported sdwdate finding for one that nobody has fixed, or assume the audit tested the latest revision of #1013. No sdwdate release contains the fix yet. The restore concern affects only users of the proposed extension, not released Qubes OS.

3. **What does the change do?**  
   It updates the advisories, upstream status and patch index. It identifies which revision the restore and functional tests covered, records the author's response and distinguishes the author's description of the revised handler from independently tested behavior.

4. **Why this approach?**  
   It keeps the original test results useful without claiming they cover the reworked code. It also distinguishes an upstream fix from a released fix and from a patch submitted by the audit.

5. **What would you check or ask before merging?**  
   I'd check the linked sdwdate commit and latest release tag, and confirm the two #1013 revisions against the author's comment. Does the revised handler also address the possible `KeyError`, or only the named-disposable concern? I'd also check whether the upstream status entry should attribute the remaining restore behavior to the author, since the audit hasn't retested it.

6. **Which sentences did you skim or would you skip?**
   - “It was last checked on 18 December 2026 at 05:57 UTC against GitHub, the mailing lists and their archives, the mail of this audit and the code of the projects.”
   - “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53 UTC.”
   - “The fixed findings follow at the end.”
   - “That day several other issues and pull requests were still open, and some patches were not sent ([Where they were sent](#where-they-were-sent)).”

7. **Would you open “Testing and verification”? Why or why not?**  
   No such section is visible. For this documentation update, I'd follow the upstream code and comment links instead. The distinction between the tested revision and the untested rework is already visible.
