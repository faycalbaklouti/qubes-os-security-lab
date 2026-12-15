Title: sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]
State: OPEN

`update-rpmbuildinfo` hashes each file named in a `.buildinfo` as `$dir/$name` without rejecting path separators or `..`. A build container can therefore get files from outside the build directory on the signing host hashed and PGP-signed into `Signed-Checksums-Sha256`. This PR validates those file names. It's a hardening fix, and re-signing already-signed files still works.

It also turns a listed file that wasn't copied out of the build into a signing error. Before, the script signed a buildinfo that silently dropped that file from `Signed-Checksums-Sha256` and exited 0.

```text
[stock] Case A (path traversal '../../../../../../../host-secret.txt' in .buildinfo): qb sign rc=0 host_file_signed=YES_HOST_FILE_HASHED_AND_SIGNED
[stock] Case B (missing file in .buildinfo): qb sign rc=0
[stock] Case C (symlink in build dir): qb sign rc=0 symlink_target_signed=YES_SYMLINK_TARGET_HASHED_AND_SIGNED
[stock] Case D (dotfile '.hidden.rpm' in .buildinfo): qb sign rc=0
[patched] Case A (path traversal '../../../../../../../host-secret.txt' in .buildinfo): qb sign rc=1 host_file_signed=no
[patched] Case B (missing file in .buildinfo): qb sign rc=1
[patched] Case C (symlink in build dir): qb sign rc=1 symlink_target_signed=no
[patched] Case D (dotfile '.hidden.rpm' in .buildinfo): qb sign rc=1
[patched] REGRESSION normal sign + re-sign + publish + rpmkeys --checksig: PASS
```

Tested end to end in `qubesos-ci:latest` (Fedora 45, `rpm-build-6.1.0-1.fc45`, `rpm-sign-6.1.0-1.fc45`, `createrepo_c-1.2.6-1.fc45`, `gnupg2-2.4.9-18.fc45`) by running `./qb package fetch prep build sign publish` on `example-advanced` (`host-fc41`), stock `12fc331` against PR head `5577325`. In the regression run, normal signing, re-signing and publishing still produce RPMs that pass `rpmkeys --checksig` and a signed `repomd.xml.asc`. Unit tests: 116 pass, with the same 1 environment failure as on the base commit.

The publish step also prints a `metalink.py` "No such file or directory" error, with stock and with this PR alike; the test checkout lacks that mirror script, and the RPMs and `repomd.xml.asc` are still signed and verified.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1f686374023ae72da09372785de313105bc58bc0/proofs/QubesOS__qubes-builderv2__272/README.md

Fixes QubesOS/qubes-issues#11390

Full traces of the runs above (verbatim; lab host names removed):

