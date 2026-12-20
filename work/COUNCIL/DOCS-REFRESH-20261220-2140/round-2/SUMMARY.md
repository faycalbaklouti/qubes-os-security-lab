# Council DOCS-REFRESH-20261220-2140, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.round2.patch: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 39 s |
| reader docs.round2.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 63 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.round2.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261220-2140/round-2/cut-docs.round2.patch` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the fix for the Arch Linux template updates of [#11425][i11425]" WITH "the fix for updating Arch Linux templates ([#11425][i11425])"
- REPLACE "The R4.3 repositories still have no `qubes-vm-gui` newer than 4.3.21-1, so the update still fails there" WITH "The R4.3 repositories have no `qubes-vm-gui` newer than 4.3.21-1, so the update still fails"
- REPLACE "marmarek requested changes on 20 December 2026, and the audit replied the same day." WITH "On 20 December 2026 marmarek requested changes and the audit replied."
- REPLACE "The audit replied that day that the fix keeps the name because the relay finds a RemoteVM only by name" WITH "The audit replied that day: the fix keeps the name because the relay finds a RemoteVM only by name"
- REPLACE "We replied that day that the fix keeps the name because the relay requires a name and `self.target` can be a UUID." WITH "We replied that day: the fix keeps the name because the relay requires one and `self.target` can be a UUID."

### Reader

1. **What is this about?**

The audit tracker updates three fixes as of 20 December 2026. The RemoteVM and fwupd fixes are still under review, while the Arch Linux template fix has merged but isn't available to R4.3 users yet.

2. **What goes wrong today, and for whom?**

- In opt-in RemoteVM setups, qrexec passes the requested target to the relay instead of the target selected by policy.
- A compromised UpdateVM can make upstream fwupd's `update-heads` stage firmware using unsigned metadata. The package shipped with Qubes OS 4.3.2 rejects it.
- R4.3 users still can't update affected Arch Linux templates with the packages in the repositories.

3. **What does the change do?**

It records the maintainers' requests and the audit's replies, updates the status tables and advisories, and links the failed R4.3 update test alongside the workaround. It changes documentation only.

4. **Why this approach?**

The relay requires a name because `self.target` can still contain a UUID after a policy redirect. For fwupd, the maintainer wants to avoid external verification tools; whether to remove `update-heads` or reuse verified metadata remains undecided. The Arch workaround stays because merging into `main` hasn't fixed the shipped package.

5. **What would you check or ask before merging?**

I'd check the linked review replies against both summaries, confirm the UUID redirect test supports the explanation, and verify that the Arch test record covers the stated R4.3 repositories. I'd also check that the new proof link and workaround reference resolve.

6. **Which sentences did you skim or would you have skipped?**

- “As of 14 December no upstream issue or pull request covered it.”
- “This tracker didn't file an issue, because fwupd's issue forms ask the reporter to confirm that no AI agent filed it.”
- “I am getting a bit frustrated by the amount of code the qubes support requires.”
- “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53, 15:53 and 21:56 UTC.”

7. **Would you open “Testing and verification”? Why or why not?**

There's no such section in the supplied text. I'd open the linked Arch test record because the distinction between a merged fix and an available package determines whether users still need the workaround.
