1. An untrusted build executor can get the signing host to sign the checksum and size of a file outside the build directory. The change rejects buildinfo entries that can redirect the signing host to another directory.

2. The signing host trusts file names supplied by the build executor. A malicious executor can make it hash a file the host can read and include that file's SHA-256 and size in the signed buildinfo.

3. `update-rpmbuildinfo` rejects the entire buildinfo before hashing if any listed name contains `/` or equals `..`. It exits with status 1, failing the sign stage. RPMs have already been signed at that point.

4. Validation must happen before the hashing loop because the pipeline to GPG masks errors in the loop. Requiring every listed file to exist would break legitimate builds where copy-out skips some packages.

5. Can a symlink in the build directory still point outside it? I'd also check that an invalid entry late in the list prevents signing the entire buildinfo and that legitimate builds with missing packages still pass.

6. “Normal builds don't list such names.”

   “Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests in the qubesos-ci container, with nothing checked by hand.”

7. Yes. I'd want to see the signed buildinfo before the fix, confirm that the same input produces no signed buildinfo afterward, and see a successful build with a missing package.
