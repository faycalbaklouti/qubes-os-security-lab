A malicious or compromised Git server supplying Qubes sources to a Gentoo template build can point the requested tag at an older signed release. Portage then builds and installs it under the requested version. I showed this with a Portage build of `app-emulation/qubes-gui-common-4.2.5` from a server that served `v4.2.5` as a lightweight tag on the 4.2.2 commit. In a qube from the gentoo-minimal template on Qubes OS 4.3.2, stock `release4.2` installed it with the 4.2.2 header (protocol 1.6 instead of 1.7). The server can only pick among releases the Qubes developers signed. Only Gentoo template users building or updating Qubes packages from this overlay are affected. No R4.3 template repository lists a Gentoo template.

`qubes_verify_sources_git()` accepts any trusted tag that `git tag --points-at` lists for the requested tag, without comparing names. Pointing the requested tag at the old commit or its signed tag object puts the old release's signed tag on that list.

The check now examines tags on the commit Portage builds (HEAD). For releases, the name inside the signed tag object must match the requested tag. The signature covers that name, not the ref name. Live ebuilds still accept any trusted tag on HEAD.

<details><summary><strong>Testing and verification</strong></summary>

I ran Portage on `app-emulation/qubes-gui-common-4.2.5` with each overlay version installed as `/var/db/repos/qubes`, in a qube from the gentoo-minimal template on Qubes OS 4.3.2 fetching from mirror clones over `file://`, and in a current Gentoo stage3 container fetching from github.com, with the same result in every case. Stock `release4.2` accepted `v4.2.5` as a lightweight tag on the 4.2.2 commit or a ref to the signed v4.2.2 tag object. The fix rejects both in `src_prepare`. Reverting it restores acceptance of both. The unmodified upstream `v4.2.5` still builds and installs, and live `-9999` builds give the same result as stock. Release builds now fail if `EGIT_OVERRIDE_COMMIT_*` selects a commit without the requested signed tag. Stock verified the requested tag but built the override commit. I built only qubes-gui-common, not a template with qubes-builder-gentoo. The other 13 ebuilds call the same function the same way. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gentoo__41-tagcheck-20261216/README.md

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

<details><summary>Reverted</summary>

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
