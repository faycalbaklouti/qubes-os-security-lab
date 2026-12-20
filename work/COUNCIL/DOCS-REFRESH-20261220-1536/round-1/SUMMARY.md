# Council DOCS-REFRESH-20261220-1536, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.round1.patch: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 42 s |
| reader docs.round1.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.round1.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261220-1536/round-1/cut-docs.round1.patch` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "marmarek reviewed our fix for the RemoteVM routing bug, [qubes-core-qrexec#263][pr-qubes-core-qrexec-263] (`sec:mid`), and requested changes." WITH "marmarek requested changes to our RemoteVM routing fix, [qubes-core-qrexec#263][pr-qubes-core-qrexec-263] (`sec:mid`)."
- REPLACE "On the line the fix changes, he asked:" WITH "On the changed line, he asked:"
- REPLACE "Kicksecure fixed the sdwdate finding of [advisory 34][a2-34] on its own in `master`. No sdwdate release has the fix yet." WITH "Kicksecure independently fixed the sdwdate bug in `master` ([advisory 34][a2-34]). No release includes it yet."
- REPLACE "the open pull request behind [advisory 67][a2-67-low]" WITH "the open PR behind [advisory 67][a2-67-low]"
- REPLACE "[qubes-core-qrexec#263][pr263] is open. It fixes the RemoteVM item." WITH "The RemoteVM fix [qubes-core-qrexec#263][pr263] is open."
- REPLACE "On 20 December 2026 marmarek requested changes to the pull request." WITH "On 20 December 2026 marmarek requested changes."
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "Confirmed security findings still awaiting upstream fixes appear first, by descending priority, with each project's response."
- REPLACE "marmarek requested changes to the pull request on 20 December 2026." WITH "marmarek requested changes on 20 December 2026."

### Reader

1. **What is this about?**  
   This updates the audit’s upstream status for 20 December 2026. The RemoteVM routing fix has received a change request, Kicksecure has fixed the sdwdate bug but hasn’t released it, and the paranoid restore concern remains unresolved.

2. **What goes wrong today, and for whom?**  
   When several RemoteVMs share a relay qube, a call can reach a different RemoteVM than the user approved or the policy specified. The receiving system’s policy still applies. The effects of the sdwdate and paranoid restore bugs are not stated in the new entries.

3. **What does the change do?**  
   It moves qubes-core-qrexec#263 from “No reaction yet” to “Fix under review” and updates the corresponding counts, advisory, index and workaround. It records the other two upstream developments in the README. No software changes.

4. **Why this approach?**  
   The maintainer’s review meets the tracker’s definition of a fix under review. The separate release status makes clear that users cannot install the sdwdate fix yet.

5. **What would you check or ask before merging?**  
   I’d check the three upstream references, confirm that no sdwdate release contains the fix, and verify that advisory 34 reflects that distinction. I’d also check the advisory links for 34 and 67, since the status page uses those numbers for other findings. The revised counts still add up to 104.

6. **Which sentences would you skip?**
   - “On the changed line, he asked: "`self.target` as in the non-remote case?"”
   - “It fixes the RemoteVM item.”
   - “On the line the fix changes, he asked: "`self.target` as in the non-remote case?"” (Repeated in the advisory and upstream status.)
   - “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53 and 15:53 UTC.”

7. **Would you open “Testing and verification”?**  
   No such section is visible. For this documentation update, I’d check the linked upstream reviews, release status and counts rather than reopen the original software test results.
