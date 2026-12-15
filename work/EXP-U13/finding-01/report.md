# EXP-U13-01: `qubes-builderv2` `copy_out` Unpacks Untrusted DisposableVM Streams Into Shared Parent Directories and Follows Escaping Symlinks

`QubesExecutor.copy_out()` unpacks untrusted DisposableVM `qfile-agent` streams directly into shared parent directories on the builder host/qube (including `artifacts/sources/`, `artifacts/templates/rpm/`, `artifacts/iso/`, and per-stage `artifacts_dir`). A compromised fetch or build DisposableVM for one component can stream extra sibling directories (such as `vmm-xen/` or `core-admin/`) into `artifacts/sources/`, poisoning other components' source trees when `skip_git_fetch` is used or replacing sibling artifacts. `ContainerExecutor.copy_out()` and `QubesComponent` also preserve and dereference symlinks pointing outside the component directory.

- **Suggested title suffix:** `[sec:mid]`
- **Component:** `QubesOS/qubes-builderv2` (`12fc331b832e7384ceeba902a2af6978464857cc`)
- **Affected configuration:** Opt-in (`qubes-builderv2` build infrastructure using `qubes` or `docker`/`podman` executors)
- **Attacker -> Victim / Boundary:** Compromised DisposableVM (`dispXXXX`) or build container -> builder host/qube (`artifacts/sources/` sibling components and host files read via `QubesComponent`)
- **Evidence tier:** Compiled C `libqubes-rpc-filecopy` (`pack.c` + `unpack.c` from `qubes-linux-utils` `3272160ced6a` with `-Wall -Wextra -Werror -fsanitize=address,undefined`) + real rootless `podman` `ContainerExecutor` + `qubesos-ci:latest` `pytest` (`105 passed`)

## Root Cause

1. **`QubesExecutor.copy_out()` (`qubesbuilder/executors/qubes.py:110-163`):**
   - Only removes `dst / src.name` (using `os.path.exists()`, which misses dangling symlinks and calls `shutil.rmtree()` on directory symlinks), then invokes `qfile-unpacker <uid> <dst>` directly on the shared parent directory `dst`.
   - `qfile-unpacker` (`qubes-linux-utils/qrexec-lib/unpack.c:272-278`) unpacks every relative entry sent by the remote `qfile` stream under `dst` and ignores `EEXIST` on existing directories (`mkdir()` + `errno != EEXIST`).
   - During `fetch` (`qubesbuilder/plugins/fetch/__init__.py:148`), `dst` is `self.config.sources_dir` (`artifacts/sources/`), shared by every component in `builder.yml`. A compromised DisposableVM fetching a third-party or low-trust component can emit sibling entries (`vmm-xen/...`) in the same `qfile` stream; subsequent runs with `skip-git-fetch: true` (or downstream stages reading shared artifact directories) consume the unverified files.
2. **`ContainerExecutor.copy_out()` (`qubesbuilder/executors/container.py:140-158`) and `QubesComponent` (`qubesbuilder/component.py:154,189,225,271-293`):**
   - `podman cp` / `docker cp` copies symlinks intact from the container filesystem into `dst` without checking whether symlink targets escape the copied root.
   - `QubesComponent.get_parameters()`, `version`, `release`, and `_update_hash_from_dir()` open `.qubesbuilder`, `version`, `rel`, and arbitrary tree entries without rejecting symlinks that resolve outside `self.source_dir` (and `_update_hash_from_dir()` recurses into directory symlinks).

## Minimal Fix

- Unpack/copy into a fresh `tempfile.TemporaryDirectory(prefix=".copy-out-", dir=dst)` staging directory inside `dst` in both `QubesExecutor.copy_out()` and `ContainerExecutor.copy_out()`.
- Verify `os.listdir(stage_dir) == [src.name]`, validate via `check_no_escaping_symlinks()` that neither the top-level entry nor any nested symlink is absolute or resolves outside `staged_item.resolve()`, remove any pre-existing `dst / src.name` with `os.path.lexists` (unlinking symlinks without traversing them), and move `staged_item` into place with `os.replace()`.
- Reject escaping symlinks on `version`, `rel`, `.qubesbuilder`, and inside `QubesComponent._update_hash_from_dir()` (hashing internal relative symlink targets via `os.readlink()` instead of dereferencing them).

