# Council DOCS-REFRESH-20261220-2140, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.round3.patch: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 38 s |
| reader docs.round3.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.round3.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261220-2140/round-3/cut-docs.round3.patch` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The fix now removes the published pacman master key from the keyring that pacman uses, wherever pacman's configuration puts that keyring" WITH "It now removes the published pacman master key from whichever keyring pacman is configured to use"
- REPLACE "On 20 December the audit revised `#712` as he asked: it now removes the published key from the keyring that pacman uses, wherever GPGDir in pacman.conf points" WITH "On 20 December the audit revised `#712` as requested. It now removes the published key from whichever keyring GPGDir in pacman.conf selects"
- REPLACE "On 20 December we pushed a revision that drops `--gpgdir`, so the fix now changes the keyring that pacman uses, wherever it is." WITH "On 20 December we pushed a revision dropping `--gpgdir` so the fix updates whichever keyring pacman uses."
- REPLACE "He requested changes to the still-open fix for installed templates that day. The audit revised that fix on 20 December 2026, and it is still open." WITH "He requested changes to the fix for installed templates that day. The audit revised it on 20 December 2026. It remains open."

### Reader

1. **What is this about?**  
   This updates the audit’s findings and workarounds as of 20 December 2026. It distinguishes fixes that maintainers have merged from fixes users can actually install, and records the outstanding reviews of the Arch Linux, RemoteVM and fwupd fixes.

2. **What goes wrong today, and for whom?**  
   - Arch Linux community template users still receive a published pacman master secret key, even on new installs. R4.3 users also still hit the GUI package dependency failure when updating their templates.
   - In opt-in RemoteVM setups, qrexec passes the requested target rather than the target resolved by policy.
   - A compromised UpdateVM can make upstream fwupd stage firmware in dom0 using unsigned metadata. The package shipped with Qubes OS 4.3.2 rejects it.

3. **What does the change do?**  
   It updates the README, advisories, upstream status and workaround instructions. It records the revised pacman keyring fix, explains the RemoteVM review response, documents the unresolved fwupd design question and links the Arch Linux package test results. It changes no software.

4. **Why this approach?**  
   Users still need both Arch Linux workarounds because the merged fixes haven't reached the published templates or R4.3 packages. The revised key removal follows pacman’s configured keyring. The RemoteVM relay requires a name, even when policy specifies a UUID. For fwupd, the aim is to avoid additional verification tools in dom0.

5. **What would you check or ask before merging?**  
   - Do the linked test records support the claims about custom pacman keyrings and the latest R4.3 package?
   - Does the RemoteVM UUID redirect test demonstrate why `self.target` cannot replace the resolved name?
   - Do the linked reviews still match the reported states, particularly the two unresolved fwupd alternatives?
   - Can the status pages give the latest decision first and leave the earlier discussion to the linked threads?

6. **Sentences I skimmed or would have skipped:**
   - “All three were open on 17 December 2026.”
   - “On 16 December DemiMarie asked on `#712` whether it should also import a revocation for the published keys, and the audit answered the same day.”
   - “As of 14 December no upstream issue or pull request covered it.”
   - “This tracker didn't file an issue, because fwupd's issue forms ask the reporter to confirm that no AI agent filed it.”
   - “I am getting a bit frustrated by the amount of code the qubes support requires.”
   - “GitHub was checked again at 20:30 UTC, on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC, and on 20 December at 09:53, 15:53 and 21:56 UTC.”

7. **Would you open “Testing and verification”? Why or why not?**  
   There is no such collapsed section in the supplied text. I would open the two new Arch Linux test records because they support decisions users need to make now: which keyring to repair and whether they can stop using the update workaround.
