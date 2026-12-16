1. This corrects the documentation for the `update-heads` verification tests. It identifies the four test certificates used in the original run and explains why rebuilding them produces different fingerprints.

2. Anyone trying to reproduce the tests is told to look for certificates in `standin-evidence/` that the tracker excludes.

3. It corrects the directory description, lists each certificate’s role, fingerprint and generation step, and gives a command to print a fingerprint.

4. The tracker excludes `.pem` files, and each build generates fresh keys. Recording the original fingerprints identifies the certificates used without suggesting that a new build will reproduce them exactly.

5. I’d check the fingerprints against the original run and the certificate roles against `build.sh`. Can a reader verify the published signatures without the original public certificates?

6. None. I skimmed the fingerprint values, but no sentences.

7. No. There’s no “Testing and verification” section in the supplied excerpt. For this documentation change, I’d go straight to the original evidence and build script.
