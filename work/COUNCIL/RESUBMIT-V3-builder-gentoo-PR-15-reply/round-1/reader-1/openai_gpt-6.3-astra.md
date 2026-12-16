1. The author narrowed the PR to stage3 verification. It keeps `gpg` and uses Gentoo's detached signature, following the existing Portage snapshot check.

2. Not stated.

3. It replaces `.DIGESTS` parsing with detached signature verification for stage3. The HTTPS default and two other changes were dropped.

4. This follows the existing Portage verification approach. Switching to `sqv` would require current Gentoo keys in `keys/` and another package in the builder executor images.

5. I'd check that the existing keyring accepts current Gentoo stage3 signatures, that a modified tarball fails verification, and that a normal build succeeds.

6. “Written with AI assistance (reply drafted by Claude Fable 5.1 and cut by GPT 6.3 Astra, change and tests by Claude Opus 5.5).”

7. There's no “Testing and verification” section in this reply. I'd open it in the PR description to check the results of the valid and modified tarball tests.
