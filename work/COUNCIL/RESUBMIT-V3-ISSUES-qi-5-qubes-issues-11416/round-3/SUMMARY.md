# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416/round-3/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls sys-gui keeps global write access to the dom0 Admin API, even after the user lowers its global permissions to read-only." WITH "An attacker controlling sys-gui keeps global write access to the dom0 Admin API after the user lowers its global permissions to read-only."
- REPLACE "Tested with the stock package: after I changed the value to `ro`, sys-gui created a qube with `admin.vm.Create.AppVM`." WITH "On the stock package, sys-gui created a qube after the switch to `ro`."
- REPLACE "Cause: the state appends the policy lines for the current `admin-global-permissions` value and never removes the lines left from an earlier value." WITH "Cause: the state appends policy lines for the current `admin-global-permissions` value but never removes old ones."
- REPLACE "Fix: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (open). The fix removes those leftover lines." WITH "Fix: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (open) removes the leftover lines."

### Reader

1. The Salt state for sys-gui adds Admin API permissions but never revokes the old ones. Switching from `rwx` to `ro` leaves sys-gui able to create qubes and change global properties.

2. Users who enabled sys-gui with the shipped permissions and later restricted or removed them get a successful Salt run but retain the old access. An attacker controlling sys-gui can still write to the dom0 Admin API.

3. The linked PR removes leftover policy lines when permissions change.

4. The stale policy lines explain why a fresh `ro` setup refuses the same call that succeeds after a downgrade. Removing them makes the resulting policy match the configured permissions.

5. I’d check that removing the pillar key clears both sets of permissions, switching back to `rwx` works, and repeated runs preserve unrelated policy entries. I’d also check the GPU and VNC variants.

6. “Its GPU and VNC variants use the same state.”

   “On the stock package, sys-gui created a qube after the switch to `ro`.”

   “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There’s no “Testing and verification” section here. I’d open “Decisive lines” to confirm the successful Salt run and subsequent qube creation. Before merging, I’d look for the corresponding post-fix result in the linked PR.
