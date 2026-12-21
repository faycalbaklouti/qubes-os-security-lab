# Summary for Lane XF44-0316

- **Chunk:** `X44-0316` (`r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, initial class `BOOT`)
- **Files:** `xen/arch/x86/acpi/boot.c:1-765` (19 functions), `xen/arch/x86/acpi/lib.c:1-149` (5 functions), `xen/arch/x86/acpi/wakeup_prot.S:1-149` (2 functions)
- **Upstream freshness:** All three files in `r44` are byte-identical to newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47`).
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0316 LEDGER.tsv` -> `OK X44-0316 rows=26` (`LEDGER.times` has 26 timestamped entries)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 26 |
| `clean` | 0 |
| `lead` (`code-note`, dom0-only) | 1 |
| `unreachable` (19 boot `__init`, 6 runtime `D0` dom0/firmware-only) | 25 |
| `not-built` | 0 |
| Class changes (`BOOT -> D0`) | 7 |
| Class changes (`-> G`) | 0 |
| Security leads | 0 |
| `code-note` memory-safety leads | 1 |

## Leads Summary (`code-note`, dom0-only)

| Lead ID | Location | Type | Defect | Trigger (Qubes defaults) | Confidence | Summary |
|---|---|---|---|---|---|---|
| `X44-0316-01` | `xen/arch/x86/acpi/lib.c:94` | `code-note` | `medium` | `low` | `high` | `acpi_get_processor_id()` (and caller `do_vcpu_op(VCPUOP_get_physid)` at `xen/arch/x86/domain.c:1742`) reads `x86_cpu_to_apicid[NR_CPUS]` out of bounds when a PV dom0 booted with `dom0_max_vcpus > NR_CPUS` (up to `MAX_VIRT_CPUS = 8192` vs `NR_CPUS = 256`) queries a pinned vCPU with `v->vcpu_id >= NR_CPUS`. |

Non-memory-safety note recorded in `FINDINGS.md` and `LEDGER.tsv` (not filed as a lead): `arch_acpi_set_pdc_bits()` (`xen/arch/x86/acpi/lib.c:117-140`) invokes `on_selected_cpus(cpumask_of(cpu), get_mwait_ecx, &ecx, 1)` without holding `get_cpu_maps()`, which can deadlock dom0 against concurrent `XENPF_cpu_offline`/`XENPF_core_parking` (`continue_hypercall_on_cpu`), without memory corruption.

## Models Used (from session transcript)

- **Class check, source review, variant search, duplicate check, and deliverable generation:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript `2026-12-21T07-16-42-444Z_01a29775-b14c-7523-8a15-88e5361d96d1.jsonl`, zero refusal fallbacks).
- No public prose, upstream patches, or judge queue items were written or submitted (internal defensive source audit lane only).
