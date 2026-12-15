# EXP-U13-04: `qubes-builderv2` Publish Plugins Pass Dicts to `unpublish()`, Skip `source-hash` Mismatches in `is_published()`, Fail `publish_deb` Rollback, and Self-Hash `SHA256SUMS` on Windows

Four state-management bugs affect `qubes-builderv2` repository publishing plugins: `publish_rpm` and `publish_archlinux` pass the `repository` dictionary (`{"name": ..., "timestamp": ...}`) instead of `repository["name"]` to `self.unpublish()` when `source-hash` changes; `PublishPlugin.is_published()` and `can_be_published_in_stable()` ignore `source-hash` mismatches on local rebuilds; `publish_deb` `unpublish` rollback checks `repository_publish in publish_info.get("repository-publish", [])` (`str` in `list[dict]`, always `False`) and lacks historical `build_artifacts_dir` plumbing; and `publish_windows` `sign_digest()` hashes `SHA256SUMS` into itself on multi-target or repeated runs.

- **Suggested title suffix:** `[bug:low]`
- **Component:** `QubesOS/qubes-builderv2` (`12fc331b832e7384ceeba902a2af6978464857cc`)
- **Affected configuration:** Opt-in (`qubes-builderv2` `publish` stage for RPM, Arch Linux, Debian, and Windows components)
- **Attacker -> Victim / Boundary:** Functional / repository-integrity bug (no untrusted attacker boundary; leaves stale RPMs published on `source-hash` change, breaks Debian unpublish rollback, and invalidates `sha256sum -c SHA256SUMS` on multi-target Windows components)
- **Evidence tier:** Official `qubesos-ci:latest` container executing real `RPMPublishPlugin`, `ArchlinuxPublishPlugin`, `DEBPublishPlugin`, `WindowsPublishPlugin`, `sha256sum -c`, and `pytest tests/test_windows.py tests/test_plugins.py` (`65 passed`)

## Root Cause

1. **`publish_rpm/__init__.py:444-447` and `publish_archlinux/__init__.py:431-435`:**
   - Unlike `publish_deb/__init__.py:511` and `publish_windows/__init__.py:253` (which pass `repository["name"]`), `publish_rpm` and `publish_archlinux` pass the dict `repository` directly to `self.unpublish()`.
   - In `publish_rpm`, `get_target_dir()` interpolates `repository_publish` via an f-string, leaving stale RPMs in the real repository and running metadata creation inside a bogus `r4.3/{'name': ...}/` path. In `publish_archlinux`, `Path / repository_publish` raises `TypeError`.
2. **`publish/__init__.py:124-138`:**
   - `is_published()` checks `r["name"]` without comparing `build_info["source-hash"]` against `publish_info["source-hash"]`, causing same-repository republication after local source edits to short-circuit as "Already published" and allowing `can_be_published_in_stable()` to count an older build's testing age toward a newly rebuilt `source-hash`.
3. **`publish_deb/__init__.py:206-218, 591-613`:**
   - `if repository_publish in publish_info.get("repository-publish", []):` compares a `str` against dicts (`False`), and `DEBPublishPlugin.publish()` always read the current version's `build` directory rather than the historical version's `prev_publish_dir.parent / "build"`.
4. **`publish_windows/__init__.py:82-89`:**
   - `sign_digest()` excludes `*.asc` but not `component_dir / "SHA256SUMS"`. When `parameters["build"]` has multiple targets (or `sign_digest()` runs more than once on `component_dir`), the second pass hashes the first pass's `SHA256SUMS` into `SHA256SUMS` and overwrites it, causing `sha256sum -c SHA256SUMS` to fail.

## Minimal Fix

- Pass `repository["name"]` to `self.unpublish()` in `publish_rpm` and `publish_archlinux`.
- Add `check_source_hash: bool = False` to `PublishPlugin.is_published()` and enable it in the `not unpublish` pre-check and `can_be_published_in_stable()`.
- In `publish_deb`, match `r.get("name") == repository_publish` across historical publish artifacts (excluding `current_publish_dir`, picking the most recent timestamp) and pass `build_artifacts_dir=prev_build_dir` (and `prev_keyring_dir`) into `self.publish()`.
- Exclude `file == sha256sums` in `WindowsPublishPlugin.sign_digest()`.

## Verification (`pre-fix FAIL -> post-fix PASS`)

```text
$ podman run --rm --user root -v /srv/qubes-lab/runs/completion-20261212/EXP-U13:/exp:ro registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest python3 /exp/poc_f04.py --tree /exp/src/qubes-builderv2
[Case 1: publish_rpm source-hash change] err=None dict_passed=True stale_rpm_left_in_repo=True
[Case 2: publish_archlinux source-hash change] err="TypeError: unsupported operand type(s) for /: 'PosixPath' and 'dict'"
[Case 3: publish_deb unpublish rollback] republished_1.0.0-1=False republished_wrong_1.0.0-2=False
[Case 4: publish_windows multi-target sign_digest] self_hashed=True sha256sum_check_rc=1
OVERALL: FAIL (Case 1, Case 2, Case 3, Case 4)
(exit=1)
$ git -C /srv/qubes-lab/runs/completion-20261212/EXP-U13/src/qubes-builderv2 apply --check /srv/qubes-lab/runs/completion-20261212/EXP-U13/f04.patch
(exit=0)
$ podman run --rm --user root -v /srv/qubes-lab/runs/completion-20261212/EXP-U13:/exp:ro registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest bash -c "python3 /exp/poc_f04.py --tree /exp/work_f04 && cp -a /exp/work_f04 /tmp/w4 && PYTHONPATH=/tmp/w4 pytest -q /tmp/w4/tests/test_windows.py /tmp/w4/tests/test_plugins.py"
[Case 1: publish_rpm source-hash change] err=None dict_passed=False stale_rpm_left_in_repo=False
[Case 2: publish_archlinux source-hash change] err=None
[Case 3: publish_deb unpublish rollback] republished_1.0.0-1=True republished_wrong_1.0.0-2=False
[Case 4: publish_windows multi-target sign_digest] self_hashed=False sha256sum_check_rc=0
OVERALL: PASS (all 4 publish plugin bugs fixed & sha256sum -c clean)
.................................................................        [100%]
65 passed in 1.94s
(exit=0)
```
