# Audit Summary: Q43-D-0064

- **Chunk:** `Q43-D-0064` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/storage/__init__.py:1-900` (900 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Ledger Counts
- **Total functions:** 62
- **clean:** 60
- **lead:** 1 (`Storage.resize`, carrying 2 distinct leads in `FINDINGS.md`)
- **unreachable:** 1 (`Volume.__neq__`, misspelled dunder for `__ne__` with zero callers)
- **not-built:** 0

## Leads Grouped by Confidence
### High (2)
1. **LEAD Q43-D-0064-01** (`qubes-core-admin/qubes/storage/__init__.py:709`, `Storage.resize`): Unsanitized `qubes.ResizeDisk` stderr from a running compromised guest (no `filter_esc=True`, no `sanitize_stderr_for_log`) injects raw terminal escape sequences (`\x1b` CSI/OSC/DCS) into dom0 `StoragePoolException` output/logs and raw NUL bytes (`\x00`) that corrupt the NUL-delimited `0x32` Admin API exception framing in `QubesDaemonProtocol.send_exception`. Also present in `r44`.
2. **LEAD Q43-D-0064-02** (`qubes-core-admin/qubes/storage/__init__.py:709`, `Storage.resize`): Unbounded `stdout`/`stderr` pipe buffering in `QubesVM.run_service_for_stdio("qubes.ResizeDisk", ...)` (missing `stdout=subprocess.DEVNULL`, stderr cap, and `asyncio.wait_for` timeout) lets a compromised running guest OOM-kill dom0 `qubesd` during online disk resize or stall `admin.vm.volume.Resize` indefinitely before `qubes.xml` is saved. Also present in `r44`, with sibling unbounded `run_service_for_stdio` callers in `qubes/ext/pci.py:506`, `qubes/vm/qubesvm.py:1745,1799`, and `qubes/vm/mix/net.py:395`.

### Medium (0)
- None.

### Low (0)
- None.

## Notable Non-Security / Dead-Code Observations
- `Volume.__neq__` (`__init__.py:170-171`): unreachable typo for `__ne__`.
- `Storage.unused_frontend` (`__init__.py:871-876`): calls `list.difference()` on `AVAILABLE_FRONTENDS` in `r43` (fixed in `r44`); legacy dead path with no production callers.
- `Storage.kernels_dir` (`__init__.py:679-694`): `_setter_kernel` (`qubesvm.py:77`) blocks `/` but permits `..`; consumers only read root-owned dom0 files under `/var/lib/qubes/`, so no cross-boundary security impact was found.
