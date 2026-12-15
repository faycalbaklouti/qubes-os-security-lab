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

## Scope not covered

- `WindowsQubesExecutor` (which inherits `QubesExecutor.copy_out`) was not tested against a Windows disposable qube.
- `mypy` was not installed in the `qubesos-ci:latest` container image.
