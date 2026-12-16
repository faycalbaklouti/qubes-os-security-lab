1. This fixes a signature verification bypass in Gentoo template builds. Someone who controls the HTTP download can get the builder to extract a tarball Gentoo never signed. The fix checks Gentoo’s signature on the tarball itself.

2. People building their own Gentoo templates over HTTP are affected when the existing GnuPG check works. A fresh Fedora executor currently stops before extraction because of a separate GnuPG problem. No R4.3 template repository offers a Gentoo template.

3. The builder downloads the `.asc` file instead of `.DIGESTS` and verifies the tarball directly. It passes both files to GnuPG by their full paths so a filename from the unverified list cannot be interpreted as an option.

4. The current code accepts checksums outside the signed part of a file. Verifying the tarball directly removes that ambiguity, uses signatures Gentoo already publishes and follows the existing Portage snapshot verification code.

5. I’d check that a genuine stage3 still builds, that an unsigned or mismatched tarball is rejected before extraction, and that a missing signature stops the build. I’d also want to know exactly what changed in the Fedora executor setup to get past the separate GnuPG failure.

6. I would have skimmed these sentences:

   > The stage3 check must otherwise work.

   > This separate bug fails closed.

   > Written with AI assistance: AI agents found the bug, wrote the patch and this description and ran the tests in a qubes-builderv2 container, and nothing was checked by hand.

7. Yes. The first paragraph says the Fedora executor extracted an unsigned tarball, while the second says a fresh Fedora executor rejects every stage3. I’d open the section to see which setup reproduced the bypass and whether the fixed build accepted a genuine Gentoo tarball under the same conditions.
