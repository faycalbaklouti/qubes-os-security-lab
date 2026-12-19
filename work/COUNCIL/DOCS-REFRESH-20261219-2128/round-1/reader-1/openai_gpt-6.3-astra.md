1. This updates the audit tracker after two upstream fixes on 19 December. The Arch Linux template builder fix has merged but hasn't reached users, while the corrected firewall examples are already published.

2. Users of the published Arch Linux templates still have a shared pacman master secret key, even on fresh installs. Anyone with the public RPM can sign packages those templates trust. Users who followed the old single-port firewall recipe allowed access to every listening TCP port in the target qube instead of just port 444.

3. It updates the README, advisory, workaround, upstream status and proof pages. It tells Arch users to rotate their keys even on new installs, records the outstanding review of the upgrade fix, and moves the firewall documentation finding into the fixed category.

4. Merging the builder fix doesn't protect anyone using the published templates. The firewall documentation is already corrected on both published branches, even though GitHub shows the PR as closed rather than merged.

5. I'd check the published Arch template versions, the status of both Arch PRs, and the firewall examples on both documentation branches. I'd also reconcile the advisory's “Not under Qubes” with the README's bare-metal test, and the definition of “Fixed upstream” with a published documentation fix. Does the corrected recipe also resolve the third example's rule-ordering problem?

6. I would have skipped these sentences:

   - “On 16 December DemiMarie asked on `#712` whether it should also import a revocation for the published keys, and the audit answered the same day.”
   - “All three were open on 17 December 2026.”
   - “Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?” (after its first occurrence)
   - “GitHub was checked again at 20:30 UTC and on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC.”
   - “Its first commit had the tree `6b9b9420` tested here.”
   - “A revision on 15 December replaced that commit, and the head is now `d7a88f06`.”
   - “Both pull requests opened on 14 December and were revised on 15 December.”
   - “The first versions of the two pull requests linked QubesOS__qubes-doc__connecttcp-single-port and QubesOS__qubes-doc__emergency-restore-verify-first.”

7. No such section is visible. For this documentation update, I'd follow the upstream and publication links rather than reopen the original reproduction logs. The question is which fixes users can get today.
