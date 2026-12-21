# Summary — XF44-0087 (Chunk X44-0087)

- **Chunk:** `X44-0087` | tree `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, rel 1) | class `G` | `xen/arch/x86/pv/emul-priv-op.c:1-1487`
- **Reachability check:** `scope.tsv` class `G` verified accurate. Every HVM qube under Qubes OS defaults (`sys-net`, `sys-usb`, user HVM qubes) runs a PV64 Linux stub domain (`CONFIG_XEN_PV=y`) that directly reaches `pv_emulate_privileged_op()` and `pv_emulate_sw_interrupt()` via `#GP`.
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0087 LEDGER.tsv` -> `OK X44-0087 rows=27` (exit 0).

## Counts

| Metric | Count |
|---|---:|
| Functions | 27 |
| Clean | 23 |
| Lead | 4 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by Confidence

### High defect / High trigger under Qubes defaults
- **X44-0087-01** (`xen/arch/x86/pv/emul-priv-op.c:1445`, `pv_emulate_sw_interrupt`): Leaves `ctxt.ctxt.cpu_policy == NULL` and `ctxt.ctxt.addr_size == 0` before `x86_decode_insn()`. A single-vCPU PV64 stub domain kernel executing `INT $N` at `RIP >= 4 GiB` with `LOCK MOV %cr0, %eax` at `(uint32_t)RIP` deterministically dereferences `NULL` at `decode.c:783`, panicking the Xen host (even in release builds). Matches **XSA-551 / CVE-2026-142568**, which is **not applied** in either Qubes `r44` (`4.22.0-1`), Qubes `r43` (`4.19.6-9`), or `QubesOS/xen` `dev-qubes` (`119f9b8f47`).

### High defect / Low trigger under Qubes defaults
- **X44-0087-02** (`xen/arch/x86/pv/emul-priv-op.c:555`, `read_segment`): Reads `MSR_GS_BASE` via `read_gs_base()` without checking `opt_fred`. Missed by commit `9ea7d7f939` ("x86/pv: Adjust GS handling for FRED mode"); unfixed upstream in `dev-qubes` (`119f9b8f47`), not present in `r43` (no FRED). Under FRED (`opt_fred == 1`, default on FRED-capable AMD CPUs), `gs: outs` uses the guest's inactive GS base (`gs_base_user` in kernel mode; `gs_base_kernel` in user mode, leaking `gs_base_kernel` in `#PF` CR2 if Ring 3 has I/O port access; intra-guest impact only).

### Medium defect / Medium trigger under Qubes defaults
- **X44-0087-03** (`xen/arch/x86/pv/emul-priv-op.c:197`, `guest_io_okay`): Computes `#PF` CR2 as `(unsigned long)addr + bytes - rc` when `__copy_from_guest_pv(&mask, addr, 2)` fails, using I/O width `bytes` (`1`, `2`, `4`) instead of copy width `2`. Injects wrong CR2 into the calling guest on 1-byte and 4-byte I/O bitmap faults (no hypervisor or cross-domain impact). Present in `r43`, `r44`, and `dev-qubes` (`119f9b8f47`).

### Low defect / Low trigger under Qubes defaults
- **X44-0087-04** (`xen/arch/x86/pv/emul-priv-op.c:766`, `read_cr`): Indexes `curr->arch.pv.ctrlreg[reg]` without `array_access_nospec()`, unlike `hvm_mov_from_cr()` (`hvm.c:2237`, commit `f178a00c3017`). PV sibling of `X44-0032-02`; present in `r43`, `r44`, and `dev-qubes` (`119f9b8f47`). Speculative out-of-bounds indices (`reg <= 23`) remain within the calling vCPU's own guest-visible `struct pv_vcpu` fields.

## Model Record (from session transcript)

- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
- **Per-step breakdown:** Source reading and function ledger (`LEDGER.tsv`), bug-class checklist pass (`CHECKLIST.md`), lead analysis and duplicate/`r43`/variant checks (`FINDINGS.md`), and summary (`SUMMARY.md`) — all performed by `ai-gateway/gemini/gemini-4-neon` (defensive source audit only; no patches, lab tests, or public prose written).
