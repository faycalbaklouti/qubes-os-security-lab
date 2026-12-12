# Verification record: `QubesOS/qubes-builderv2` publish plugin state bugs

- **Upstream base:** `QubesOS/qubes-builderv2` `main` `12fc331b832e7384ceeba902a2af6978464857cc`
- **Environment:** Official `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` container (Python 3.15.2, rootless `podman 4.9.3`)
- **Patch:** [`04-builderv2-publish-fixes.patch`](04-builderv2-publish-fixes.patch)
- **Raw trace:** [`ci-before-after.log`](ci-before-after.log)

## Before / After Results

| Bug | Stock `12fc331b` | Patched |
|---|---|---|
| `publish_rpm` source-hash change (`publish_rpm/__init__.py:446`) | Passes `dict` (`repository`) to `unpublish()`; leaves stale RPM in `current-testing` | Passes `repository["name"]`; unpublishes stale RPM cleanly |
| `publish_archlinux` source-hash change (`publish_archlinux/__init__.py:435`) | Passes `dict` (`repository`) to `unpublish()`; raises `TypeError` | Passes `repository["name"]`; succeeds cleanly |
| `PublishPlugin.is_published()` / `can_be_published_in_stable()` | Ignores `source-hash` mismatch on same-repo rebuild | `check_source_hash=True` checks `build_info["source-hash"]` |
| `publish_deb` unpublish rollback (`publish_deb/__init__.py:601`) | Checks `str in list[dict]` (always `False`) and lacked historical `build_artifacts_dir` | Matches `r.get("name") == repository_publish` and republishes prior version from historical `build` dir |
| `publish_windows` `sign_digest()` (`publish_windows/__init__.py:83`) | Hashes `SHA256SUMS` into itself on second target (`sha256sum -c` fails) | Excludes `SHA256SUMS`; `sha256sum -c` exits `0` |
| Upstream `pytest` (`test_windows`, `test_plugins`, `test_objects`, `test_pipeline`) | 134 passed | 134 passed |

## Scope not covered

- Tested in `qubesos-ci:latest` against the real `PublishPlugin` subclasses with stubbed GPG/metadata signing commands; full end-to-end `qb package publish` against live signed RPM/DEB/Arch/Windows repositories was not run.
