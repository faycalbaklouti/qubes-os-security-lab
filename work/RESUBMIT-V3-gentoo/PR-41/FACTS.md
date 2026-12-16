# Facts for the description of QubesOS/qubes-gentoo#41 (revised)

Placement: V = visible text, T = the bold "Testing and verification" fold, F = a plain fold with decisive lines below it, P = proof page only. Every fact below is on the proof page (PROOF_URL) or in the diff.

## Security grounds (V, first)

- Attacker (name it by role in the first sentence): a malicious or compromised Git server or mirror that a Gentoo template build fetches Qubes sources from. That is github.com over HTTPS by default, or a mirror the user sets with git-r3's `EGIT_MIRROR_URI`.
- What they control: which object each tag name points to on that server. They don't hold the Qubes signing keys.
- Boundary crossed: the overlay's signature check (`qubes_verify_sources_git()` in `eclass/qubes.eclass`). The check is there so that the template doesn't have to trust the source server. The server can get an older release that Qubes developers signed built and installed under the version the ebuild requests.
- Limit: they can only pick among releases the Qubes developers signed.
- Precondition: building or updating Qubes packages from this overlay, which only Gentoo template users do. None of the R4.3 template repositories (templates-community, templates-community-testing, templates-itl, templates-itl-testing) lists a Gentoo template (P: `template-repos-r4.3.log`, 16 Dec 2026).
- Shown: a Portage build of `app-emulation/qubes-gui-common-4.2.5` from a server that served `v4.2.5` as a lightweight tag on the 4.2.2 commit. In a qube from the gentoo-minimal template on Qubes OS 4.3.2, stock `release4.2` installed it with the 4.2.2 header (protocol 1.6 instead of 1.7). With this change the build stops in `src_prepare` and nothing is installed.

## Cause (V, one sentence)

- `qubes_verify_sources_git()` runs `git tag --points-at=<requested tag>` and accepts a trusted signature on any of the tags it lists. When the server points the requested tag ref at the old commit (a lightweight tag) or at the old signed tag object, the list contains the old release's own signed tag, and the check never compares its name with the requested one.

## The change (V, behaviour terms)

- The check now takes the tags on the checked-out commit (`HEAD`), since that commit is what Portage builds.
- For a release (`EGIT_COMMIT=v${PV}`), it accepts a tag only if the name inside the signed tag object equals the requested tag (`git for-each-ref --format='%(tag)'`). The signature covers that name, but not the name of the ref that points to it.
- The trust check itself is unchanged (`git verify-tag --raw | grep TRUST_(FULLY|ULTIMATE)`). It now runs on the fully qualified `refs/tags/<tag>`.
- Live ebuilds (`EGIT_COMMIT=HEAD`) are unchanged: any trusted tag on HEAD.
- One commit, one file, 8 lines added and 2 removed. No Manifest changes: only the eclass changes.

## Behaviour change beyond the bug (T, one clause)

- A release build where the user set `EGIT_OVERRIDE_COMMIT_*` to a commit that doesn't carry the requested signed tag now fails. Stock verified the requested tag while building the override commit.

## Verification (T: 3-5 plain sentences; F: decisive lines)

- Where: Portage on `app-emulation/qubes-gui-common-4.2.5`, with each overlay version installed as `/var/db/repos/qubes`.
  - In a qube from the gentoo-minimal community template on Qubes OS 4.3.2 (Portage 3.0.51, profile 17.1/systemd). The qube had no network, so it fetched the unmodified and the bad sources from mirror clones over `file://` (`EGIT_MIRROR_URI`).
  - In a current Gentoo stage3 container (Portage 3.0.83, profile 23.0), which fetched the unmodified source from github.com.
  - Both gave the same result in every case.
- Before and after:
  - Stock `release4.2` (`b166e17`) accepted both moved tags: `v4.2.5` as a lightweight tag on the 4.2.2 commit, and `v4.2.5` pointing at the signed v4.2.2 tag object.
  - With this change both were refused in `src_prepare` with `Signature verification failed!`.
  - With the change reverted (`git revert`) both were accepted again.
