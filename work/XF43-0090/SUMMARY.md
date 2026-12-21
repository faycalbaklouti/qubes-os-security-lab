# Summary for XF43-0090 (`X43-0090`)

- Chunk: `X43-0090` | tree `r43` | class `D0` | `xen/common/efi/runtime.c:1-701` (701 lines, 12 functions)
- Also checked `xen/common/efi/compat.c` (`efi_compat_get_info`, `efi_compat_runtime_call`), `xen/arch/x86/platform_hypercall.c`, `xen/include/xsm/dummy.h`, `xen/common/efi/efi.h`, `xen/common/efi/boot.c`, `xen/arch/x86/efi/efi-boot.h`, `xen/arch/x86/efi/runtime.h`, `xen/arch/x86/time.c`, `xen/arch/x86/shutdown.c`, `xen/arch/x86/i387.c`, `xen/arch/x86/flushtlb.c`, `xen/common/xmalloc_tlsf.c`, `xen/common/page_alloc.c`, `r44` diff, and upstream `dev-qubes` git history.

## Counts

- Functions reviewed: 12
- `clean`: 0
- `lead`: 0 (0 security, 0 `code-note`)
- `unreachable`: 12 (all 12 compiled `built=yes`; dom0-only, boot-only, host-reboot-only, or compiled-in dead code)
- `not-built`: 0
- Class changes: 0 (all 12 functions remain `D0`)

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0090 LEDGER.tsv`: `OK X43-0090 rows=12` (exit 0), re-verified on the copy uploaded to `aws:/srv/qubes-lab/runs/completion-20261212/XF43-0090/`.

## Model Record (from session transcript)

- Source review, caller & class verification, bug-class pass (`a`-`l`), XSA/upstream duplicate checks, ledger/report authoring, and ledger verification: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
