# End-to-end proof: `QubesOS/qubes-builderv2` `copy_out` staging and symlink isolation

- **Upstream base:** `QubesOS/qubes-builderv2` `main` `12fc331b832e7384ceeba902a2af6978464857cc`
- **Live Qubes OS environment:** Qubes OS 4.3.2 nested KVM lab (`qubes-core-dom0-4.3.53-1.fc41.noarch`, Fedora 44 builder AppVM + disposable template with `qubes-utils-4.3.19-1.fc44.x86_64`, `git-core-2.56.1-1.fc44.x86_64`, `python3-pathspec-1.0.3-2.fc44.noarch`; KSM on in nested host, functional test unaffected by KSM)
- **Container / CI environment:** Rootless `podman 4.9.3` (`registry.fedoraproject.org/fedora:41`) + `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (Python 3.15.2)
- **Patch:** [`01-builderv2-copy-out.patch`](01-builderv2-copy-out.patch) (`qubesbuilder/executors/qubes.py`, `qubesbuilder/executors/container.py`, `tests/test_executors.py`)
- **Raw logs:** [`live-qubes-4.3.2-e2e.log`](live-qubes-4.3.2-e2e.log), [`podman-container-e2e.log`](podman-container-e2e.log), [`ci-pytest.log`](ci-pytest.log)

## Before / After Results

| Scenario | Stock `main` (`12fc331b`) | Patched (`01-builderv2-copy-out.patch`) |
|---|---|---|
| Live Qubes 4.3.2 `QubesExecutor.copy_out`: compromised `evil-comp` fetch disposable emits sibling `app-linux-img-converter/.git/hooks/reference-transaction` into `artifacts/sources/`, followed by a real GPG-verified `qb package fetch` of `app-linux-img-converter` | `copy-out` succeeds silently; `reference-transaction` hook fires during verified `qb package fetch` and appends `echo POISONED-BY-evil-comp-FETCH-DISPOSABLE >&2` to `qvm-convert-img` | `copy-out` raises `ExecutorError: Failed to copy-out: expected only 'evil-comp', got ['app-linux-img-converter', 'evil-comp']`; `app-linux-img-converter` stays clean across subsequent `qb package fetch` |
| Rootless `podman 4.9.3` `ContainerExecutor.copy_out`: container places escaping absolute symlink `comp-sym/.qubesbuilder -> <host_secret.yml>` | Symlink copied intact; `QubesComponent.get_parameters()` reads `{'secret_key': 'HOST_SECRET_VALUE'}` from host; stale files in existing destination dir are not removed | Raises `ExecutorError: Failed to copy-out: refusing absolute symlink '.qubesbuilder' -> ...`; `comp-sym` not moved into destination; normal internal relative symlinks, single-file copy-out, and stale-dir replacement all pass |
| `qubesos-ci:latest` `pytest` (including new `copy_out` tests) | Baseline tests pass (new tests fail) | 227 passed, 6 skipped (Qubes-qube-only tests in container), 0 failed |

## Normal-use regression through the real `QubesExecutor` (added by the reviewing lane)

A second live run on the same Qubes OS 4.3.2 lab (nested lab, KSM on at L0; dom0 boot_id `67a87fa9-1d40-4abe-a6a0-7488be1aa60a`) drives `LinuxQubesExecutor.run()` with a real disposable, real qrexec and the real `qfile-unpacker`, once with stock `main` `12fc331b` and once with the patch. It covers the copy-out shapes the build plugins use: a single file replacing an older copy (RPM artifacts), a missing `-debuginfo` file skipped through `no_fail_copy_out_allowed_patterns`, a directory with an internal relative symlink replacing an older directory, and a sibling directory that must stay untouched. Both runs give the same result.

- Script: [`regress.py`](regress.py)
- Raw log: [`live-qubes-4.3.2-regression.log`](live-qubes-4.3.2-regression.log)

Lint and type checks on the patched tree (reviewing lane): `black -l80 --check` on `qubesbuilder/executors` and `tests/test_executors.py` passes (black 26.5.1), and `mypy qubesbuilder` (mypy 1.18.2, Fedora container) prints the same 15 pre-existing errors on `main` and on the patched tree, none in `executors/`. The CI `pytest` targets in `qubesos-ci:latest` give the same 11 environment failures (no docker or qvm tools in the container) on `main` and on the patch; the 2 new tests fail on `main` and pass with the patch.

## Scope not covered

- `WindowsQubesExecutor` (which inherits `QubesExecutor.copy_out`) was not tested against a Windows disposable qube.
- `mypy` was not in the `qubesos-ci:latest` image; it was run separately in a Fedora container (see above).
