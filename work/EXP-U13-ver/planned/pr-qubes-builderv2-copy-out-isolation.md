Title: executors: stage copy_out in a temporary directory and reject escaping symlinks [sec:mid]

A compromised fetch or build disposable qube for one component can inject files into sibling components on the builder qube during `QubesExecutor.copy_out()`. For example, a compromised fetch disposable can place a `.git/hooks/reference-transaction` hook inside a sibling component under `artifacts/sources/`, which then runs during the sibling component's next normal GPG-verified `qb package fetch` and modifies its working tree after tag verification.

`QubesExecutor.copy_out()` unpacks untrusted `qfile-agent` streams directly into shared parent directories such as `artifacts/sources/`, `artifacts/templates/rpm/`, and `artifacts/iso/`. `qfile-unpacker` prevents symlinks from escaping a top-level entry, but it allows the sender to stream multiple top-level directories into the destination directory and merges into existing directories on `EEXIST`. In `ContainerExecutor.copy_out()`, `podman cp` / `docker cp` also copies absolute and escaping symlinks intact onto the builder host (where `QubesComponent` later reads them) and merges into pre-existing destination directories instead of replacing them.

Both executors now unpack or copy into a fresh sibling `tempfile.TemporaryDirectory(dir=dst, prefix=".copy-out-")` first, verify that only `[source_path.name]` was produced, replace any pre-existing destination cleanly using `os.path.lexists()`, and move the single staged entry into place with `os.rename()`. `ContainerExecutor.copy_out()` also validates that no top-level, absolute, or escaping symlinks exist in the staged tree, matching `qfile-unpacker`'s symlink invariant while preserving legitimate internal relative symlinks.

Tested live on Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, Fedora 44 builder AppVM + disposable template, `qubes-utils-4.3.19-1.fc44`, `git-core-2.56.1-1.fc44`; KSM on in the nested lab, not timing-sensitive), with rootless `podman 4.9.3`, and with `pytest` in `qubesos-ci:latest` (Python 3.15.2, 227 passed). Before the fix, a compromised `evil-comp` fetch disposable planted `.git/hooks/reference-transaction` in `artifacts/sources/app-linux-img-converter` and poisoned `qvm-convert-img` during a subsequent GPG-verified `qb package fetch`; with the fix, `copy_out` raises `ExecutorError` and leaves `app-linux-img-converter` untouched across the fetch update. With rootless `podman`, an escaping `.qubesbuilder` symlink that previously read a host file is rejected, while internal relative symlinks, single-file copy-out, and stale-directory replacement work normally. `WindowsQubesExecutor` (which inherits `QubesExecutor.copy_out`) was not tested against a Windows disposable, and `mypy` was not installed in the container image. Full proof and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4ee9b74938a5602bba66d4808c3a0c68d728605b/proofs/QubesOS__qubes-builderv2__copy-out-isolation/README.md

<details>
<summary>Before and after: live Qubes OS 4.3.2 QubesExecutor trace (stock main 12fc331 vs patched)</summary>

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
<summary>Before and after: rootless podman 4.9.3 ContainerExecutor trace and qubesos-ci pytest (227 passed)</summary>

```text
podman: podman version 4.9.3

=== [before-stock] ===
  [escaping symlink] err=None sym_copied=True leaked_params={'secret_key': 'HOST_SECRET_VALUE'}
  [regression] internal_symlink_ok=True stale_file_removed=False single_file_ok=True

=== [after-fixed] ===
  [escaping symlink] err="Failed to copy-out: refusing absolute symlink '.qubesbuilder' -> '/tmp/tmpoeqr1is2/host_secret.yml'" sym_copied=False leaked_params=None
  [regression] internal_symlink_ok=True stale_file_removed=True single_file_ok=True

Python 3.15.2
227 passed, 6 skipped, 11 deselected, 13 warnings in 9.00s
```

</details>

Written with AI assistance.
