A Git server that a Gentoo template build fetches Qubes sources from, github.com by default or a mirror set with `EGIT_MIRROR_URI`, controls which object each tag name points to, and that is enough to get past the overlay's signature check and have an older signed release built and installed under the version the ebuild requests. I showed it with `app-emulation/qubes-gui-common-4.2.5`: a server that served `v4.2.5` as a lightweight tag on the 4.2.2 commit got stock `release4.2` to install the 4.2.2 header (protocol 1.6 instead of 1.7). The server can only pick among releases the Qubes developers signed, and only Gentoo template users build from this overlay.

The cause is that `qubes_verify_sources_git()` accepts a trusted signature on any tag listed by `git tag --points-at=<requested tag>`, so when the server points the requested tag at the old commit or at its signed tag object, the old release's own signed tag is in that list and its name is never compared with the requested one.

The check now takes the tags on the checked-out commit, since that commit is what Portage builds. For a release, it accepts a tag only if the name inside the signed tag object equals the requested tag; the signature covers that name, but not the name of the ref pointing to it. The trust check itself is unchanged, and live ebuilds (`EGIT_COMMIT=HEAD`) still accept any trusted tag on HEAD.

<details><summary><strong>Testing and verification</strong></summary>

I ran Portage on `app-emulation/qubes-gui-common-4.2.5` with each overlay version installed as `/var/db/repos/qubes`, in a qube from the gentoo-minimal template on Qubes OS 4.3.2 (fetching from mirror clones over `file://`) and in a current Gentoo stage3 container (fetching from github.com), and both gave the same result in every case. Stock `release4.2` accepted both moved tags, `v4.2.5` as a lightweight tag on the 4.2.2 commit and `v4.2.5` pointing at the signed v4.2.2 tag object; with this change both are refused in `src_prepare` with `Signature verification failed!`, and with the change reverted both are accepted again. The genuine `v4.2.5` still builds and installs, `-9999` builds behave as before (accepted on a signed branch head, refused on an unsigned one), and the reproducer from the issue on qubes-core-agent-linux is refused with this change and accepted with the genuine `v4.2.38`. One behaviour change beyond the bug: a release build with `EGIT_OVERRIDE_COMMIT_*` set to a commit that doesn't carry the requested signed tag now fails, where stock verified the requested tag while building the override commit. I only built qubes-gui-common (the other 13 ebuilds call the same function the same way) and did not build a template with qubes-builder-gentoo; full logs are at PROOF_URL.

</details>

<details><summary>Decisive lines (gentoo-minimal qube, Qubes OS 4.3.2)</summary>

Stock `release4.2`, `v4.2.5` as a lightweight tag on the 4.2.2 commit:

```
$ EGIT3_STORE_DIR=/var/tmp/git3-merge-stock-lightweight EGIT_MIRROR_URI=file:///srv/proof/mirror/lw emerge --oneshot =app-emulation/qubes-gui-common-4.2.5
       at the commit:            21fab27f3f8de8d593afbc1aab7250cdc1cc6f98
    >>> Completed (1 of 1) app-emulation/qubes-gui-common-4.2.5::qubes
    installed header: protocol 1.6
```

This change, same source:

```
$ EGIT3_STORE_DIR=/var/tmp/git3-merge-fix-lightweight EGIT_MIRROR_URI=file:///srv/proof/mirror/lw emerge --oneshot =app-emulation/qubes-gui-common-4.2.5
       at the commit:            21fab27f3f8de8d593afbc1aab7250cdc1cc6f98
     * ERROR: app-emulation/qubes-gui-common-4.2.5::qubes failed (prepare phase):
     *   Signature verification failed!
    installed: 
```

This change, `v4.2.5` pointing at the signed v4.2.2 tag object:

```
       at the commit:            bd280d2348e40ced0d9257e9e45d6814fcb9f335
     * ERROR: app-emulation/qubes-gui-common-4.2.5::qubes failed (prepare phase):
     *   Signature verification failed!
```

This change, genuine `v4.2.5`:

```
       at the commit:            57e2db2e2918df0ff57656bf1d9b83e1c9870bf9
    >>> Completed (1 of 1) app-emulation/qubes-gui-common-4.2.5::qubes
    installed header: protocol 1.7
```

</details>

Fixes QubesOS/qubes-issues#11387

Written with AI assistance: AI agents found the bug, wrote the patch and this text and ran the tests above, and no person checked them by hand.
