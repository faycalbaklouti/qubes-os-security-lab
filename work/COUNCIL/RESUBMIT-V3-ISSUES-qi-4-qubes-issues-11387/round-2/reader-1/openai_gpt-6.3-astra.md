1. An attacker controlling the Git server used for a Gentoo template build can substitute an older Qubes release for the requested one. The overlay accepts the substitution because it checks for a trusted signature on any tag pointing to the commit.

2. People building Qubes components through the Gentoo overlay could install older code under a newer version number. The attacker is limited to releases signed by Qubes developers. The verification failure was reproduced outside Portage.

3. QubesOS/qubes-gentoo#41 requires a signature on the requested tag itself.

4. A trusted signature on another tag proves that a developer signed the commit as part of a release, but it doesn't establish that the commit belongs to the requested release.

5. I'd check whether the fix verifies that the signed tag object names the requested release. I'd also want an actual Portage build confirming that the substitution fails and a legitimate release still builds. The proof link is still `PROOF_URL`.

6. I would have skimmed these sentences:
   - “The default is github.com over HTTPS.”
   - “Tested on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4.”
   - “The PR also covers the `gentoo-minimal` net qube problem.”
   - “Written with AI assistance: an AI agent found the bug, ran the steps and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to see the rejection and successful verification results for the fix.
