### Qubes OS release

R4.3 (qubes-builderv2 12fc331)

### Brief summary

Qubes Builder v2 includes the hash and size of files outside the build directory when it signs an RPM buildinfo that lists them. A compromised build controls that buildinfo and can name files on the signing host. The signed buildinfo then records their SHA-256 hashes and sizes, though not their contents. After signing, the buildinfo goes into the local repository that later builds get and into the published repository. I haven't tested what a later build or a mirror exposes, so I'm reporting this as hardening and not as a security issue.

### Steps to reproduce

In a qubes-builderv2 checkout at 12fc331:

1. Create a throwaway signing key:

   ```
   export GNUPGHOME=$(mktemp -d)
   gpg --batch --passphrase '' --quick-gen-key test@example.org
   ```

2. Create a file next to a build directory, plus a buildinfo inside it listing the file as `../outside.txt`:

   ```
   t=$(mktemp -d) && mkdir "$t/build" && echo secret > "$t/outside.txt"
   printf 'Format: 0.2-rpm\nChecksums-Sha256:\n 0 0 ../outside.txt\n' > "$t/build/x.buildinfo"
   ```

3. Sign the buildinfo and print the exit code:

   ```
   qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo "$t/build/x.buildinfo" gpg test@example.org; echo "exit $?"
   ```

4. Look at the signed checksums:

   ```
   grep -A1 '^Signed-Checksums' "$t/build/x.buildinfo"
   ```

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

The script computes the hash and size of `"$dir/$name"` for each file in the `Checksums-Sha256` list without checking the name ([lines 46 to 51](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo#L46-L51)). After signing, the buildinfo is linked into the local repository ([sign_rpm](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/sign_rpm/__init__.py#L182-L189), [build_rpm](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/build_rpm/__init__.py#L95-L98)). Later builds copy that repository in ([build_rpm line 253](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/build_rpm/__init__.py#L253)). Publishing links the buildinfo into the published repository too ([publish_rpm](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/publish_rpm/__init__.py#L268-L272)).

I ran the steps in the qubesos-ci container image, not on a Qubes OS system.

Proposed fix, with before and after runs of `./qb package sign`: QubesOS/qubes-builderv2#272.

<details><summary>The steps above, run as written against 12fc331 in the qubesos-ci image</summary>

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
