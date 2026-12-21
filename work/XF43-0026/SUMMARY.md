# Summary — XF43-0026 (Chunk X43-0026)

Chunk: `X43-0026` | tree `r43` (Xen 4.19.6 + Qubes 4.3 patch queue rel 9) | `xen/arch/x86/include/asm/pv/domain.h:1-123`; `xen/arch/x86/include/asm/pv/shim.h:1-111`.

## Counts

| Metric | Count |
|---|---:|
| Functions | 19 |
| clean | 1 |
| lead | 0 |
| unreachable | 1 |
| not-built | 17 |

- `clean` (1): `get_pcid_bits` (`domain.h:46-55`, `built=yes`).
- `unreachable` (1): `get_initial_domain_id` (`shim.h:79-82`, `built=yes`, sole compiled caller is boot-time `__init create_dom0` at `xen/arch/x86/setup.c:922`).
- `not-built` (17): 7 inactive `!CONFIG_PV` stubs in `domain.h:91-106` (`CONFIG_PV=y` in `r43/xen/.config`) and 10 dead-code-eliminated `!CONFIG_PV_SHIM` stubs in `shim.h:43-78,83-97` (`CONFIG_XEN_GUEST` and `CONFIG_PV_SHIM` unset in `r43/xen/.config`, so `pv_shim` expands to `0`).

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0
- Total: 0

## Reachability note (`scope.tsv`)

- `xen/arch/x86/include/asm/pv/domain.h`: class `G` matches `get_pcid_bits()` (reached by PV64 stub domains via `make_cr3`, `write_ptbase`, and `toggle_guest_mode`); the other 7 functions are inactive `!CONFIG_PV` stubs.
- `xen/arch/x86/include/asm/pv/shim.h`: `scope.tsv` lists class `G`, which is inaccurate for Qubes `r43`. With `CONFIG_XEN_GUEST` / `CONFIG_PV_SHIM` unset, 10 functions are not built and the only built function (`get_initial_domain_id`) is called solely from `__init create_dom0` at boot. No untrusted domain reaches `shim.h`; its actual class is `BOOT`.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0026 LEDGER.tsv`: `OK X43-0026 rows=19` (exit 0).
- `LEDGER.times`: 19 sequential UTC timestamps (`2026-12-21T05:16:37Z` through `2026-12-21T05:20:09Z`), matching `LEDGER.tsv` function order.
- Proof folders for publication: none (source-only audit, 0 leads).

## Model record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF43-0026--/2026-12-21T05-11-02-201Z_01a29702-a339-79a0-8e78-82212b8b4490.jsonl`
- Source review (all 19 functions, caller tracing, `LEDGER.tsv` / `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Bug-class audit (classes a–l, XSA-293 history check, `CHECKLIST.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- `r44` / upstream comparison and `FINDINGS.md` / `SUMMARY.md`: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Refusal fallbacks triggered: none.
