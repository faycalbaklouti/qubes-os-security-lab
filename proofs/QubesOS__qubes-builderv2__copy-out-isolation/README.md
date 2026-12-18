# qubes-builderv2: copy-out let one build step write into another component and follow a symlink out of the build

With stock qubes-builderv2, the fetch disposable of one component could add files for another component when its results were copied out. In a live run on Qubes OS 4.3.2, such a file was a git hook in the source tree of a second component. A later GPG-verified fetch of that component ran the hook, which changed its source. In a container build, copy-out also kept an absolute symlink that made the host read a file outside the build. With the patch, copy-out refused both, and normal builds still copied out the same results. The main logs are [`live-qubes-4.3.2-e2e.log`](live-qubes-4.3.2-e2e.log) and [`podman-container-e2e.log`](podman-container-e2e.log).

Security grounds: the attacker controls the fetch disposable of one component, for example through its source repository. With stock copy-out, that disposable could change the source of another component, which the build then signs and ships. The live run simulated that compromise: the disposable sent the extra files itself.

The patch was sent as [QubesOS/qubes-builderv2#274](https://github.com/QubesOS/qubes-builderv2/pull/274) on 12 December 2026, with this page as its proof. It was closed without merging on 16 December 2026. That day the maintainers merged their own fix, QubesOS/qubes-builderv2#276 by Frédéric Pierret, which says "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/274". This page tested the patch of #274, not that fix. A later question about a gap in #274 did not hold up ([its record](../QubesOS__qubes-builderv2__copy-out-staging-symlinks/README.md)).

## Result

Stock is `main` at `12fc331b`. The patch is [`01-builderv2-copy-out.patch`](01-builderv2-copy-out.patch).

### Live on Qubes OS 4.3.2: the Qubes executor

A fetch disposable for the component `evil-comp` sends an extra entry into `artifacts/sources/`. The entry is `app-linux-img-converter/.git/hooks/reference-transaction`, a git hook for a sibling component. Then a real GPG-verified `qb package fetch` of `app-linux-img-converter` runs. The code under test is `QubesExecutor.copy_out`.

| Build | Result |
|---|---|
| Stock | `copy-out` succeeds silently. The `reference-transaction` hook fires during the verified `qb package fetch` and appends `echo POISONED-BY-evil-comp-FETCH-DISPOSABLE >&2` to `qvm-convert-img`. |
| Patch | `copy-out` raises `ExecutorError: Failed to copy-out: expected only 'evil-comp', got ['app-linux-img-converter', 'evil-comp']`. `app-linux-img-converter` stays clean across the next `qb package fetch`. |

### Rootless podman 4.9.3: the container executor

The container places an absolute symlink that leaves the build, `comp-sym/.qubesbuilder -> <host_secret.yml>`. The code under test is `ContainerExecutor.copy_out`. On the host, `QubesComponent.get_parameters()` then reads the component's settings through that link.

| Build | Result |
|---|---|
| Stock | The symlink is copied as it is, and the host reads `{'secret_key': 'HOST_SECRET_VALUE'}` through it. Stale files in an existing destination directory are not removed. |
| Patch | It raises `ExecutorError: Failed to copy-out: refusing absolute symlink '.qubesbuilder' -> ...`, and `comp-sym` is not moved into the destination. Normal internal relative symlinks, single-file copy-out and the replacement of a stale directory all pass. |

### pytest in `qubesos-ci:latest`

| Build | Result |
|---|---|
| Stock | the existing tests pass, and the new `copy_out` tests fail |
| Patch | 227 passed, 6 skipped (tests that need a qube), 0 failed |

The log is [`ci-pytest.log`](ci-pytest.log). That run deselected 11 tests.

## Normal use through the real Qubes executor

A second live run on the same Qubes OS 4.3.2 system drove `LinuxQubesExecutor.run()`. It used a real disposable, qrexec and `qfile-unpacker`. Stock main at `12fc331b` and the patch gave the same result in one run each.

It covered the copy-out shapes that the build plugins use:

- a single file that replaces an older copy, as for RPM artifacts;
- a missing `-debuginfo` file, skipped through `no_fail_copy_out_allowed_patterns`;
- a directory with an internal relative symlink that replaces an older directory;
- a sibling directory that must stay untouched.

The script is [`regress.py`](regress.py), and the log is [`live-qubes-4.3.2-regression.log`](live-qubes-4.3.2-regression.log). The dom0 boot_id was `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`.

## Lint and type checks

- `black -l80 --check` (black 26.5.1) passes on the executors directory and on its test file.
- `mypy qubesbuilder` (mypy 1.18.2, in a Fedora container) prints the same 15 errors on `main` and with the patch. None of them is in `executors/`.
- A later run of all CI pytest targets in `qubesos-ci:latest` included those 11 tests. They failed in the same way on `main` and with the patch, because the container lacks docker and the qvm tools. The 2 new tests fail on `main` and pass with the patch.

## Environment

- The upstream base is main at `12fc331b832e7384ceeba902a2af6978464857cc`.
- The live runs used Qubes OS 4.3.2 running nested under KVM, with `qubes-core-dom0-4.3.53-1.fc41.noarch`.
- KSM was on in the KVM host. This functional test measures no timing or memory.
- The builder qube and the disposable template ran Fedora 44, with `qubes-utils-4.3.19-1.fc44.x86_64` and `git-core-2.56.1-1.fc44.x86_64`.
- They also had `python3-pathspec-1.0.3-2.fc44.noarch`.
- The container runs used rootless `podman 4.9.3` with `registry.fedoraproject.org/fedora:41`.
- The CI runs used `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest`, with Python 3.15.2.

The patch changes `qubesbuilder/executors/qubes.py` and `qubesbuilder/executors/container.py`. Its tests are in `tests/test_executors.py`.

## Not covered

- `WindowsQubesExecutor`, which inherits `QubesExecutor.copy_out`, was not tested against a Windows disposable qube.
- `mypy` is not in the `qubesos-ci:latest` image, so it ran in a separate Fedora container.

Models used: finding by Gemini 4 Carbon, patch and tests by Claude Opus 5.5 and Gemini 4 Neon, regression run and page text by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
