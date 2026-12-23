# Audit Summary: Q44-G-0077

- **Chunk:** `Q44-G-0077` (`r44`, class `G`, 214 lines)
- **Target file:** `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py:1-214`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger check:** `OK Q44-G-0077 rows=5` (`python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0077 LEDGER.tsv`, exit code `0`)

## Function Counts

- **Total functions:** 5
- **clean:** 0
- **lead:** 0
- **unreachable:** 5
- **not-built:** 0

## Leads Grouped by Confidence

- **High:** 0 (none)
- **Medium:** 0 (none)
- **Low:** 0 (none)

## Key Conclusions

1. All five functions in `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py` (`device_list_change`, `resolve_conflicts_and_attach`, `compare_device_cache`, `confirm_device_attachment`, `_do_confirm_device_attachment`) are unreachable under Qubes OS R4.3 and R4.4 defaults. `qubesusbproxy/core3ext.py:40-53` imports `qubes.ext.utils` from `qubes-core-admin` (`Requires: qubes-core-dom0 >= 4.3.50` in `rpm_spec/qubes-usb-proxy-dom0.spec.in:14`), falling back to `qubesusbproxy.utils` only on `ImportError`, and `qubesusbproxy/utils.py:29-30` itself requires `qubes.device_protocol` (and passes 2-arg `device_class(vm, port_id)` incompatible with 1-arg `USBDevice(port)` and omits `detach_attached_devices_on_shutdown`).
2. Full line-by-line review of all five functions and cross-comparison with the active twin `qubes-core-admin/qubes/ext/utils.py:1-263` (identical between `r43` and `r44`, as is `qubesusbproxy/utils.py`) identified no new cross-boundary security defects triggerable under Qubes OS defaults. The dead-code-only missing `device.backend_domain == vm` and `RemoteVM` checks at `qubesusbproxy/utils.py:80-91` are already fixed in `qubes-core-admin/qubes/ext/utils.py:85,95`.
