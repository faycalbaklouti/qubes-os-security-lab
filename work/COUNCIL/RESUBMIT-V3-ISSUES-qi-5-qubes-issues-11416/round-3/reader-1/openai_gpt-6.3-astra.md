1. The Salt state for sys-gui adds Admin API permissions but never revokes the old ones. Switching from `rwx` to `ro` leaves sys-gui able to create qubes and change global properties.

2. Users who enabled sys-gui with the shipped permissions and later restricted or removed them get a successful Salt run but retain the old access. An attacker controlling sys-gui can still write to the dom0 Admin API.

3. The linked PR removes leftover policy lines when permissions change.

4. The stale policy lines explain why a fresh `ro` setup refuses the same call that succeeds after a downgrade. Removing them makes the resulting policy match the configured permissions.

5. I’d check that removing the pillar key clears both sets of permissions, switching back to `rwx` works, and repeated runs preserve unrelated policy entries. I’d also check the GPU and VNC variants.

6. “Its GPU and VNC variants use the same state.”

   “On the stock package, sys-gui created a qube after the switch to `ro`.”

   “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with no step done by hand.”

7. There’s no “Testing and verification” section here. I’d open “Decisive lines” to confirm the successful Salt run and subsequent qube creation. Before merging, I’d look for the corresponding post-fix result in the linked PR.