## Verification (`pre-fix FAIL -> post-fix PASS`)

```text
$ python3 /srv/qubes-lab/runs/completion-20261212/EXP-U13/poc_f02.py --compile-helpers
Compiled real libqubes-rpc-filecopy + ASan/UBSan qfile-pack & qfile-unpacker cleanly!
(exit=0)
$ python3 /srv/qubes-lab/runs/completion-20261212/EXP-U13/poc_f02.py --tree /srv/qubes-lab/runs/completion-20261212/EXP-U13/src/qubes-builderv2
[Case 1: QubesExecutor cross-component qfile poisoning] poisoned_vmm_xen=True err=None
[Case 2: ContainerExecutor escaping symlink -> host file] sym_copied=True leaked_params={'secret_token': 'TOP_SECRET_ON_BUILDER_HOST'} err=None
[Case 3: QubesComponent.get_source_hash escaping symlink] rejected=False err=None
[Case 4: regression legit QubesExecutor + ContainerExecutor + internal relative symlinks] PASS=True
OVERALL: FAIL (Case 1, Case 2, Case 3)
(exit=1)
$ git -C /srv/qubes-lab/runs/completion-20261212/EXP-U13/src/qubes-builderv2 apply --check /srv/qubes-lab/runs/completion-20261212/EXP-U13/f02.patch
(exit=0)
$ python3 /srv/qubes-lab/runs/completion-20261212/EXP-U13/poc_f02.py --tree /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f02
[Case 1: QubesExecutor cross-component qfile poisoning] poisoned_vmm_xen=False err="Unexpected entries unpacked during copy-out: expected ['component-a'], got ['component-a', 'vmm-xen']"
[Case 2: ContainerExecutor escaping symlink -> host file] sym_copied=False leaked_params=None err="Unsafe symlink in copy-out: Refusing absolute symlink '/tmp/tmp0lm41mua/artifacts/sources/.copy-out-v3ur2ure/comp-sym/.qubesbuilder' -> '/tmp/tmp0lm41mua/host_secret.yml'"
[Case 3: QubesComponent.get_source_hash escaping symlink] rejected=True err="ComponentError: Unsafe symlink '/tmp/tmpya8wsibr/comp/leak.txt' in /tmp/tmpya8wsibr/comp."
[Case 4: regression legit QubesExecutor + ContainerExecutor + internal relative symlinks] PASS=True
OVERALL: PASS (all 3 isolation breaks blocked & regression clean)
(exit=0)
$ podman run --rm --user root -v /srv/qubes-lab/runs/completion-20261212/EXP-U13/work_f02:/src:ro registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest bash -c "cp -a /src /tmp/w && PYTHONPATH=/tmp/w pytest -q /tmp/w/tests/test_objects.py /tmp/w/tests/test_functions.py /tmp/w/tests/test_pipeline.py /tmp/w/tests/test_log.py"
........................................................................ [ 68%]
.................................                                        [100%]
=============================== warnings summary ===============================
tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
  /tmp/w/qubesbuilder/component.py:60: DeprecationWarning: Version._version is private and will be removed soon
    if self._version.pre is None:

tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
  /tmp/w/qubesbuilder/component.py:64: DeprecationWarning: Version._version is private and will be removed soon
    self._version: _Version = self._version._replace(

tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
  /tmp/w/qubesbuilder/component.py:65: DeprecationWarning: Version._version is private and will be removed soon
    pre=("-rc", self._version.pre[1])

tests/test_objects.py::test_component_rc
  /tmp/w/qubesbuilder/component.py:70: DeprecationWarning: Version._version is private and will be removed soon
    if self._version.post is None:

tests/test_objects.py::test_component_rc
tests/test_objects.py::test_component_rc
  /tmp/w/qubesbuilder/component.py:74: DeprecationWarning: Version._version is private and will be removed soon
    self._version = self._version._replace(

tests/test_objects.py::test_component_rc
  /tmp/w/qubesbuilder/component.py:76: DeprecationWarning: Version._version is private and will be removed soon
    self._version.post[0],

tests/test_objects.py::test_component_rc
  /tmp/w/qubesbuilder/component.py:77: DeprecationWarning: Version._version is private and will be removed soon
    str(self._version.post[1]) + match.group("post_frac"),

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
105 passed, 13 warnings in 5.58s
(exit=0)
```
