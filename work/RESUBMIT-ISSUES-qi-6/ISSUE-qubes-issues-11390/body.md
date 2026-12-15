### Qubes OS release

R4.3 (qubes-builderv2 12fc331)

### Brief summary

The RPM signing step of Qubes Builder v2 writes the SHA-256 hash and size of files outside the build directory into the signed buildinfo, when the buildinfo lists them. The build executor writes the buildinfo, and the signing host reads it. So a compromised build can get the hash and size of an existing file on the signing host into a signed file, though not its contents. I report it as hardening, since such a build can already get its own RPMs signed. No security impact is shown: the test shows only what the signer records, not who can read it.

### Steps to reproduce

In a qubes-builderv2 checkout at 12fc331:

1. Create a throwaway signing key:

   ```
   export GNUPGHOME=$(mktemp -d)
   gpg --batch --passphrase '' --quick-gen-key test@example.org
   ```

2. Create a file next to a build directory, and a buildinfo inside that directory which lists the file as `../outside.txt`:

   ```
   t=$(mktemp -d) && mkdir "$t/build" && echo secret > "$t/outside.txt"
   printf 'Format: 0.2-rpm\nChecksums-Sha256:\n 0 0 ../outside.txt\n' > "$t/build/x.buildinfo"
   ```

3. Sign the buildinfo and print the exit code:

   ```
   qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo "$t/build/x.buildinfo" gpg test@example.org; echo "exit $?"
   ```

4. Look at the signed checksums: `grep -A1 '^Signed-Checksums' "$t/build/x.buildinfo"`

### Expected behavior

`update-rpmbuildinfo` rejects the `../outside.txt` entry and exits with an error. Its [header comment](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo#L5) says "Packages referenced there are assumed to be present in the same directory".

### Actual behavior

The script exits 0 and puts the hash and size of the outside file into the signed buildinfo:

```
exit 0
Signed-Checksums-Sha256:
 b37e50cedcd3e3f1ff64f4afc0422084ae694253cf399326868e07a35f4a45fb 7 ../outside.txt
```

### Additional information

The script hashes `"$dir/$name"` for each file in the `Checksums-Sha256` list without checking the name ([lines 47 to 51](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo#L47-L51)).

I ran the steps in the qubesos-ci container image, not on a Qubes OS system.

Proposed fix, with before and after runs of `./qb package sign`: QubesOS/qubes-builderv2#272.

<details><summary>The steps above, run as written against main 12fc331 in the qubesos-ci image</summary>

```text
# qubes-builderv2 main 12fc331b832e7384ceeba902a2af6978464857cc, update-rpmbuildinfo sha256 7cc54462c784a4a338b3b155a68b11bfc7b91a89fd7895e8bdeb5616d88bede9; image qubesos-ci:latest; 2026-12-15T14:47:52Z
export GNUPGHOME=$(mktemp -d)
gpg --batch --passphrase '' --quick-gen-key test@example.org
gpg: keybox '/tmp/tmp.n0kvKtCdgG/pubring.kbx' created
gpg: /tmp/tmp.n0kvKtCdgG/trustdb.gpg: trustdb created
gpg: directory '/tmp/tmp.n0kvKtCdgG/openpgp-revocs.d' created
gpg: revocation certificate stored as '/tmp/tmp.n0kvKtCdgG/openpgp-revocs.d/E9CE0D22FAF025178E141D58559F55DB722153F9.rev'
t=$(mktemp -d) && mkdir "$t/build" && echo secret > "$t/outside.txt"
printf 'Format: 0.2-rpm\nChecksums-Sha256:\n 0 0 ../outside.txt\n' > "$t/build/x.buildinfo"
qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo "$t/build/x.buildinfo" gpg test@example.org; echo "exit $?"
exit 0
grep -A1 '^Signed-Checksums' "$t/build/x.buildinfo"
Signed-Checksums-Sha256:
 b37e50cedcd3e3f1ff64f4afc0422084ae694253cf399326868e07a35f4a45fb 7 ../outside.txt
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5 (title first written by unknown).

Written with AI assistance.
