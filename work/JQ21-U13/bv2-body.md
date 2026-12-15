A compromised disposable used for one component can write into other components during copy-out. `QubesExecutor.copy_out()` hands the shared destination directory (for example `artifacts/sources/`) straight to `qfile-unpacker`, which accepts every top-level entry the disposable sends, not only the requested one.

On a live Qubes OS 4.3.2 lab, the fetch disposable of one component planted a `.git/hooks/reference-transaction` hook in another component. That component's next normal `qb package fetch` verified its signed tag and then ran the hook in its own fetch disposable, which changed `qvm-convert-img` in the fetched source.

This PR copies into a new temporary directory next to the destination, checks that it holds only the requested name, and then replaces the destination with it. `ContainerExecutor.copy_out()` gets the same staging, and it now rejects absolute symlinks and symlinks that point outside the copied tree, which `qfile-unpacker` already rejects for the qubes executor.

Behaviour changes for normal builds:
- The old destination is removed only after a successful copy (the qubes executor used to delete it first).
- The container executor now replaces an existing destination instead of merging into it, as the qubes executor already does, and refuses absolute or escaping symlinks.

| Live Qubes OS 4.3.2 run | `main` (12fc331) | This PR |
|---|---|---|
| Fetch disposable of `evil-comp` also sends an `app-linux-img-converter/` entry with a git hook | accepted; on the next verified fetch the hook changes `qvm-convert-img` | `ExecutorError: Failed to copy-out: expected only 'evil-comp', got ['app-linux-img-converter', 'evil-comp']`; source stays clean |
| Normal copy-outs: a file over an older copy, a missing `-debuginfo` file skipped, a directory with an internal symlink over an older one, a sibling directory | all pass | same results |

The compromise is emulated: code in that disposable replaces its `qubesbuilder.FileCopyOut` service, which an attacker with root there can do. Tested on a nested Qubes OS 4.3.2 lab (qubes-core-dom0 4.3.53, Fedora 44 builder qube and disposable template, KSM on at L0, nothing timing-related), with rootless podman 4.9.3 for the container executor, and with `pytest`, `black -l80` and `mypy` (no new messages). Not tested: `WindowsQubesExecutor`, which inherits `QubesExecutor.copy_out()`, against a Windows disposable.

Full proof and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36f19444afacb1ed78b4ba587028726b7fda1f4f/proofs/QubesOS__qubes-builderv2__copy-out-isolation/README.md

<details>
<summary>Live Qubes OS 4.3.2: compromised fetch disposable, main vs this PR</summary>

```text
========== RUN 1: STOCK ==========
=== dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a; qubes-core-dom0-4.3.53-1.fc41.noarch; Sat Dec 12 07:50:21 PM UTC 2026
builder: qubes-utils-4.3.19-1.fc44.x86_64 git-core-2.56.1-1.fc44.x86_64
=== [stock] qubes-builderv2 main 12fc331 (stock); executors/qubes.py sha256=c5f283a83def60ec
[stock] step 1: real 'qb package fetch' of app-linux-img-converter (signed tag verified in a disposable)
    rc=0; Using executor qubes:disp6594; HEAD=a2a9324; status=''; non-sample hooks: ''
[stock] step 2: the fetch disposable of another component, evil-comp, is compromised (emulated: code there replaces its copy-out service); copy-out exactly as the fetch plugin does it, (/builder/evil-comp -> artifacts/sources)
    copy-out: completed without error
    artifacts/sources now: app-linux-img-converter evil-comp 
    non-sample hooks in app-linux-img-converter: 'reference-transaction '
[stock] step 3: real 'qb package fetch' of app-linux-img-converter again (update path; tag verified again)
    rc=0; source already fetched. Updating.; HEAD=a2a9324
    git status: ' M qvm-convert-img '
    tail of qvm-convert-img: echo POISONED-BY-evil-comp-FETCH-DISPOSABLE >&2
[stock] RESULT: app-linux-img-converter source POISONED after a successful verified fetch
leftover disposables created by builder: 0

========== RUN 2: FIXED ==========
=== dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a; qubes-core-dom0-4.3.53-1.fc41.noarch; Sat Dec 12 07:54:34 PM UTC 2026
builder: qubes-utils-4.3.19-1.fc44.x86_64 git-core-2.56.1-1.fc44.x86_64
=== [fixed] qubes-builderv2 main 12fc331 + 01-builderv2-copy-out.patch; executors/qubes.py sha256=d1b4fb6930951570
[fixed] step 1: real 'qb package fetch' of app-linux-img-converter (signed tag verified in a disposable)
    rc=0; Using executor qubes:disp2429; HEAD=a2a9324; status=''; non-sample hooks: ''
[fixed] step 2: the fetch disposable of another component, evil-comp, is compromised (emulated: code there replaces its copy-out service); copy-out exactly as the fetch plugin does it, (/builder/evil-comp -> artifacts/sources)
    copy-out: ExecutorError: Failed to copy-out: expected only 'evil-comp', got ['app-linux-img-converter', 'evil-comp']
    artifacts/sources now: app-linux-img-converter 
    non-sample hooks in app-linux-img-converter: ''
[fixed] step 3: real 'qb package fetch' of app-linux-img-converter again (update path; tag verified again)
    rc=0; source already fetched. Updating.; HEAD=a2a9324
    git status: ''
    tail of qvm-convert-img: 	/usr/lib/qubes/qimg-convert-client "$@"
[fixed] RESULT: app-linux-img-converter source clean
leftover disposables created by builder: 0
```

