# qubes-builderv2: five state bugs in the publish plugins, checked before and after a patch

Five qubes-builderv2 publish bugs leave a repository in the wrong state or make publishing fail. A stale RPM stays published, the Arch Linux path raises `TypeError`, and a rebuild in the same repository is taken for published. A Debian rollback finds nothing to restore, and the Windows checksum file hashes itself. With the patch, each case behaved as intended, and the upstream tests passed as before. The checks ran in the Qubes CI container against the real plugin classes, with the signing commands stubbed. The log is [`ci-before-after.log`](ci-before-after.log).

No pull request was opened for these fixes. Since 14 December 2026 the audit sends only security fixes upstream, so they stay in this tracker.

## Result

Stock is `main` at `12fc331b`. The patch is [`04-builderv2-publish-fixes.patch`](04-builderv2-publish-fixes.patch).

### `publish_rpm`, when the source hash changes

The code is at `publish_rpm/__init__.py:446`.

| Build | Result |
|---|---|
| Stock | passes a `dict` (`repository`) to `unpublish()`, and leaves the stale RPM in `current-testing` |
| Patched | passes `repository["name"]`, and unpublishes the stale RPM cleanly |

### `publish_archlinux`, when the source hash changes

The code is at `publish_archlinux/__init__.py:435`.

| Build | Result |
|---|---|
| Stock | passes a `dict` (`repository`) to `unpublish()`, and raises `TypeError` |
| Patched | passes `repository["name"]`, and succeeds cleanly |

### `PublishPlugin.is_published()` and `can_be_published_in_stable()`

| Build | Result |
|---|---|
| Stock | ignores a `source-hash` mismatch when a rebuild goes to the same repository |
| Patched | `check_source_hash=True` checks `build_info["source-hash"]` |

### `publish_deb`, when an unpublish is rolled back

The code is at `publish_deb/__init__.py:601`.

| Build | Result |
|---|---|
| Stock | checks `str in list[dict]`, which is always `False`, and lacked the historical `build_artifacts_dir` |
| Patched | matches `r.get("name") == repository_publish`, and publishes the prior version again from the historical `build` directory |

### `sign_digest()` of `publish_windows`

The code is at `publish_windows/__init__.py:83`.

| Build | Result |
|---|---|
| Stock | hashes `SHA256SUMS` into itself on the second target, so `sha256sum -c` fails |
| Patched | leaves `SHA256SUMS` out, and `sha256sum -c` exits `0` |

### The upstream tests

`pytest` passed 134 tests with both builds. It ran these test modules:

- `test_windows`
- `test_plugins`
- `test_objects`
- `test_pipeline`

## Environment

- The upstream base of QubesOS/qubes-builderv2 is main at `12fc331b832e7384ceeba902a2af6978464857cc`.
- The container is the official `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest`, with Python 3.15.2.
- It ran under rootless `podman 4.9.3`.
- The log doesn't record the KSM state of the host. These checks measure no timing or memory.

## Not covered

The checks stubbed GPG and metadata signing in the real `PublishPlugin` subclasses. A full end-to-end `qb package publish` against live signed RPM, DEB, Arch and Windows repositories was not run.

Models used: tests by Claude Opus 5.5 and Gemini 4 Neon, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
