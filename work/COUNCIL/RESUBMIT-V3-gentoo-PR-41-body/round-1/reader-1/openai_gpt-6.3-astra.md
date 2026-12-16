1. A compromised Git server can make a Gentoo template build install an older, legitimately signed Qubes release under a newer version number. The fix checks that the signed tag names the requested release and points to the commit Portage builds.

2. Gentoo template users building or updating Qubes packages from this overlay can unknowingly install older code. For example, Portage installed `qubes-gui-common-4.2.5` with the 4.2.2 header, which uses protocol 1.6 instead of 1.7. The server can substitute only releases signed by Qubes developers.

3. Release ebuilds now require a trusted tag on HEAD whose signed name matches the requested tag. Live ebuilds still accept any trusted tag on HEAD.

4. The signature authenticates the name inside the tag object. The server can change the Git ref without invalidating that signature. Checking HEAD also ties verification to the source Portage actually builds.

5. I'd check that both forms of substitution described in the second paragraph fail, that a legitimate release still builds when several tags point to the same commit, and that live ebuilds retain their existing behavior.

6. I skimmed these sentences:
   - “In a gentoo-minimal qube on Qubes OS 4.3.2, stock `release4.2` installed `qubes-gui-common-4.2.5` with the 4.2.2 header (protocol 1.6 instead of 1.7).”
   - “No R4.3 template repository lists a Gentoo template.”
   - “The same trust check applies.”
   - “Written with AI assistance: AI agents found the bug, wrote the patch and this text and ran the tests above, and no person checked them by hand.”

7. Yes. I'd want to see which substitution cases were tested and whether the regression tests exercised real Portage builds. I'd also want to understand what the “Reverted” run establishes.
