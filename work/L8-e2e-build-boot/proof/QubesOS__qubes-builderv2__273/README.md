# End-to-End Proof: QubesOS/qubes-builderv2#273

PR head tested: `988b6b6a5ebef0d3127759fd134e6ab34536e525` (base: `12fc331b832e7384ceeba902a2af6978464857cc`)

## Environment

- Container: `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (`Fedora release 45`, KSM enabled on L0 host; functional signature-enforcement test)
- Tools: `/usr/sbin/dnf-3`, `rpm-build-6.1.0-1.fc45.x86_64`, `rpm-sign-6.1.0-1.fc45.x86_64`, `createrepo_c-1.2.6-1.fc45.x86_64`, `gnupg2-2.4.9-18.fc45.x86_64`

## Results

| `make iso-templates-cache` repository input | Stock (`12fc331`) | PR #273 (`988b6b6`) |
|---|---|---|
| Unsigned `qubes-template-test-4.3.0-1.noarch.rpm` | `rc=0` (accepted into cache) | `Error 1` (`digests SIGNATURES NOT OK`) |
| `[fedora]`-key-signed `qubes-template-test-4.3.0-1.noarch.rpm` | `rc=0` (accepted via imported `[fedora]` key) | `Error 1` (`digests SIGNATURES NOT OK`) |
| `[qubes-templates-itl]`-key-signed `qubes-template-test-4.3.0-1.noarch.rpm` | `rc=0` | `rc=0` (`digests signatures OK`) |

## Scope Not Covered

A full multi-gigabyte Lorax installer ISO build (`qb installer build`) was not run; `make iso-templates-cache` in `qubesbuilder/plugins/installer/Makefile` is the sole Makefile target touched by this PR.
