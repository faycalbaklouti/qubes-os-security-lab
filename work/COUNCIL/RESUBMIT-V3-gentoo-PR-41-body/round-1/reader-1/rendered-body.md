A malicious or compromised Git server supplying Qubes sources to a Gentoo template build can point the requested tag at an older signed release. Portage then builds and installs it under the requested version. In a gentoo-minimal qube on Qubes OS 4.3.2, stock `release4.2` installed `qubes-gui-common-4.2.5` with the 4.2.2 header (protocol 1.6 instead of 1.7). The server can only pick among releases the Qubes developers signed. Only Gentoo template users building or updating Qubes packages from this overlay are affected. No R4.3 template repository lists a Gentoo template.

`qubes_verify_sources_git()` accepts any trusted tag that `git tag --points-at` lists for the requested tag, without comparing names. Pointing the requested tag at the old commit or its signed tag object puts the old release's signed tag on that list.

The check now examines tags on the commit Portage builds (HEAD). For releases, the name inside the signed tag object must match the requested tag. The signature covers that name, not the ref name. The same trust check applies. Live ebuilds accept any trusted tag on HEAD.

[collapsed: Testing and verification]

[collapsed: Before: stock release4.2]

[collapsed: After: this change]

[collapsed: Reverted]

[collapsed: Regression: unmodified release and live ebuild]

Fixes QubesOS/qubes-issues#11387

Written with AI assistance: AI agents found the bug, wrote the patch and this text and ran the tests above, and no person checked them by hand.
