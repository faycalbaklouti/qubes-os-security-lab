1. Lowering sys-gui's global permissions after setup leaves its old write permissions in place. Salt reports success, but a compromised sys-gui can still create qubes and change global properties in dom0.

2. Users who enabled sys-gui with the default `rwx` permissions and later switched to `ro` or removed the permission key retain access they intended to revoke.

3. The linked fix removes the policy lines for the previous permission setting.

4. Salt currently appends the new policy lines without removing the old ones. Removing the obsolete entries makes the effective permissions match the configuration.

5. Does removing the pillar key clear both sets of permissions? I'd also check that switching back to `rwx` works, repeated highstates leave the policy unchanged, and unrelated policy entries survive.

6. I would have skimmed these sentences:
   - “On Qubes OS 4.3.2 with stock 4.3.19-1.fc41, sys-gui created a qube after the change to `ro`.”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to check that the successful API call followed the second highstate. I'd look at the linked PR for evidence that the fix revokes access.
