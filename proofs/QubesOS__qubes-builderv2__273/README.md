# qubes-builderv2#273: the ISO template cache accepted unsigned and wrongly signed template RPMs

The installer build cached an unsigned template RPM and one signed with the Fedora key. With the pull request, both were refused, and a template signed with the Qubes template key was still accepted. The runs were in the Qubes CI container, and the logs are [`trace-before-stock.log`](trace-before-stock.log) and [`trace-after-pr273.log`](trace-after-pr273.log).

[QubesOS/qubes-builderv2#273](https://github.com/QubesOS/qubes-builderv2/pull/273) was closed without merging on 16 December 2026. The maintainers merged their own fix the same day, through QubesOS/qubes-builderv2#275: the commit `4a983213` ("installer: verify templates cache signatures"). Its message says "Supersedes QubesOS/qubes-builderv2#273" and "Closes QubesOS/qubes-issues#11391". This page tested #273, not that commit.

## Result

The test ran `make iso-templates-cache` on a local repository. Stock is `12fc331`, and the PR is `988b6b6`. The test package is `qubes-template-test-4.3.0-1.noarch.rpm`.

| Package and build | Result |
|---|---|
| unsigned, stock | `rc=0`, accepted into the cache |
| unsigned, PR | `Error 1` (`digests SIGNATURES NOT OK`) |
| signed with the `[fedora]` key, stock | `rc=0`, accepted through the imported `[fedora]` key |
| signed with the `[fedora]` key, PR | `Error 1` (`digests SIGNATURES NOT OK`) |
| signed with the `[qubes-templates-itl]` key, stock | `rc=0` |
| signed with the `[qubes-templates-itl]` key, PR | `rc=0` (`digests signatures OK`) |

## What was tested

- PR head `988b6b6a5ebef0d3127759fd134e6ab34536e525`, on the base `12fc331b832e7384ceeba902a2af6978464857cc`.
- The container is `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest`, with `Fedora release 45`.
- KSM was enabled on the host of the container's virtual machine. This functional signature test measures no timing or memory.

The tools in the container:

- `/usr/sbin/dnf-3`
- `rpm-build-6.1.0-1.fc45.x86_64`
- `rpm-sign-6.1.0-1.fc45.x86_64`
- `createrepo_c-1.2.6-1.fc45.x86_64`
- `gnupg2-2.4.9-18.fc45.x86_64`

## Not covered

The full Lorax installer ISO build (`qb installer build`) was not run. The PR touches only one Makefile target, `make iso-templates-cache` in `qubesbuilder/plugins/installer/Makefile`.

## Files

- [`trace-before-stock.log`](trace-before-stock.log): the three cases with the stock build.
- [`trace-after-pr273.log`](trace-after-pr273.log): the three cases with the PR.
- [`e2e-iso-templates-cache.log`](e2e-iso-templates-cache.log): the full session log.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and the test summary written for the PR description.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
