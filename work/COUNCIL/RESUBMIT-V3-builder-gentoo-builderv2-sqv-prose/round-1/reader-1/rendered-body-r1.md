The Fedora executor images and the Qubes executor package list lack `sqv`. With QubesOS/qubes-builder-gentoo#15, the Gentoo template build uses `sqv` in the executor to verify stage3 and Portage snapshot signatures. In the current image, that build stops at the stage3 check with "sqv: command not found".

Add `sequoia-sqv` to both Fedora Dockerfiles and `dependencies-fedora-qubes-executor.txt`, which the Ansible roles read via symlinks. The host lists already include it.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11386

Written with AI assistance: Claude Opus 5.5 wrote the change and ran the tests in podman containers and a Qubes disposable, Claude Fable 5.1 and Claude Opus 5.5 wrote this description, GPT 6.3 Astra and Gemini 4 Neon reviewed them, and nothing was checked by hand.
