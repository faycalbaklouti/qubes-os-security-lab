The Fedora executor images and the package list for the Qubes executor don't have `sqv`. QubesOS/qubes-builder-gentoo#15 makes the Gentoo template build verify the stage3 and Portage snapshot signatures with `sqv` inside the executor. In the current image, that build stops at the stage3 check with "sqv: command not found".

This adds `sequoia-sqv` to both Fedora Dockerfiles and to `dependencies-fedora-qubes-executor.txt`, which the ansible roles read through symlinks. The host dependency lists already have it.

<details><summary><strong>Testing and verification</strong></summary>

I built images from both Dockerfiles, the mock one the way `tools/generate-container-image.sh` does it. Both have `sequoia-sqv-1.3.0-6.fc42`, and their `sqv` verifies Gentoo's signatures. With QubesOS/qubes-builder-gentoo#15, `./qb -t gentoo-minimal template prep` in the new image verified and extracted the stage3 and the Portage snapshot. In the stock image, the same tree stops at "sqv: command not found". The executor list resolves in Fedora 43, the ansible default template, and gives `sequoia-sqv` 1.5.0. In a Qubes OS 4.3.2 disposable on a Fedora 44 template, `sqv` 1.5.0 verified Gentoo's Portage signature and refused a copy with one byte changed. I didn't run a build with the Qubes executor, because no Qubes machine with a net qube was free. Full logs are on the proof page: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Patched image:
```text
### packages in the image: sequoia-sqv-1.3.0-6.fc42.x86_64 gnupg2-2.4.9-2.fc42.x86_64
### sqv in the image: /usr/sbin/sqv sqv 1.3.0 (sequoia-openpgp 2.3.0, using OpenSSL 3.2.6 30 Sep 2025)
```

Stock image with QubesOS/qubes-builder-gentoo#15:
```text
prepare-chroot-base: line 49: sqv: command not found
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### install dir: etc/.extracted_stage3 absent
```

</details>

Related to QubesOS/qubes-issues#11386

Written with AI assistance: Claude Opus 5.5 wrote the change and ran the tests in podman containers and a Qubes disposable, Claude Fable 5.1 and Claude Opus 5.5 wrote this description, GPT 6.3 Astra and Gemini 4 Neon reviewed them, and nothing was checked by hand.
