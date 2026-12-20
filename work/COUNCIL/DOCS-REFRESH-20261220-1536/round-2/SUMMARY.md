# Council DOCS-REFRESH-20261220-1536, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.round2.patch: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 79 s |
| reader docs.round2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.round2.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261220-1536/round-2/cut-docs.round2.patch` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Kicksecure fixed the sdwdate finding of [advisory 34][a2-34] on its own in `master`. No sdwdate release has the fix yet." WITH "Kicksecure's own fix for the sdwdate finding ([advisory 34][a2-34]) is in `master` but not yet in a release."

### Reader

1. This updates the audit’s upstream status for 20 December. The main news is that marmarek requested changes to the RemoteVM routing fix. It also reports progress on sdwdate and an unresolved concern about paranoid restore.

2. Users with several RemoteVMs behind one relay can have a call reach a different RemoteVM than the one they approved. The tracker still lists the fix as having received no response, even though a maintainer has reviewed it. The new sdwdate and paranoid restore entries don’t say what breaks or who is affected.

3. It moves the RemoteVM finding from “No reaction yet” to “Fix under review,” updates the counts and records the review request across the relevant pages. It adds the other two updates to the README. No code or workaround changes.

4. The tracker counts a maintainer reviewing a fix as “Fix under review.” The change also distinguishes a merged fix from one users can install.

5. I’d check the linked review, confirm the counts still total 104, and verify that Kicksecure hasn’t released its fix. Does “advisory 34” point to the sdwdate finding rather than the onion-grater finding also numbered 34? What exactly remains unresolved in paranoid restore?

6. I would have skimmed these sentences:

   - “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53 and 15:53 UTC.”
   - “On 20 December 2026 marmarek requested changes.”
   - “On the changed line, he asked: "`self.target` as in the non-remote case?"” (the second occurrence)
   - “marmarek requested changes on 20 December 2026.” (in WORKAROUNDS.md)

7. No. There’s no “Testing and verification” section in the supplied text. For this documentation update, I’d check the upstream references and the status counts rather than reopen the original routing tests.
