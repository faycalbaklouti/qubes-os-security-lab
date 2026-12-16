### Qubes OS release

R4.3 (qubes-builderv2 12fc331)

### Brief summary

qubes-builderv2 can sign checksums of files outside the build directory. It signs the checksum and size of every file listed under `Checksums-Sha256:` in a component's `.buildinfo` without checking the names. A file outside the build directory is included when the `.buildinfo` written by the build lists a name like `../outside.txt`. No security impact was shown.

### Steps to reproduce

You need gpg, and `$key` set to a signing key.

```
git clone https://github.com/QubesOS/qubes-builderv2
mkdir -p t/build && echo "a file outside the build directory" > t/outside.txt
printf 'Format: 0.2-rpm\nChecksums-Sha256:\n 0 0 ../outside.txt\n' > t/build/x.buildinfo
qubes-builderv2/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo t/build/x.buildinfo gpg $key
sed -n "/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/p" t/build/x.buildinfo ; sha256sum t/outside.txt
```

### Expected behavior

Names outside the build directory aren't hashed, so `../outside.txt` isn't in the signed list.

### Actual behavior

The script exits 0 and signs the checksum and size of `../outside.txt`.

<details><summary>Output</summary>

```
$ qubes-builderv2/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo t/build/x.buildinfo gpg $key
(exit code: 0)
$ sed -n "/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/p" t/build/x.buildinfo
Signed-Checksums-Sha256:
 fbde0fa45482eca315207ca8d896f306386c4ecba580c8ed2094f36e9947294b 35 ../outside.txt
-----BEGIN PGP SIGNATURE-----
$ sha256sum t/outside.txt; stat -c %s t/outside.txt
fbde0fa45482eca315207ca8d896f306386c4ecba580c8ed2094f36e9947294b  t/outside.txt
35
```

</details>

### Additional information

I ran these steps outside Qubes OS on 16 Dec, using the stock script at 12fc331. I reproduced this end to end with `./qb package sign` on a built component in the qubesos-ci container. The script hashes `$dir/$name` for each listed name: https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo#L47-L50

QubesOS/qubes-builderv2#272 rejects such names. With that PR applied, `./qb package sign` fails with `ERROR: invalid file name in buildinfo: ...`. I don't know of a workaround.

Proof: PROOF_URL

Written with AI assistance: AI models found the bug, ran the steps outside Qubes OS and wrote this report, with nothing checked by hand.
