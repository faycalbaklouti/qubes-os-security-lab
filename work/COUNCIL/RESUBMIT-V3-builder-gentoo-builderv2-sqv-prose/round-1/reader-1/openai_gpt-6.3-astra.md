1. The Gentoo template build needs `sqv` to verify downloaded files once qubes-builder-gentoo#15 is in use. This PR makes it available inside the executors that run those checks.

2. Anyone building a Gentoo template with qubes-builder-gentoo#15 on an affected executor gets `sqv: command not found` at the stage3 signature check.

3. It adds `sequoia-sqv` to both Fedora Dockerfiles and the Qubes executor dependency list used by Ansible.

4. Signature verification runs inside the executor. Installing `sqv` on the host alone doesn't make it available there. The existing symlinks let one dependency list cover the Ansible roles.

5. I'd check that both Fedora images and a Qubes disposable can verify the stage3 and Portage snapshot signatures. I'd also check whether this needs to merge before qubes-builder-gentoo#15.

6. I skimmed the disclosure: “Written with AI assistance: Claude Opus 5.5 wrote the change and ran the tests in podman containers and a Qubes disposable, Claude Fable 5.1 and Claude Opus 5.5 wrote this description, GPT 6.3 Astra and Gemini 4 Neon reviewed them, and nothing was checked by hand.”

7. Yes. I'd want to see whether the tests exercised both signature checks in the actual Gentoo build or just confirmed that `sqv` was installed.
