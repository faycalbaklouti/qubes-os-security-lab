The sign stage can sign checksums for files outside the build directory. The build executor, for example a disposable, writes the buildinfo, and the signing host reads it later. If the buildinfo lists a name like `../../../host-secret.txt`, the signing host hashes that file and signs its SHA-256 and size into the buildinfo. Normal builds don't list such names. This happens because `update-rpmbuildinfo` hashes every name in `Checksums-Sha256` as `$dir/$name` without checking it.

With this change, the script refuses the whole buildinfo if a listed name contains `/` or is `..`. It prints `ERROR: invalid file name in <buildinfo>: '<name>'` and exits 1, so the sign stage fails and that buildinfo isn't signed. RPM signing happens in an earlier step and doesn't change.

The check runs before the hashing loop. That loop sits in a pipe to gpg, so an error inside it doesn't stop the script. Listed files still don't have to exist, as on `main`. Mock can build packages that copy-out skips, such as `dummy-psu-debugsource`.

<details><summary><strong>Testing and verification</strong></summary>

I ran this in the `qubesos-ci:latest` container (Fedora 45) with the local executor. I built example-advanced and dummy-psu for host-fc41 with `main`, then ran `./qb package sign` on copies of the artifacts, once with `main` and once with this branch. When I added a `../(...)/host-secret.txt` or `..` line to a real buildinfo, `main` signed the entry (rc=0). With this change the sign stage failed and the buildinfo wasn't signed (rc=1). Normal use behaves the same with both: dummy-psu as built signs, and sign, sign again and publish exit 0, with all 10 published RPMs and `repomd.xml.asc` verifying. The new test fails on `main` and passes with the fix. I didn't test with a Qubes disposable as executor. Full logs: PROOF_URL

</details>

<details><summary>Decisive lines from the proof log (stock is main 12fc331, revision is this branch)</summary>

```text
== Case A: the example-data buildinfo also lists ../../(...)/host-secret.txt
[stock] qb package sign rc=0 host_file_hash_in_buildinfo=1 buildinfo_signed=1
[revision] qb package sign rc=1 host_file_hash_in_buildinfo=0 buildinfo_signed=0
== Case B: dummy-psu as built (its buildinfo lists dummy-psu-debugsource, which copy-out skipped)
[stock] qb package sign rc=0 listed=6 signed=2 good_signature=1
[revision] qb package sign rc=0 listed=6 signed=2 good_signature=1
[stock] sign rc=0, sign again rc=0, publish rc=0; published RPMs with good signatures: 10 of 10; repomd.xml.asc good_signature=1
[revision] sign rc=0, sign again rc=0, publish rc=0; published RPMs with good signatures: 10 of 10; repomd.xml.asc good_signature=1
```

</details>

Fixes QubesOS/qubes-issues#11390

Written with AI assistance: AI models found the bug, wrote the fix, the test and this text, and ran the tests in the qubesos-ci container, with nothing checked by hand.
