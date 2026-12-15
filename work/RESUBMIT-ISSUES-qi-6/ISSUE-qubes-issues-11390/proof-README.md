# End-to-End Proof: QubesOS/qubes-builderv2#272

PR head tested: `5577325734ef9b618207d218a3224f7bf8f7345b` (base: `12fc331b832e7384ceeba902a2af6978464857cc`)

## Environment

- Container: `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (`Fedora release 45`, KSM enabled on L0 KVM host; functional test with no timing claims)
- Packages: `rpm-build-6.1.0-1.fc45.x86_64`, `rpm-sign-6.1.0-1.fc45.x86_64`, `createrepo_c-1.2.6-1.fc45.x86_64`, `gnupg2-2.4.9-18.fc45.x86_64`, `python3-3.15.2-1.fc45.x86_64`
- Component built, signed, and published: `example-advanced` (`host-fc41`, 5 RPMs + `.buildinfo`)

## Results

| `.buildinfo` scenario during `./qb package sign` | Stock (`12fc331`) | PR #272 (`5577325`) |
|---|---|---|
| Path traversal (`../../../../../../../host-secret.txt`) | `rc=0`; SHA-256 of `/host-secret.txt` signed into `.buildinfo` | `rc=1`; rejected without hashing or signing host file |
| Missing listed artifact in `.buildinfo` | `rc=0`; silently dropped from `Signed-Checksums-Sha256` | `rc=1`; signing fails closed |
| Symlink inside `build/rpm/` pointing to `/host-secret.txt` | `rc=0`; target file SHA-256 signed into `.buildinfo` | `rc=1`; non-regular/symlink artifact rejected |
| Leading-dot filename (`.hidden.rpm`) | `rc=0` | `rc=1`; invalid filename rejected |
| Regression: normal `sign`, idempotent re-`sign`, `publish`, `rpmkeys --checksig`, `gpg --verify repomd.xml.asc` | Passed | Passed (all 5 RPMs `digests signatures OK`, `repomd.xml.asc` valid) |

## Scope Not Covered

The optional `qubesmirror` submodule (`metalink.py`) was not checked out in the standalone test tree, so `publish_rpm` logged the expected non-fatal metalink warning after completing `createrepo_c` and `repomd.xml.asc` GPG signing. Debian `reprepro` publishing is untouched by `update-rpmbuildinfo`.
