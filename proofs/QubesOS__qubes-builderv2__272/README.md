# qubes-builderv2#272: the sign stage signed checksums of files outside the build, and the PR's earlier head refused them

The sign stage of qubes-builderv2 hashed every file listed in a component's buildinfo and signed the result. It runs as `./qb package sign`, and the stock signing script reads the names from the `.buildinfo`. A listed name like `../../../../../../../host-secret.txt` made it hash and sign a file outside the build directory. An earlier head of the pull request refused such buildinfo files, and normal signing and publishing kept working. The runs were in the Qubes CI container, and the logs are [`trace-before-stock.log`](trace-before-stock.log) and [`trace-after-pr272.log`](trace-after-pr272.log).

The issue is [QubesOS/qubes-issues#11390](https://github.com/QubesOS/qubes-issues/issues/11390), which says that no security impact was shown.

This page tested the head `55773257` of [QubesOS/qubes-builderv2#272](https://github.com/QubesOS/qubes-builderv2/pull/272). The revised PR refuses a buildinfo listing a name that contains `/` or equals `..`. For a buildinfo that lists a package that copy-out skipped, it signs as `main` does. The [record of the revision](../QubesOS__qubes-builderv2__272-r3/README.md) tests it.

## Result

Each case changed the `.buildinfo` during `./qb package sign`. Stock is `12fc331`, and the PR is `5577325`.

### Path traversal (`../../../../../../../host-secret.txt`)

| Build | Result |
|---|---|
| Stock | `rc=0`, and the SHA-256 of `/host-secret.txt` was signed into `.buildinfo` |
| PR | `rc=1`, rejected without hashing or signing the host file |

### A listed artifact is missing

| Build | Result |
|---|---|
| Stock | `rc=0`, and the entry was silently dropped from `Signed-Checksums-Sha256` |
| PR | `rc=1`, and signing fails closed |

### A symlink inside `build/rpm/` pointing to `/host-secret.txt`

| Build | Result |
|---|---|
| Stock | `rc=0`, and the SHA-256 of the target file was signed into `.buildinfo` |
| PR | `rc=1`, and the non-regular (symlink) artifact was rejected |

### A file name with a leading dot (`.hidden.rpm`)

| Build | Result |
|---|---|
| Stock | `rc=0` |
| PR | `rc=1`, and the invalid file name was rejected |

### Regression: normal use

The regression run signed twice to check idempotence, published, then ran `rpmkeys --checksig` and `gpg --verify repomd.xml.asc`. Both builds passed. With the PR, all 5 RPMs reported `digests signatures OK`, and `repomd.xml.asc` was valid.

## What was tested

- PR head `5577325734ef9b618207d218a3224f7bf8f7345b`, on the base `12fc331b832e7384ceeba902a2af6978464857cc`.
- The container is `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest`, with `Fedora release 45`.
- KSM was enabled on the KVM host of the container's virtual machine. This is a functional test with no timing claims.
- The test built, signed and published `example-advanced` for `host-fc41`. It has 5 RPMs and a `.buildinfo`.

The packages in the container:

- `rpm-build-6.1.0-1.fc45.x86_64`
- `rpm-sign-6.1.0-1.fc45.x86_64`
- `createrepo_c-1.2.6-1.fc45.x86_64`
- `gnupg2-2.4.9-18.fc45.x86_64`
- `python3-3.15.2-1.fc45.x86_64`

## Not covered

The optional `qubesmirror` submodule (`metalink.py`) was not checked out in the test tree. So `publish_rpm` logged the expected, non-fatal metalink warning. It did that after it had finished `createrepo_c` and the GPG signature of `repomd.xml.asc`. Debian `reprepro` publishing does not use `update-rpmbuildinfo`.

## Files

- [`trace-before-stock.log`](trace-before-stock.log): the cases with the stock build.
- [`trace-after-pr272.log`](trace-after-pr272.log): the cases with the PR.
- [`e2e-builderv2-sign-publish.log`](e2e-builderv2-sign-publish.log): the full session log.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and the test summary written for the PR description.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
