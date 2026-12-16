A compromised UpdateVM chooses which packages dom0 receives. In R4.3, dom0 accepts packages signed with any key in its RPM database, even keys no dom0 update repository uses. The UpdateVM can't sign packages itself, but it can offer existing dom0 development builds signed with the devel host key. I showed that the first `qubes-receive-updates` check, `rpmcanon`, accepted such a package on a fresh R4.3.2 install and refused it on a patched install. I didn't complete the package installation or demonstrate harm.

Every fresh R4.3 install has two such keys: the devel host key and the R4.3 community templates key. The `50-qubes.ks` post-script imports everything in `/etc/pki/rpm-gpg`, including both keys that qubes-release ships for other uses.

Removing that post-script leaves Anaconda to import only the keys in the Qubes OS profile. The profile now lists the three keys named by the dom0 repositories: Fedora 41 and the `$releasever` primary and unstable keys. Anaconda replaces `$releasever` with `VERSION_ID`, so a devel install gets the devel host key. It logs one failed import and continues because qubes-release ships no devel unstable key. The installer no longer imports keys added to `/etc/pki/rpm-gpg` by a custom kickstart's `%post`. Removing just those two files from qubes-release would leave the glob trusting any key added later.

On `main`, QubesOS/qubes-core-admin-linux#254 already restricts dom0 update checks to enabled repositories' keys, so this change is hardening there. R4.3 has neither change, and this commit cherry-picks to `release4.3` unchanged.

Keep the issue open after this merge: existing installs retain both keys until QubesOS/qubes-qubes-release#38 removes them.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11404

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in KVM virtual machines and a container, with nothing checked by hand.
