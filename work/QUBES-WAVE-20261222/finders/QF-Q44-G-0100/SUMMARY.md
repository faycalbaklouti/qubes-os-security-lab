# Summary: Q44-G-0100

- **Chunk**: `Q44-G-0100` (`r44`, class `G`, `qubes-core-admin/qubes/utils.py:1-619`, 619 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (thinking: `xhigh`)

## Function Counts
- **Total functions**: `28`
- **clean**: `27`
- **lead**: `1`
- **unreachable**: `0`
- **not-built**: `0`

## Leads Grouped by Confidence

### High (0)
- None.

### Medium (1)
- `LEAD Q44-G-0100-01` (`qubes-core-admin/qubes/utils.py:604`, `async_shield`): `async_shield` suppresses `asyncio.CancelledError`, catches `asyncio.InvalidStateError`, and returns `None` immediately without awaiting the shielded task. In `QubesVM.start()` (`qubes-core-admin/qubes/vm/qubesvm.py:1676,1683,1728,1735`), this detaches `storage.stop()`/`kill()`/`notify_failed_startup()` while releasing `startup_lock` prematurely, and on `qubesvm.py:1735` interacts with `kill() -> cancel_start()` to self-cancel `start()` and skip `libvirt_domain.destroy()` on non-`QubesVMError` post-resume failures. Not present in `r43`; root bug in `qubes/utils.py` was left unfixed by prior `qubesvm.py`-only tracker work (`P6-3`).

### Low (0)
- None.
