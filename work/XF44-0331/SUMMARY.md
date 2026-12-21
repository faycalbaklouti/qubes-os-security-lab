# Summary — XF44-0331 (`X44-0331`, `r44`)

- **Chunk:** `X44-0331` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | initial class `BOOT` | 459 lines | 17 functions across `xen/arch/x86/genapic/{bigsmp.c,default.c,delivery.c,probe.c,x2apic.c}`
- **Counts:**
  - Total functions: `17`
  - `clean`: `4` (`cpu_mask_to_apicid`, `send_IPI_self_x2apic`, `send_IPI_mask_x2apic_phys`, `send_IPI_mask_x2apic_cluster`)
  - `lead`: `0`
  - `unreachable`: `13` (8 `BOOT`, 5 `D0`)
  - `not-built`: `0`
- **Class changes:** `9` total (`4` `BOOT -> G`, `5` `BOOT -> D0`, `8` remain `BOOT`; details in `CLASS.md`).
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0331 LEDGER.tsv` -> `OK X44-0331 rows=17` (exit 0).
- **XSA & upstream check:** `xsa-history.tsv` has no XSAs for `xen/arch/x86/genapic/*`. Upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`) differs from `r44` only in `x2apic.c:update_clusterinfo()` due to commit `b0597289eb` (`x86: always park offline CPUs`).
- **Model record (from session transcript):**
  - Source review, class check, caller tracing, bug-class audit, ledger & deliverables: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant turns in this session, no refusal fallback triggered).
