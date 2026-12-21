# Summary — XF43-0021 (Chunk `X43-0021`)

- Chunk: `X43-0021` (`r43`, class `G`, `xen/arch/x86/hvm/svm/svmdebug.c:1-179`, 179 lines)
- Scope note check: `scope.tsv` labels the file class `G` with nested virtualization off by default. Code verification confirms that `svm_vmcb_dump` and `svm_dump_sel` are guest-reachable on AMD hosts only via `VMEXIT_INVALID` in `svm_vmexit_handler` (`svm.c:2649`, immediately followed by `domain_crash(v->domain)`) plus the dom0-only `'v'` debug keyhandler (`vmcb.c:248`), whereas `svm_vmcb_isvalid` is called exclusively by `nsvm_vmcb_prepare4vmrun` (`nestedsvm.c:653, 660`) and is unreachable under Qubes OS defaults because `XEN_DOMCTL_CDF_nested_virt` is disabled (`libxl_create.c:529`, `qubes-core-admin/templates/libvirt/xen.xml:25-27`, `nestedsvm.c:1451`, `hvm.c:953`, `hvm.c:4203-4208`).
- Upstream / `r44` note: upstream commit `0a55f32a2c5d` (*"x86/svm: Drop svmdebug.c"*) moved all three functions into `xen/arch/x86/hvm/svm/vmcb.c` (`r44` lines 240-397) with no functional change. `XSA-196` (`920edccd41db`) only added the 4-line `event_inj` diagnostic `printk` in `svm_vmcb_dump` (lines 46-49).

## Counts

- functions: 3
- clean: 2 (`svm_dump_sel`, `svm_vmcb_dump`)
- lead: 0
- unreachable: 1 (`svm_vmcb_isvalid`)
- not-built: 0

## Leads by confidence

- None (0 leads).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0021 LEDGER.tsv`: `OK X43-0021 rows=3`
- Proof folders for publish: none (source review only, 0 leads).

## Model record

- Source review, caller/reachability tracing, 12-class checklist, duplicate/history/`r44` comparison, and ledger verification: `ai-gateway/gemini/gemini-4-neon` (`xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
