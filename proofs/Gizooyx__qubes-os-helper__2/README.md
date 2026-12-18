# qubes-os-helper#2, earlier head `ddc2c72`: formula names and archive checks on bare-metal Qubes OS

When the user copies a folder or a Salt formula from a qube, the qube controls the archive and the names that dom0 receives. With the helper on `main`, a qube could list Salt's own directories as formulas, and its archive could create a FIFO in dom0. Head `ddc2c72` of the pull request listed only the valid formula and refused three crafted archives before extraction. It still copied a normal folder and a valid formula.

The runs used bare-metal Qubes OS 4.3.2. The helper functions were called directly in dom0 against a running Fedora 44 qube. The full output is in [`trace-before-stock.log`](trace-before-stock.log) and [`trace-after-pr2.log`](trace-after-pr2.log).

Pull request: [Gizooyx/qubes-os-helper#2](https://github.com/Gizooyx/qubes-os-helper/pull/2), for the issue [Gizooyx/qubes-os-helper#1](https://github.com/Gizooyx/qubes-os-helper/issues/1), both open on 18 December 2026. This record tests an earlier head, `ddc2c72`. The pull request now carries a revised fix with tests, at head `e297c88`, and it links the [third record](../Gizooyx__qubes-os-helper__2-r3/README.md) as its test.

## Result

| Case | `main` `53da352` | Head `ddc2c72` |
|---|---|---|
| Formula detection on four entries | returned all 4 | returned `['my-valid-formula']` only |
| Archive with a FIFO special file | FIFO extracted into dom0, `rc=0` | refused before `tar xzf`, `rc=1` |
| Archive with a crafted hard link | passed the `^l` check into `tar xzf` | refused before `tar xzf`, `rc=1` |
| Target name `..` | ran `tar czf` on `..`, `rc=0` | refused as an invalid target name, `rc=1` |
| Normal use: clean folder and valid Salt formula | extracted, `rc=0`, SHA-256 match | extracted, `rc=0`, identical SHA-256 |

The formula detection is `detect_formulas()`, run on `_grains`, `_modules`, `top.sls` and `my-valid-formula`. The target name case sets `remote_name='..'`. The crafted hard link is a `LNKTYPE` entry that points to `/etc/hostname`. It comes from a second check, run two hours after the main run. On `main` the archive reached `tar xzf`, which failed on the missing link target and exited 2. Test 3 of the main run used another hard-link archive, which both builds extracted (`rc=0`, `extracted_in_dom0=True`). The revised fix of the pull request refuses every hard link, as its [third record](../Gizooyx__qubes-os-helper__2-r3/README.md) shows.

The lines for `main`, from [`trace-before-stock.log`](trace-before-stock.log):

```text
[stock] TEST 1 detect_formulas over qvm-run -> names=['_grains', '_modules', 'my-valid-formula', 'top.sls'] err=None
[stock] TEST 2 FIFO archive extract -> rc=0 fifo_in_dom0=True stderr=''
[stock] TEST 3 hardlink archive extract -> rc=0 extracted_in_dom0=True stderr=''
[stock] TEST 4 remote_name='..' -> rc=0 stderr="tar: Removing leading `..' from member names\ntar: Removing leading `../' from member names\ntar: ../.ssh/agent/s.nXF3ul0Drh.agent.62pPDAQcxi: socket ignored\ntar: Removing leading `../' from hard link targets"
[stock] REGRESSION clean folder extract -> rc=0 exists=True sha256=a3aa32346802016d94e072d8d83a9c55b315e8f59b4e9bba21f0f46391b421a5
[stock] REGRESSION valid formula extract -> rc=0 init_sls=True
[...]
=== Gizooyx/qubes-os-helper#2 Live Hardlink (LNKTYPE) Archive Check ===
Date (UTC): 2026-12-12T11:19:11Z | Kernel: 6.18.64-1.qubes.fc41.x86_64 | Xen: 4.19.6
[stock] crafted LNKTYPE hardlink archive -> rc=2 stderr="tar: Removing leading `/' from hard link targets\ntar: Removing leading `/' from hard link targets\ntar: hl_dir/dom0_hostname_hardlink: Cannot hard link to ‘etc/hostname’: No such file or directory\ntar: Exiting with failure status due to previous errors"
```

The lines for head `ddc2c72`, from [`trace-after-pr2.log`](trace-after-pr2.log):

```text
[patched] TEST 1 detect_formulas over qvm-run -> names=['my-valid-formula'] err=None
[patched] TEST 2 FIFO archive extract -> rc=1 fifo_in_dom0=False stderr='[!] Refusing to extract: archive from test-helper contains a symlink, link, or special file (CVE-2025-45582)'
[patched] TEST 3 hardlink archive extract -> rc=0 extracted_in_dom0=True stderr=''
[patched] TEST 4 remote_name='..' -> rc=1 stderr='[!] Refusing to extract: invalid target name'
[patched] REGRESSION clean folder extract -> rc=0 exists=True sha256=a3aa32346802016d94e072d8d83a9c55b315e8f59b4e9bba21f0f46391b421a5
[patched] REGRESSION valid formula extract -> rc=0 init_sls=True
[...]
=== Gizooyx/qubes-os-helper#2 Live Hardlink (LNKTYPE) Archive Check ===
Date (UTC): 2026-12-12T11:19:11Z | Kernel: 6.18.64-1.qubes.fc41.x86_64 | Xen: 4.19.6
[patched] crafted LNKTYPE hardlink archive -> rc=1 stderr="tar: Removing leading `/' from hard link targets\n[!] Refusing to extract: archive from test-hlp contains a symlink, link, or special file (CVE-2025-45582)"
```

## Environment

- Bare-metal Qubes OS 4.3.2 dom0 with `xen_version: 4.19.6` and kernel `6.18.64-1.qubes.fc41.x86_64`. KSM was off in dom0, and nothing here is a timing figure.
- The source qube was a throwaway `fedora-44-xfce` AppVM with `netvm=""`, removed after the test.
- The full commits are `ddc2c72b49029fa0d15bf046dc3d1365103b48a4` for the head and `53da352311b1644cb6a540229494e5bfd26d3c6c` for the base.

The dom0 packages, from the log header:

```text
qubes-core-dom0-4.3.53-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
python3-pyqt6-6.8.1-1.fc41.x86_64
tar-1.35-4.fc41.x86_64
```

## Not covered

- Interactive PyQt6 button clicks through X11. The test called both changed functions directly in dom0: `detect_formulas()` and `build_safe_remote_tar_extract_script()` in `qubes_helper/core.py`.

## Files

- [`trace-before-stock.log`](trace-before-stock.log): the run with `main`, then the crafted hard-link check.
- [`trace-after-pr2.log`](trace-after-pr2.log): the same for head `ddc2c72`.
- [`traces.md`](traces.md): the same output in folded blocks.
- Two more logs in [this folder](./): both runs in one log, and the crafted hard-link check alone.
- [`tested-paragraph.md`](tested-paragraph.md): the summary of this run written for the pull request.

<!-- models: Gizooyx/qubes-os-helper#1 -->
## Models used for each step of Gizooyx/qubes-os-helper#1

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (L8 live run; RESUBMIT-V3-Gizooyx-qubes-os-helper live run of 16 Dec) |
| review | Claude Opus 5.5 (CJ-TR2d) |
| text | Claude Opus 5.5 (prose_writer.py, this lane) |
<!-- /models: Gizooyx/qubes-os-helper#1 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
