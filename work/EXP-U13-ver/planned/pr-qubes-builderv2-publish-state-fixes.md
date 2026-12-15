Title: publish: fix unpublish repository arg type, source-hash check, deb rollback, and Windows SHA256SUMS self-hashing [bug:low]

Four state-management bugs affect `qubes-builderv2` publish plugins when republishing rebuilt packages, rolling back Debian packages, or publishing multi-target Windows components:

- `publish_rpm` (`qubesbuilder/plugins/publish_rpm/__init__.py:446`) and `publish_archlinux` (`qubesbuilder/plugins/publish_archlinux/__init__.py:435`) pass the `repository` dict (`{"name": ..., "timestamp": ...}`) instead of `repository["name"]` to `self.unpublish()` when `source-hash` changes, unlike `publish_deb` and `publish_windows`. In `publish_rpm` this leaves stale RPMs in the real repository and writes metadata into a bogus `{name: ...}` path; in `publish_archlinux` it raises `TypeError` on `Path / dict`.
- `PublishPlugin.is_published()` only checks the repository name without comparing `build_info["source-hash"]` against `publish_info["source-hash"]`. Same-repository republication after local source edits short-circuits as "Already published" before reaching the unpublish block, and `can_be_published_in_stable()` can accept a newly rebuilt `source-hash` using an older build's `current-testing` timestamp.
- `publish_deb` rollback on `unpublish=True` (`qubesbuilder/plugins/publish_deb/__init__.py:601`) checks `repository_publish in publish_info.get("repository-publish", [])`, which compares a `str` against a `list[dict]` and is always `False`, and `DEBPublishPlugin.publish()` always reads the current version's `build` directory instead of the historical version's directory.
- `WindowsPublishPlugin.sign_digest()` (`qubesbuilder/plugins/publish_windows/__init__.py:83`) excludes `*.asc` but not `SHA256SUMS`, so a second target or repeated run hashes `SHA256SUMS` into itself and causes `sha256sum -c SHA256SUMS` to fail.

Tested in `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (Python 3.15.2) by running the real `RPMPublishPlugin`, `ArchlinuxPublishPlugin`, `DEBPublishPlugin`, and `WindowsPublishPlugin` classes before and after the patch, plus `pytest tests/test_windows.py tests/test_plugins.py tests/test_objects.py tests/test_pipeline.py` (134 passed). GPG and metadata signing commands were stubbed in the plugin reproducer; full live repository publishing was not run. Full proof and trace: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0c0c53423392d58be68eb93eab5edb488f0889fd/proofs/QubesOS__qubes-builderv2__publish-state-fixes/README.md

<details>
<summary>Before and after: qubesos-ci:latest PublishPlugin verification + pytest (134 passed)</summary>

```text
--- EXP-U13-04 BEFORE (stock 12fc331b) ---
[Case 1: publish_rpm source-hash change] err=None dict_passed=True stale_rpm_left_in_repo=True
[Case 2: publish_archlinux source-hash change] err="TypeError: unsupported operand type(s) for /: 'PosixPath' and 'dict'"
[Case 3: publish_deb unpublish rollback] republished_1.0.0-1=False republished_wrong_1.0.0-2=False
[Case 4: publish_windows multi-target sign_digest] self_hashed=True sha256sum_check_rc=1
OVERALL: FAIL (Case 1, Case 2, Case 3, Case 4)
--- EXP-U13-04 AFTER (patched) ---
[Case 1: publish_rpm source-hash change] err=None dict_passed=False stale_rpm_left_in_repo=False
[Case 2: publish_archlinux source-hash change] err=None
[Case 3: publish_deb unpublish rollback] republished_1.0.0-1=True republished_wrong_1.0.0-2=False
[Case 4: publish_windows multi-target sign_digest] self_hashed=False sha256sum_check_rc=0
OVERALL: PASS (all 4 publish plugin bugs fixed & sha256sum -c clean)
134 passed, 13 warnings in 6.34s
```

</details>

Written with AI assistance.
