The sign stage can sign checksums for files outside the build directory. If the build executor lists `../../../host-secret.txt` in the buildinfo, the signing host hashes that file and signs its SHA-256 and size into the buildinfo. `update-rpmbuildinfo` hashes every name in `Checksums-Sha256` as `$dir/$name` without checking it.

The script now rejects the whole buildinfo if a listed name contains `/` or is `..`. It prints `ERROR: invalid file name in <buildinfo>: '<name>'` and exits 1, so the sign stage fails and that buildinfo isn't signed. RPM signing still happens earlier.

The check precedes the hashing loop because errors in the loop's pipe to gpg don't stop the script. Listed files needn't exist because copy-out can skip packages mock built, such as `dummy-psu-debugsource`.

<details><summary><strong>Testing and verification</strong></summary>

I used `qubesos-ci:latest` (Fedora 45) with the local executor, not a disposable. I built example-advanced and dummy-psu for host-fc41 on `main`, then ran `./qb package sign` on artifact copies with both branches. When I added `../(...)/host-secret.txt` or `..` to a real buildinfo, `main` signed the entry (rc=0), but this branch failed the sign stage without signing the buildinfo (rc=1). On both branches, dummy-psu signs as built, signing twice and publishing exit 0, and all 10 published RPMs and `repomd.xml.asc` verify. The new test fails on `main` and passes with the fix.  Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-builderv2__272-r3/README.md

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
