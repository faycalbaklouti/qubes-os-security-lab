# Summary: XF44-0048 (Chunk X44-0048)

- **Chunk:** `X44-0048` (`r44`, class `G`, `xen/arch/x86/hvm/svm/svm.c:2499-3074`, 576 lines)
- **Ledger gate:** `OK X44-0048 rows=1`

## Function Counts

| Category | Count |
|---|---:|
| Functions | 1 |
| clean | 0 |
| lead | 1 |
| unreachable | 0 |
| not-built | 0 |

## Leads by Confidence

### High defect / Low trigger under Qubes defaults (2 leads)

1. **`X44-0048-01` (`xen/arch/x86/hvm/svm/svm.c:2563`)** — Unchecked NULL dereference of `nv->nv_vvmcx` (`ns_vmcb->exitinfo1`) after L2 `VMEXIT_VMLOAD`/`VMEXIT_VMSAVE` (`svm.c:2951-2956`) calls `nestedsvm_vmcb_map(v, regs->rax)` on an unmapped/read-only GPA and unmaps `nv->nv_vvmcx` while leaving `nv_guestmode == 1`, causing a Xen host crash (or silent virtual VMCB retargeting on a valid writable GPA). Unfixed in `r44`, `r43`, and upstream `dev-qubes` (`119f9b8f47`). Requires `nested_hvm` (`XEN_DOMCTL_CDF_nested_virt` + `cpuid.extd.svm`), off by default in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml`, `libxl_create.c:437`).
2. **`X44-0048-02` (`xen/arch/x86/hvm/svm/svm.c:2565`)** — L2 `VMEXIT_RDPRU` (`142`, unconditionally intercepted via `vmcb.c:67` -> `nestedsvm.c:396-397`) and `VMEXIT_EXCEPTION_CP` (`85`) forwarded from `svm_vmexit_handler()` to `nestedsvm_check_intercepts()` -> `nsvm_vmcb_guest_intercepts_exitcode()` hit `default: BUG();` at `nestedsvm.c:904`, crashing the Xen host in `r44` (4.22.0) and `r43` (4.19.6-9). Partially fixed post-4.22 in upstream `dev-qubes` commit `d1a5335baaa1` (`BUG()` -> `domain_crash(v->domain)`). Requires `nested_hvm`, off by default in Qubes OS.

Non-nested Qubes default execution paths in `svm_vmexit_handler()` (HVM/PVH guests, driver domains, HAP/NPT, `VMEXIT_BUS_LOCK`, `VMEXIT_IOIO`, `VMEXIT_MSR`, `VMEXIT_CR*`, `VMEXIT_DR*`, `VMEXIT_CPUID`, `VMEXIT_VMMCALL`, `VMEXIT_TASK_SWITCH`, `VMEXIT_XSETBV`, `VMEXIT_ICEBP`, `VMEXIT_EXCEPTION_DB/AC/MC`, `VMEXIT_NPF`, `VMEXIT_IRET`, `VMEXIT_PAUSE`) had no security leads.

## Model Record (from session transcript)

- **Source reading, caller/callee tracing, bug-class checklist, duplicate/upstream/`r43`/variant checks, ledger, and report authoring:** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
- **Note:** Source review only; no fix code, upstream prose, or public posts were authored.
