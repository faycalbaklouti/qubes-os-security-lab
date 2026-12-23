# Summary - QF-Q43-D-0083 (`Q43-D-0083`)

- **Chunk:** `Q43-D-0083` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/vm/qubesvm.py:1224-2082` (859 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0083 LEDGER.tsv` -> `OK Q43-D-0083 rows=29`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 29 |
| `clean` | 21 |
| `lead` (ledger rows) | 8 (representing 2 distinct leads in `FINDINGS.md`) |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (2)
1. **`LEAD Q43-D-0083-01`** (`qubes-core-admin/qubes/vm/qubesvm.py:1934`; ledger rows: `QubesVM.run_service_for_stdio`, `QubesVM.run_for_stdio`, `QubesVM.suspend`, `QubesVM.resume`) — **New, affects both `r43` and `r44`.** `run_service_for_stdio` and `run_for_stdio` buffer unbounded `stdout`/`stderr` into dom0 `qubesd` RAM via `p.communicate()` and fail to kill/reap `qrexec-client` on `asyncio.wait_for` timeout, letting any untrusted guest, USBVM, AudioVM, or GuiVM OOM-kill dom0 `qubesd` (e.g., via `qubes.SuspendPre`/`SuspendPost`, `qubes.USBAttach`/`USBDetach`, `qubes.ResizeDisk`, `qubes.DetachPciDevice`, `qubes.WaitForNetworkUplink`) and leak orphan `qrexec-client` processes.
2. **`LEAD Q43-D-0083-02`** (`qubes-core-admin/qubes/vm/qubesvm.py:1698`; ledger rows: `QubesVM.shutdown`, `QubesVM.kill`, `QubesVM._domain_stopped_coro`, `QubesVM._ensure_shutdown_handled`) — **Missed backport in `r43` (fixed in `r44` by commit `c4116451`).** `QubesVM.shutdown(wait=True)` passes the shared cached `self.__waiter` unshielded to `asyncio.wait_for`, so any guest ignoring ACPI shutdown until `shutdown_timeout` cancels `self.__waiter`; `_domain_stopped_coro` and `_ensure_shutdown_handled` then raise `InvalidStateError` twice before `self.__waiter = None`, leaving `self.__waiter` permanently poisoned so every subsequent `kill()` and `shutdown(wait=True)` fails with `CancelledError` (and `_ensure_shutdown_handled` crashes `start()`/`remove_from_disk()`) until `qubesd` restarts.

### Medium Confidence (0)
- None.

### Low Confidence (0)
- None.