</details>

<details>
<summary>Live Qubes OS 4.3.2: normal copy-outs through LinuxQubesExecutor.run(), main vs this PR</summary>

```text
=== dom0 dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a; qubes-core-dom0-4.3.53-1.fc41.noarch; Sat Dec 12 08:16:12 PM UTC 2026
=== [stock] builder: qubes-utils-4.3.19-1.fc44.x86_64
python3-3.14.10-2.fc44.x86_64 qubes.py sha256=c5f283a83def60ec
[stock] single file replaced: NEW
[stock] missing -debuginfo file ignored: True
[stock] dir copied: sub/f=new sub/link -> f reads new
[stock] old dir replaced (stale.txt gone): True
[stock] sibling untouched: keep
[stock] leftover staging dirs: []
=== [fixed] builder: qubes-utils-4.3.19-1.fc44.x86_64
python3-3.14.10-2.fc44.x86_64 qubes.py sha256=d1b4fb6930951570
[fixed] single file replaced: NEW
[fixed] missing -debuginfo file ignored: True
[fixed] dir copied: sub/f=new sub/link -> f reads new
[fixed] old dir replaced (stale.txt gone): True
[fixed] sibling untouched: keep
[fixed] leftover staging dirs: []
leftover disposables created by builder: 0
```

</details>

<details>
<summary>Container executor (rootless podman 4.9.3), pytest, black, mypy</summary>

```text
podman: podman version 4.9.3

=== [before-stock] ===
  [escaping symlink] err=None sym_copied=True leaked_params={'secret_key': 'HOST_SECRET_VALUE'}
  [regression] internal_symlink_ok=True stale_file_removed=False single_file_ok=True

=== [after-fixed] ===
  [escaping symlink] err="Failed to copy-out: refusing absolute symlink '.qubesbuilder' -> '/tmp/tmpoeqr1is2/host_secret.yml'" sym_copied=False leaked_params=None
  [regression] internal_symlink_ok=True stale_file_removed=True single_file_ok=True
```

```text
$ python3 -m pytest -q tests/test_executors.py tests/test_functions.py tests/test_objects.py tests/test_scripts.py tests/test_log.py tests/test_plugins.py tests/test_self_upgrade.py
# qubesos-ci:latest, Python 3.15.2. The 11 failures on both trees are tests that need docker or qvm-* tools, which the container lacks.

## main 12fc331 + the new tests only
FAILED tests/test_executors.py::test_simple[container] - qubesbuilder.executo...
FAILED tests/test_executors.py::test_environment[container] - qubesbuilder.ex...
FAILED tests/test_executors.py::test_run_error[container] - AssertionError: a...
FAILED tests/test_executors.py::test_copy_in_error[container] - AssertionErro...
FAILED tests/test_executors.py::test_copy_out_error[container] - AssertionErr...
FAILED tests/test_executors.py::test_copy_out_error_ignored[container] - qube...
FAILED tests/test_executors.py::test_container_unknown_image - AssertionError...
FAILED tests/test_executors.py::test_container_clean_on_error - assert None
FAILED tests/test_executors.py::test_container_on_error_noclean - assert None
FAILED tests/test_executors.py::test_qubes_clean_on_error - FileNotFoundError...
FAILED tests/test_executors.py::test_qubes_on_error_noclean - FileNotFoundErr...
FAILED tests/test_executors.py::test_qubes_copy_out_rejects_extra_entries - F...
FAILED tests/test_executors.py::test_container_copy_out_rejects_escaping_symlinks
13 failed, 182 passed, 6 skipped, 13 warnings in 22.23s

## this PR
(same 11 environment failures as above)
11 failed, 184 passed, 6 skipped, 13 warnings in 22.37s

$ black -l80 --check qubesbuilder/executors tests/test_executors.py   # black 26.5.1
All done!
7 files would be left unchanged.

$ mypy qubesbuilder   # mypy 1.18.2, Fedora container
Found 15 errors in 11 files (checked 64 source files)   # identical output on main and on this PR, none in executors/
```

</details>

Written with AI assistance.
