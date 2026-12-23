# Audit Summary: Q44-G-0135

- **Chunk:** `Q44-G-0135` (`r44`, class `G`, `qubes-core-admin/qubes/vm/qubesvm.py:403-1224`, 822 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger check:** `OK Q44-G-0135 rows=10` (exit 0)

## Counts
- **Total functions:** 10
- **clean:** 10
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Non-Security Notes
- `QubesVM.stubdom_uuid` (`qubesvm.py:1120-1123`) does not check for `None` from `self.app.vmm.xs.read("", "/local/domain/{}/vm".format(stubdom_xid))` before passing it to `_vm_uuid_re.match(...)`. During HVM teardown (`libxl__domain_destroy` destroys the stubdom before the HVM domain) or if `self._stubdom_xid` stays stale, `stubdom_uuid` raises `TypeError`, aborting that single `admin.vm.property.Get`/`GetAll` RPC call in `qubesd` (`qubes/api/__init__.py:514`) without affecting `qubesd` or other qubes.
- Out-of-chunk related items already tracked in `history.tsv`: `string.printable` allowing `\x0b`/`\x0c` in `bootmode`/`kernelopts` (`qubes/__init__.py:438`, `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`) and incomplete cached `_id`/`_stubdom_xid` reset paths (`qubesvm.py:1479-1511, 1941-1981`, `AUDIT:upstream-delta-2026-12-14`).
