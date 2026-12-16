1. Lowering an interface qube’s global Admin API permissions in pillar leaves its old write access in place. This change makes the Salt state remove obsolete permissions when the user reapplies it.

2. Users who switch an interface qube from `rwx` to `ro` or remove the setting still leave it with global write access. An attacker controlling that qube can still create qubes and change global properties in dom0.

3. The state adds the configured permissions and removes matching entries from the other file. If neither permission is configured, it removes matching entries from both files.

4. Appending entries alone cannot revoke earlier grants. Matching only the exact lines the state writes limits what gets deleted, although identical manually added entries are also removed.

5. Is deleting identical manually added entries intentional? Is disabling the pillar top supposed to revoke existing grants? I’d also check both directions of the permission switch, removal of the setting, and preservation of other qubes’ entries.

6. I skimmed these two sentences:
   > The user switches from `rwx` to `ro` or removes the setting, then reapplies the state.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.

7. Yes. I’d want to see that the formerly permitted writes actually fail after the change and that read access still works. I’d also check how the 4.4.0 RPM tests relate to the stock 4.3.19-1 reproduction.
