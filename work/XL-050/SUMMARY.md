# XL-050 summary

## Outcome

- `X44-0005-01` (`xen/arch/x86/domctl.c:255`, `domctl.c:685-785`, `xen/arch/x86/hvm/io.c:168-249`): **reproduced** 3/3 runs on unmodified `xen44 release` (`r44`, Xen `4.22.0`) and 3/3 runs on unmodified `xen43 release` (`r43`, Xen `4.19.6`), using an unprivileged PV64 XTF stub domain linked to an HVM64 XTF domain via `xc_domain_set_target` (`XSM_DM_PRIV`) and the unbound PCI I/O BAR of `0000:00:1f.3` (`0x0700-0x073f`).
- Every run reproduced all three live-testable parts of the lead:
  1. **Core revocation defect (`Case 1`):** After `xc_domain_ioport_permission(..., 0)` revoked `[0x0700, 0x073f]` from both the HVM64 domain and its PV64 stub domain (`xl debug-keys q` confirmed `I/O Ports { }` for both and the stub domain received `-1` (`-EPERM`) on `ioport_mapping`), the HVM64 domain still read fresh host values written by dom0 (`0x37`, `0xc4`, `0xc437`) and mutated host registers `0x0705`/`0x0706` (`0x6d`, `0xe2`) through the stale `g2m_ioport_list` entry.
  2. **Overlapping mapping survival (`Case 2`):** An overlapping entry (`0x8100 -> 0x0701, nr=0x3f`) added alongside `0x8000 -> 0x0700, nr=0x40` survived an exact-match `ioport_mapping(add=0)` of `0x8000 -> 0x0700` plus full `ioport_permission(allow=0)` revocation on both domains (`I/O Ports { }`), continuing to read `0x91` and write `0x2b` on host `0x0705` even while primary `0x8005` returned `0xff`.
  3. **Implicit `d->arch.ioport_caps` re-grant (`Case 3`):** After dom0 revoked only the HVM64 domain's `I/O Ports` (`libxl_pci.c:2099`), the PV64 stub domain's `ioport_mapping(add=1)` returned `0` and restored `I/O Ports { 700-73f }` on the HVM64 domain, which persisted even after dom0 revoked the stub domain (`libxl_pci.c:2190`), allowing post-detach `inb`/`outb` (`0x5e`/`0xa7`).
- The 4th sub-detail (`found == 1` rollback omission on `ioports_permit_access()` failure at `domctl.c:731-733, 752`) requires hypervisor heap OOM because `d->arch.ioport_caps` has no range limit; it was not triggered in the live lab and is noted as source-only.
- Normal-use checks passed on both trees: stock XTF `test-hvm64-example` and `test-pv64-example` returned `SUCCESS`, and `Case 0` passed 3/3 on `r44` and 3/3 on `r43` (unmapped `0xff`, mapped `0x42`/`0x99`/`0x9942`, exact-match unmap `0xff` with `outb` ignored).
- Cleanup: both throwaway `xenlab` VMs (`XL-050-r44` and `XL-050-r43`) were stopped and their overlays deleted (`logs/host/cleanup.log` confirms neither is running). Bare-metal Qubes OS 4.3.2 hosts (`perf3bm`, `amd1bm`) were queried read-only only (`logs/host/perf3bm_ref.log`, `logs/host/amd1bm_ref.log`). No fix code, public prose, pushes, posts, or Matrix messages were produced.

## Models used (from session transcript)

Every assistant turn in this lane ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`; no refusal fallback occurred):

| Step | Model |
|---|---|
| Reading verifier/finder inputs (`XV-001C/VERIFY.md`, `XF44-0005/FINDINGS.md`) and `r44`/`r43` source (`xen/arch/x86/domctl.c`, `xen/arch/x86/hvm/io.c`, `xen/common/domctl.c`, `tools/libs/light/libxl_pci.c`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing minimal XTF `pv64`/`hvm64` test (`scripts/xl050-ioport-revoke/`), dom0 `libxenctrl` helper (`scripts/ioport_ctl.c`), and test runner (`scripts/run_x44_0005_01.py`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Running live `xenlab` verification on `XL-050-r44` (normal-use + 3 runs) and `XL-050-r43` (normal-use + 3 runs), read-only bare-metal reference checks, and VM cleanup | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing internal lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
