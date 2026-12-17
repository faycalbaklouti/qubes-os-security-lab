1. The Gentoo template builder can extract a stage3 tarball that Gentoo never signed, even though the signature check passes. The fix verifies the tarball directly with `sqv` and also addresses a GnuPG failure in fresh builder containers.

2. Someone on the network path can supply an unsigned tarball because the builder accepts checksums outside the signed part of `.DIGESTS`. The builder extracts it as root into the template image. This affects people who build their own Gentoo templates. In fresh containers, the existing verification fails even for legitimate downloads.

3. The builder checks the detached stage3 signature, switches both stage3 and Portage verification to `sqv`, and updates the bundled Gentoo release keys. A separate builderv2 change supplies `sqv`.

4. Checking the tarball directly avoids having to distinguish signed checksums from unsigned text and matches how the builder verifies Portage snapshots. `sqv` rejects expired keys and avoids the GnuPG directory and keyboxd problems.

5. Does the builderv2 dependency have a real PR link, and will it land before this change? I'd check that both signature checks work in a fresh executor, that verification failure stops extraction, and that someone will refresh the keys before July 2028.

6. I skimmed these sentences:

   > In the qubes-builderv2 Fedora 42 executor image, with root's GnuPG home already present, `main` extracted a dummy tarball behind a forged `.DIGESTS`.

   > The first commit copies Gentoo's current `sec-keys/openpgp-keys-gentoo-release` 20260125 verbatim.

   > Written with AI assistance: AI agents found the bug, Claude Opus 5.5 wrote the patch and this description and ran the tests in qubes-builderv2 podman containers, GPT 6.3 Astra and Gemini 4 Neon reviewed them, and nothing was checked by hand.

7. Yes. The distinction between an existing GnuPG home and a fresh container matters here. I'd want to see that the patched builder rejects the forged input for the right reason and completes normal template preparation in a fresh container.