- Regression checks: the unmodified upstream `v4.2.5` still builds and installs (header protocol 1.7). Live `-9999` builds give the same result as stock: accepted on a signed branch head, refused on an unsigned one. An unsigned annotated tag named `v4.2.5` is refused by both.
- Not tested: only qubes-gui-common was built, and the other 13 ebuilds call the same function the same way. No template was built with qubes-builder-gentoo.
- The issue's reproducer (QubesOS/qubes-issues#11387) on qubes-core-agent-linux: stock accepts the moved `v4.2.38`, and this change refuses it. With the unmodified upstream `v4.2.38` checked out it is accepted (P: `issue-repro.log`).
- Proof link: PROOF_URL

Decisive lines for the plain folds. They come from `template-run.log` on the proof page: the gentoo-minimal qube on Qubes OS 4.3.2, paths as published.

Before, stock `release4.2`, lightweight `v4.2.5` on the 4.2.2 commit (`21fab27f`), full emerge, then a program compiled against the installed header:

```
$ EGIT3_STORE_DIR=/var/tmp/git3-merge-stock-lightweight EGIT_MIRROR_URI=file:///srv/proof/mirror/lw emerge --oneshot =app-emulation/qubes-gui-common-4.2.5
     * Fetching file:///srv/proof/mirror/lw/QubesOS_qubes-gui-common.git ...
       at the commit:            21fab27f3f8de8d593afbc1aab7250cdc1cc6f98
    >>> Completed (1 of 1) app-emulation/qubes-gui-common-4.2.5::qubes
    rc=0
    installed: app-emulation/qubes-gui-common-4.2.5
    installed header: protocol 1.6
```

After, this change, same source:

```
$ EGIT3_STORE_DIR=/var/tmp/git3-merge-fix-lightweight EGIT_MIRROR_URI=file:///srv/proof/mirror/lw emerge --oneshot =app-emulation/qubes-gui-common-4.2.5
     * Fetching file:///srv/proof/mirror/lw/QubesOS_qubes-gui-common.git ...
       at the commit:            21fab27f3f8de8d593afbc1aab7250cdc1cc6f98
     * ERROR: app-emulation/qubes-gui-common-4.2.5::qubes failed (prepare phase):
     *   Signature verification failed!
    rc=1
    installed: 
```

After, this change, `v4.2.5` pointing at the signed v4.2.2 tag object (`bd280d23`):

```
$ EGIT3_STORE_DIR=/var/tmp/git3-fix-moved-object EGIT_MIRROR_URI=file:///srv/proof/mirror/obj  ebuild  /var/db/repos/qubes/app-emulation/qubes-gui-common/qubes-gui-common-4.2.5.ebuild clean prepare
       at the commit:            bd280d2348e40ced0d9257e9e45d6814fcb9f335
     * ERROR: app-emulation/qubes-gui-common-4.2.5::qubes failed (prepare phase):
     *   Signature verification failed!
    rc=1
```

Reverted (the change reverted, same tree as stock), both moved tags accepted again:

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

Regression, this change: the unmodified upstream release (tag object `57e2db2e`) and a live `-9999` build:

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

## Layout of the description

- Visible: the security grounds first (attacker by role, what they control, the boundary, the precondition, then what was shown), then the cause in one sentence and the change in behaviour terms. Short sentences. The first sentence names no file, function or variable.
- Then the bold Testing and verification fold: three to five plain sentences and the proof link.
- Then four plain folds, one per run, each with only its command and decisive lines from above: "Before: stock release4.2", "After: this change", "Reverted: this change reverted", "Regression: unmodified release and live ebuild".
- Then the Fixes line.

## Limits (P unless it changes the merge decision)

- The template's November 2023 Portage tree prints `Invalid implementation in PYTHON_COMPAT: python3_13` for qubes-db during dependency calculation. This happens the same way for stock and fix and is unrelated (P).
- The earlier version of this PR also carried two ebuild changes for gentoo-minimal as a net qube. They are no longer in it (X: not mentioned; the PR describes the branch as it is).

## References

- Fixes QubesOS/qubes-issues#11387 (last line before the disclosure)
- Proof: PROOF_URL
