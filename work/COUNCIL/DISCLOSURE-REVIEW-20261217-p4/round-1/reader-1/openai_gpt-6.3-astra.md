1. This is a reply about narrowing the Gentoo builder change to stage3 verification. It keeps `gpg` and uses the same signature verification approach as the Portage snapshot.

2. Not stated.

3. It replaces parsing `.DIGESTS` with verification of Gentoo's detached signature for stage3.

4. Keeping `gpg` avoids updating the Gentoo keys in `keys/` and adding `sequoia-sqv` to the executor images. The reason for replacing `.DIGESTS` isn't stated.

5. I'd check that Gentoo publishes detached signatures for every supported stage3 variant, that the builder trusts the right signing keys, and that a missing or invalid signature stops the build.

6. “Written with AI assistance (reply drafted by Claude Fable 5.1 and cut by GPT 6.3 Astra, change and tests by Claude Opus 5.5, the change reviewed by GPT 6.3 Astra).”

7. Yes, if available. I'd want to see a successful build and a rejected tampered archive. There's no “Testing and verification” section in this reply.
