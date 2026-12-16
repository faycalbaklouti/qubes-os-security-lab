A malicious or compromised Git server that a Gentoo template build fetches Qubes sources from can get an older release, one the Qubes developers signed, built and installed under the version the ebuild asks for, just by pointing the requested tag name at that older release. I showed this with a Portage build of `app-emulation/qubes-gui-common-4.2.5` from a server that served `v4.2.5` as a lightweight tag on the 4.2.2 commit. In a qube from the gentoo-minimal template on Qubes OS 4.3.2, stock `release4.2` installed it with the 4.2.2 header (protocol 1.6 instead of 1.7). The server can only pick among releases the Qubes developers signed. This only affects building or updating Qubes packages from this overlay, which only Gentoo template users do, and none of the R4.3 template repositories lists a Gentoo template.

The cause is that `qubes_verify_sources_git()` runs `git tag --points-at` on the requested tag and accepts a trusted signature on any tag it lists, so when the server points the requested tag at the old commit or at the old signed tag object, the old release's own signed tag is in that list and its name is never compared with the requested one.

The check now takes the tags on the checked-out commit, since that commit is what Portage builds. For a release, it accepts a tag only if the name inside the signed tag object equals the requested tag. The signature covers that name, but not the name of the ref that points to it. The trust check itself is unchanged. Live ebuilds still accept any trusted tag on HEAD.

<details><summary><strong>Testing and verification</strong></summary>

I ran Portage on `app-emulation/qubes-gui-common-4.2.5` with each overlay version installed as `/var/db/repos/qubes`, in a qube from the gentoo-minimal template on Qubes OS 4.3.2 fetching from mirror clones over `file://`, and in a current Gentoo stage3 container fetching from github.com, with the same result in every case. Stock `release4.2` accepted both moved tags, `v4.2.5` as a lightweight tag on the 4.2.2 commit and `v4.2.5` pointing at the signed v4.2.2 tag object, this change refuses both in `src_prepare`, and with the change reverted both are accepted again. The unmodified upstream `v4.2.5` still builds and installs, live `-9999` builds give the same result as stock, and the issue's reproducer on qubes-core-agent-linux is refused with this change and accepted with the genuine `v4.2.38`. One behaviour change beyond the bug: a release build with `EGIT_OVERRIDE_COMMIT_*` set to a commit that doesn't carry the requested signed tag now fails, where stock verified the requested tag while building the override commit. I only built qubes-gui-common, the other 13 ebuilds call the same function the same way, and I didn't build a template with qubes-builder-gentoo. Full logs: PROOF_URL

</details>

<details><summary>Before: stock release4.2</summary>

```
$ EGIT3_STORE_DIR=/var/tmp/git3-merge-stock-lightweight EGIT_MIRROR_URI=file:///srv/proof/mirror/lw emerge --oneshot =app-emulation/qubes-gui-common-4.2.5
     * Fetching file:///srv/proof/mirror/lw/QubesOS_qubes-gui-common.git ...
       at the commit:            21fab27f3f8de8d593afbc1aab7250cdc1cc6f98
    >>> Completed (1 of 1) app-emulation/qubes-gui-common-4.2.5::qubes
    rc=0
    installed: app-emulation/qubes-gui-common-4.2.5
    installed header: protocol 1.6
```

</details>

<details><summary>After: this change</summary>

```
$ EGIT3_STORE_DIR=/var/tmp/git3-merge-fix-lightweight EGIT_MIRROR_URI=file:///srv/proof/mirror/lw emerge --oneshot =app-emulation/qubes-gui-common-4.2.5
     * Fetching file:///srv/proof/mirror/lw/QubesOS_qubes-gui-common.git ...
       at the commit:            21fab27f3f8de8d593afbc1aab7250cdc1cc6f98
     * ERROR: app-emulation/qubes-gui-common-4.2.5::qubes failed (prepare phase):
     *   Signature verification failed!
    rc=1
    installed: 
```

```
$ EGIT3_STORE_DIR=/var/tmp/git3-fix-moved-object EGIT_MIRROR_URI=file:///srv/proof/mirror/obj  ebuild  /var/db/repos/qubes/app-emulation/qubes-gui-common/qubes-gui-common-4.2.5.ebuild clean prepare
       at the commit:            bd280d2348e40ced0d9257e9e45d6814fcb9f335
     * ERROR: app-emulation/qubes-gui-common-4.2.5::qubes failed (prepare phase):
     *   Signature verification failed!
    rc=1
```

</details>

<details><summary>Reverted: this change reverted</summary>

```
=== reverted-lightweight: overlay reverted (eclass sha256 8ef7f0dcd92f708b), source lw, app-emulation/qubes-gui-common-4.2.5
       at the commit:            21fab27f3f8de8d593afbc1aab7250cdc1cc6f98
    >>> Source prepared.
    rc=0
=== reverted-moved-object: overlay reverted (eclass sha256 8ef7f0dcd92f708b), source obj, app-emulation/qubes-gui-common-4.2.5
       at the commit:            bd280d2348e40ced0d9257e9e45d6814fcb9f335
    >>> Source prepared.
    rc=0
```

</details>

<details><summary>Regression: unmodified release and live ebuild</summary>

```
$ EGIT3_STORE_DIR=/var/tmp/git3-merge-fix-genuine EGIT_MIRROR_URI=file:///srv/proof/mirror/genuine emerge --oneshot =app-emulation/qubes-gui-common-4.2.5
       at the commit:            57e2db2e2918df0ff57656bf1d9b83e1c9870bf9
    >>> Completed (1 of 1) app-emulation/qubes-gui-common-4.2.5::qubes
    installed header: protocol 1.7
=== fix-live-signed: overlay fix-live (eclass sha256 06c2f7c7240a83a4), source live-signed, app-emulation/qubes-gui-common-9999
    >>> Source prepared.
=== fix-live-unsigned: overlay fix-live (eclass sha256 06c2f7c7240a83a4), source live-unsigned, app-emulation/qubes-gui-common-9999
     *   Signature verification failed!
```

</details>

Fixes QubesOS/qubes-issues#11387

Written with AI assistance: AI agents found the bug, wrote the patch and this text and ran the tests above, and no person checked them by hand.
