1. On Fedora-based vaults with SELinux enforcing, split-ssh silently ignores per-key restrictions when the agent service starts. Reloading the agent manually restores the restrictions.

2. Users who set key lifetimes, destination restrictions or confirmation requirements lose those protections at service startup. A client qube already allowed to use the agent can obtain signatures that the configured restrictions should prevent.

3. Not stated. The issue links to QubesOS/qubes-app-linux-split-ssh#3 but doesn't describe the fix.

4. Not stated.

5. I'd check that the fix applies all three restrictions at boot and after a service restart. I'd also check that an unreadable option file prevents the key from loading, while a key with no option file still loads normally. Does the fix require any broader SELinux permissions?

6. I skimmed these sentences:

   > Debian-based vaults probably aren't affected, since Debian templates have no SELinux.

   > Only a Debian 13 container was checked, not a Debian-based vault.

   > The lines below are cut from the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md)'s log, and the qube prompts are shortened.

7. There's no “Testing and verification” section. I would open “A client qube signing through the agent, shipped 1.1.0” because successful signing establishes the impact on the client qube more directly than a key remaining in the agent's listing.
