# Facts: new PR to QubesOS/qubes-builderv2 (`[feat:low]`)

Placement: V = visible text, T = the bold Testing and verification fold, F = the plain folds with the decisive lines, X = leave out. Every fact is on the proof page (PROOF_URL) or in the diff. Not a security item: the image change fixes nothing in qubes-builderv2 by itself, so no security grounds and no security wording.

## What and why (V, one or two sentences in this repository's short style)
- The Fedora executor images and the package list for the Qubes executor have no `sqv`.
- QubesOS/qubes-builder-gentoo#15 makes the Gentoo template build verify the stage3 and Portage snapshot signatures with `sqv` inside the executor. In the current image that build stops at the stage3 check with "sqv: command not found".
- The change adds `sequoia-sqv` to `dockerfiles/fedora.Dockerfile`, `dockerfiles/fedora-mock.Dockerfile` and `dependencies-fedora-qubes-executor.txt`. The ansible roles read that list through symlinks. The host dependency lists already have it.
- X: why the host lists are not enough (file verification runs on the host, the template scripts run in the executor). Only if a sentence needs it.

## Verification (T: three to five plain sentences)
- Images built from both Dockerfiles have `sequoia-sqv-1.3.0-6.fc42`, and their `sqv` verifies Gentoo's signatures. The mock image was built the way `tools/generate-container-image.sh` does it.
- The executor list resolves in Fedora 43, the ansible default template, and gives `sequoia-sqv` 1.5.0. In a Qubes OS 4.3.2 disposable on a Fedora 44 template, `sqv` 1.5.0 from Fedora's RPM verified Gentoo's Portage signature and refused a copy with one byte changed.
- With QubesOS/qubes-builder-gentoo#15, `./qb -t gentoo-minimal template prep` in the new image verified and extracted the stage3 and the Portage snapshot. In the stock image the same tree stops at "sqv: command not found".
- Untested: a build with the Qubes executor (no Qubes machine with a net qube was free), and the Debian and Ubuntu images, which don't change.
- Link: the proof page, PROOF_URL.

## Decisive lines (F; verbatim from the proof logs)

Patched image (`logs/build-sqv.log`):
```text
### packages in the image: sequoia-sqv-1.3.0-6.fc42.x86_64 gnupg2-2.4.9-2.fc42.x86_64
### sqv in the image: /usr/sbin/sqv sqv 1.3.0 (sequoia-openpgp 2.3.0, using OpenSSL 3.2.6 30 Sep 2025)
```

Stock image with QubesOS/qubes-builder-gentoo#15 (`logs/arm-A7-final-image-without-sqv.log`, path shortened):
```text
prepare-chroot-base: line 49: sqv: command not found
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: etc/.extracted_stage3 absent
```

## Trailers (last lines)
- `Related to QubesOS/qubes-issues#11386`
- The disclosure sentence is added after the writer, from the lane records.

## Title
`Install 'sequoia-sqv' in build container [feat:low]`
