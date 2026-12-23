# Audit Summary: Q44-G-0116

- **Chunk:** `Q44-G-0116` (`r44`, class `G`, priority `G09 core-admin`)
- **Target:** `qubes-core-admin/qubes/storage/__init__.py:1-898` (898 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 61
- **clean:** 54
- **lead:** 1 (`Storage.resize`, corresponding to 2 distinct security leads in `FINDINGS.md`)
- **unreachable:** 6 (`Volume.__neq__`, `Storage.attach`, `Storage._is_already_attached`, `Storage.detach`, `Storage.unused_frontend`, `Storage.used_frontends`)
- **not-built:** 0

## Security Leads by Confidence (`FINDINGS.md`)

### High confidence (2)
1. **Q44-G-0116-01** (`qubes-core-admin/qubes/storage/__init__.py:714`, `Storage.resize`, `guest -> dom0`): Unsanitized guest `stderr` from `qubes.ResizeDisk` (`filter_esc=False`, only `%` stripped instead of `sanitize_stderr_for_log`) enables dom0 terminal escape/control-character injection (`qvm-volume resize`) and Admin API `0x32` NUL-delimiter framing corruption (`TypeError` crash in `qubesadmin`). Present in both `r44` and `r43`.
2. **Q44-G-0116-02** (`qubes-core-admin/qubes/storage/__init__.py:714`, `Storage.resize`, `guest -> dom0`): Unbounded memory buffering of guest `stdout` (unused, not redirected to `DEVNULL`) and `stderr` in `QubesVM.run_service_for_stdio` (`p.communicate()`) plus missing `asyncio.wait_for` timeout allows a compromised running qube whose volume is resized to OOM-kill dom0 `qubesd` (persistent DoS across all qubes) or indefinitely wedge `admin.vm.volume.Resize` and block `self.app.save()` (`qubes.xml` desync). Present in both `r44` and `r43`.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Non-Security Functional / Reliability Bugs Noted
- **`Storage._is_already_attached` and `Storage.detach` (`qubes/storage/__init__.py:659-682`, `r44` regression, unreachable in production):** Both use XPath `"//domain/devices/disk/source[@dev='/dev/$vid']"` where `$vid` inside single quotes is a literal string rather than variable substitution (so it never matches), and `Storage.detach` passes the `<source>` node (`disks[0]`) instead of `<disk>` to `libvirt_domain.detachDevice()`. Unreachable in `r44` because block attachment/detachment is handled by `qubes/ext/block.py`.
- **`Storage.set_revisions_to_keep` (`qubes/storage/__init__.py:830-833`):** Checks running `dispvms` when toggling snapshots (`-1`) on an `AppVM`, but does not check running `appvms` on a `TemplateVM` (dom0-only; not reachable from untrusted guests on existing TemplateVMs).
- **`Storage.clone_volume` (`qubes/storage/__init__.py:745`):** Calls `dst.import_volume(src_volume)` directly, bypassing `Storage.import_volume`'s `src_volume.is_running() and src_volume.snapshots_disabled` guard at line 930 (dom0-only).
- **`Volume.__neq__` (`qubes/storage/__init__.py:170-171`):** Misspelled Python 3 dunder (`__ne__`); harmless dead code because Python 3 derives `!=` from `__eq__`.
