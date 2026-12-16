The sign stage can sign checksums for files outside the build directory. If the build executor lists `../../../host-secret.txt` in the buildinfo, the signing host hashes that file and signs its SHA-256 and size into the buildinfo. Normal builds don't list such names. `update-rpmbuildinfo` hashes every name in `Checksums-Sha256` as `$dir/$name` without checking it.

The script now rejects the whole buildinfo if a listed name contains `/` or is `..`. It prints `ERROR: invalid file name in <buildinfo>: '<name>'` and exits 1, so the sign stage fails and that buildinfo isn't signed. RPM signing still happens earlier.

The check precedes the hashing loop because errors in the loop's pipe to gpg don't stop the script. Listed files needn't exist because copy-out can skip packages mock built, such as `dummy-psu-debugsource`.

[collapsed: Testing and verification]

[collapsed: Decisive lines from the proof log (stock is main 12fc331, revision is this branch)]

Fixes QubesOS/qubes-issues#11390

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests in the qubesos-ci container, with nothing checked by hand.
