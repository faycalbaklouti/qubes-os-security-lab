# Council RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416, round 1 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 58 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416/round-1/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "With that access sys-gui can still create qubes and set global properties." WITH "sys-gui can still create qubes and set global properties."
- DELETE "The user lowers the permission in pillar and applies the state again, and Salt reports success."
- REPLACE "This affects only users who opted into sys-gui and lowered its permission after the first setup. It also affects users who removed the key to get the limited sys-gui described in #11323." WITH "This affects only users who opted into sys-gui and then lowered its permissions or removed the key for the limited setup described in #11323."
- REPLACE "I tested the stock qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41 package on Qubes OS 4.3.2. After I changed the value to `ro`, sys-gui created a qube with `admin.vm.Create.AppVM`." WITH "On Qubes OS 4.3.2 with stock 4.3.19-1.fc41, sys-gui created a qube after the change to `ro`."
- REPLACE "dom0 refuses the call (`Request refused`), as it does when pillar already has `ro` before the first setup." WITH "dom0 refuses the call (`Request refused`), as it does with `ro` set before initial setup."
- REPLACE "Cause: the state appends the policy lines for the current value of `admin-global-permissions`, but it never removes the lines of the other value. The rwx lines from the first setup stay in `/etc/qubes/policy.d/include/admin-global-rwx`." WITH "Cause: the state appends policy lines for the current `admin-global-permissions` value without removing those for the other value."
- REPLACE "With it, the state also removes the lines of the other value." WITH "The fix removes the other value's policy lines."

### Reader

1. Lowering sys-gui's global permissions after setup leaves its old write permissions in place. Salt reports success, but a compromised sys-gui can still create qubes and change global properties in dom0.

2. Users who enabled sys-gui with the default `rwx` permissions and later switched to `ro` or removed the permission key retain access they intended to revoke.

3. The linked fix removes the policy lines for the previous permission setting.

4. Salt currently appends the new policy lines without removing the old ones. Removing the obsolete entries makes the effective permissions match the configuration.

5. Does removing the pillar key clear both sets of permissions? I'd also check that switching back to `rwx` works, repeated highstates leave the policy unchanged, and unrelated policy entries survive.

6. I would have skimmed these sentences:
   - “On Qubes OS 4.3.2 with stock 4.3.19-1.fc41, sys-gui created a qube after the change to `ro`.”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to check that the successful API call followed the second highstate. I'd look at the linked PR for evidence that the fix revokes access.
