# End-to-End Proof: Gizooyx/qubes-os-helper#2

PR head tested: `ddc2c72b49029fa0d15bf046dc3d1365103b48a4` (base: `53da352311b1644cb6a540229494e5bfd26d3c6c`)

## Environment

- Host: bare-metal Qubes OS 4.3.2 dom0 (`xen_version: 4.19.6`, `6.18.64-1.qubes.fc41.x86_64`, KSM off in dom0)
- Packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `python3-qubesadmin-4.3.36-1.fc41.noarch`, `python3-pyqt6-6.8.1-1.fc41.x86_64`, `tar-1.35-4.fc41.x86_64`
- Untrusted source qube: throwaway `fedora-44-xfce` AppVM (`netvm=""`, removed after test)

## Results

| Scenario | Stock (`53da352`) | PR #2 (`ddc2c72`) |
|---|---|---|
| `detect_formulas()` with `_grains`, `_modules`, `top.sls`, `my-valid-formula` | Returned all 4 entries | Returned `['my-valid-formula']` only |
| Archive containing a FIFO special file | Extracted FIFO into dom0 (`rc=0`) | Rejected before `tar xzf` (`rc=1`) |
| Archive containing a crafted `LNKTYPE` hardlink to `/etc/hostname` | Passed `^l` check into `tar xzf` | Rejected before `tar xzf` (`rc=1`) |
| `remote_name='..'` | Ran `tar czf` on `..` (`rc=0`) | Rejected as invalid target name (`rc=1`) |
| Regression: clean folder + valid Salt formula extraction | Extracted (`rc=0`, SHA-256 match) | Extracted (`rc=0`, identical SHA-256) |

## Scope Not Covered

Interactive PyQt6 button clicks were not driven through X11 because the PR modifies only `detect_formulas()` and `build_safe_remote_tar_extract_script()` in `qubes_helper/core.py`, which were invoked directly in dom0 against a live qube.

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
