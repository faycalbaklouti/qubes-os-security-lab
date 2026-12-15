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

<details><summary>Before: stock 12fc331 qb package sign & publish on example-advanced (host-fc41)</summary>

```text
=== QubesOS/qubes-builderv2#272 End-to-End sign_rpm + publish_rpm Proof ===
Date (UTC): 2026-12-12T10:24:51Z
Container OS: Fedora release 45 (Forty Five)
rpm-build-6.1.0-1.fc45.x86_64
rpm-sign-6.1.0-1.fc45.x86_64
createrepo_c-1.2.6-1.fc45.x86_64
gnupg2-2.4.9-18.fc45.x86_64
python3-3.15.2-1.fc45.x86_64
Stock base SHA:   12fc331b832e7384ceeba902a2af6978464857cc
PR #272 head SHA: 5577325734ef9b618207d218a3224f7bf8f7345b
gpg: keybox '/tmp/qb-gpg/pubring.kbx' created
gpg: /tmp/qb-gpg/trustdb.gpg: trustdb created
gpg: directory '/tmp/qb-gpg/openpgp-revocs.d' created
gpg: revocation certificate stored as '/tmp/qb-gpg/openpgp-revocs.d/460212266CB009DD931886EF7C889A2734A740C5.rev'
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
Signing GPG key fingerprint: 460212266CB009DD931886EF7C889A2734A740C5

============================================================
TESTING VARIANT: stock
============================================================
[stock] Case A (path traversal '../../../../../../../host-secret.txt' in .buildinfo): qb sign rc=0 host_file_signed=YES_HOST_FILE_HASHED_AND_SIGNED
[stock] Case B (missing file in .buildinfo): qb sign rc=0
[stock] Case C (symlink in build dir): qb sign rc=0 symlink_target_signed=YES_SYMLINK_TARGET_HASHED_AND_SIGNED
[stock] Case D (dotfile '.hidden.rpm' in .buildinfo): qb sign rc=0
10:29:05 [qb] 
```

(Lines after `Running stages: sign` are omitted here; they are in the full file.)

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1f686374023ae72da09372785de313105bc58bc0/proofs/QubesOS__qubes-builderv2__272/trace-before-stock.log

</details>

<details><summary>After + regression: PR #272 (5577325) qb package sign, re-sign & publish</summary>

```text
=== QubesOS/qubes-builderv2#272 End-to-End sign_rpm + publish_rpm Proof ===
Date (UTC): 2026-12-12T10:24:51Z
Container OS: Fedora release 45 (Forty Five)
rpm-build-6.1.0-1.fc45.x86_64
rpm-sign-6.1.0-1.fc45.x86_64
createrepo_c-1.2.6-1.fc45.x86_64
gnupg2-2.4.9-18.fc45.x86_64
python3-3.15.2-1.fc45.x86_64
Stock base SHA:   12fc331b832e7384ceeba902a2af6978464857cc
PR #272 head SHA: 5577325734ef9b618207d218a3224f7bf8f7345b
gpg: keybox '/tmp/qb-gpg/pubring.kbx' created
gpg: /tmp/qb-gpg/trustdb.gpg: trustdb created
gpg: directory '/tmp/qb-gpg/openpgp-revocs.d' created
gpg: revocation certificate stored as '/tmp/qb-gpg/openpgp-revocs.d/460212266CB009DD931886EF7C889A2734A740C5.rev'
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
Signing GPG key fingerprint: 460212266CB009DD931886EF7C889A2734A740C5

============================================================
TESTING VARIANT: patched
============================================================
[patched] Case A (path traversal '../../../../../../../host-secret.txt' in .buildinfo): qb sign rc=1 host_file_signed=no
10:29:24 [qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: invalid file name in buildinfo: '../../../../../../../host-secret.txt'
10:29:24 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
qubesbuilder.executors.ExecutorError: Failed to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-trav/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']' (status=1).
qubesbuilder.plugins.sign.SignError: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[patched] Case B (missing file in .buildinfo): qb sign rc=1
10:29:29 [qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: 'missing-subpkg.rpm' is not a regular file in /tmp/art-patched-miss/components/example-advanced/1.0.4-1/host-fc41/build/rpm
10:29:29 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
qubesbuilder.executors.ExecutorError: Failed to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-miss/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']' (status=1).
qubesbuilder.plugins.sign.SignError: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[patched] Case C (symlink in build dir): qb sign rc=1 symlink_target_signed=no
10:29:32 [qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: 'sneaky.rpm' is not a regular file in /tmp/art-patched-sym/components/example-advanced/1.0.4-1/host-fc41/build/rpm
10:29:32 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
qubesbuilder.executors.ExecutorError: Failed to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-sym/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']' (status=1).
qubesbuilder.plugins.sign.SignError: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[patched] Case D (dotfile '.hidden.rpm' in .buildinfo): qb sign rc=1
10:29:36 [qb.sign_rpm.example-advanced.host-fc41.sign] ERROR: invalid file name in buildinfo: '.hidden.rpm'
10:29:36 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
qubesbuilder.executors.ExecutorError: Failed to run '['bash', '-c', '/w/patched/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo /tmp/art-patched-dot/components/example-advanced/1.0.4-1/host-fc41/build/rpm/qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo gpg 460212266CB009DD931886EF7C889A2734A740C5']' (status=1).
qubesbuilder.plugins.sign.SignError: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[... 152 lines of qb sign, re-sign and publish output omitted here; they are in the full file ...]
gpg: Signature made Sat Dec 12 10:29:46 2026 UTC
gpg:                using RSA key 460212266CB009DD931886EF7C889A2734A740C5
gpg: Good signature from "Qubes Builder E2E <builder@qubes.local>" [ultimate]
gpg: Signature made Sat Dec 12 10:29:47 2026 UTC
gpg:                using RSA key 460212266CB009DD931886EF7C889A2734A740C5
gpg: Good signature from "Qubes Builder E2E <builder@qubes.local>" [ultimate]
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm: digests signatures OK
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-dom0-1.0.4-1.fc41.src.rpm: digests signatures OK
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-1.0.4-1.fc41.noarch.rpm: digests signatures OK
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-data-1.0.4-1.fc41.src.rpm: digests signatures OK
/tmp/art-patched-ok/repository-publish/rpm/r4.3/current-testing/host/fc41/rpm/qubes-example-dom0-1.0.4-1.fc41.noarch.rpm: digests signatures OK
[patched] REGRESSION normal sign + re-sign + publish + rpmkeys --checksig: PASS
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1f686374023ae72da09372785de313105bc58bc0/proofs/QubesOS__qubes-builderv2__272/trace-after-pr272.log

</details>

Written with AI assistance.
