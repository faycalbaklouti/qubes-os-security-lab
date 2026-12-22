# XL-043 summary

## Outcome

- `X43-0112-01` (`xen/arch/x86/spec_ctrl.c:2280` in `r43`): **reproduced** — confirmed 3/3 independent boots on unmodified `xen43` release (`Xen 4.19.6` rel 9, `build_id` `0197736936f768bd466f80b4a49c0c845a8c27c2`, plus 1/1 on unmodified `xen43` debug `5ad638fc94337b900b63772a1e8d43bb559474b1`) on bare-metal Granite Rapids KVM host `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, real `BHI_CTRL=1` passed through via `libkvm_pass_bhi_ctrl.so`, KSM `0`). `xl dmesg` prints `BHI_DIS_S+` and omits `BHB-Seq`/`BHB-entry`, while QMP live memory reads show `default_xen_spec_ctrl=0x00000403`, CPU 0 `cpu_info->xen_spec_ctrl=0x00000003` (`BHI_DIS_S=0`), and CPUs 1–3 `0x00000403` (`BHI_DIS_S=1`). Confirmed 3/3 independent reboots with a read-only `rdmsrl(MSR_SPEC_CTRL)` diagnostic probe in `xen/common/kernel.c` (`spec_ctrl.c` untouched): every HVM64, PVH64, and PV64 guest entry on CPU 0 observes hardware `MSR_SPEC_CTRL = 0x00000003` (`BHI_DIS_S=0`) while CPUs 1–3 observe `0x00000403` (`BHI_DIS_S=1`). All normal-use pinned XTF guests passed (6/6 per unmodified boot, 12/12 per probe boot).
- `X43-0112-02` (`xen/arch/x86/spec_ctrl.c:2511` in `r43`): **blocked (hardware)** — requires Intel Cascade Lake / Cooper Lake hardware (`MDS_NO=1`, `TSX_CTRL=1`, `FB_CLEAR=1`, `TAA_NO=0`, usable `RTM=1`, `!RTM_ALWAYS_ABORT`, BIOS HT enabled, e.g. AWS `c5.metal`). `aws` lacks `FB_CLEAR` and `RTM`, `perf3bm`/`perf2bm` lack `TSX_CTRL` and `RTM`, `amd1bm` is AMD Zen 5, and `intlab` (`c5.metal`) is unreachable. Recorded `HARDWARE-NEEDED X43-0112-02` in `LAB.md`.
- `X43-0112-03` (`xen/arch/x86/spec_ctrl.c:1688` in `r43`): **blocked (hardware)** — requires bare-metal Intel 6th-gen Skylake client (`06-4e` or `06-5e`) running native Xen (no hypervisor CPUID bit) without `GDS_CTRL`/`GDS_NO`. No available host matches (`aws` is Granite Rapids with `GDS_NO=1` and virtualised kit VMs; `perf3bm`/`perf2bm` are Rocket Lake `0xa7` with `GDS_CTRL=1`; `amd1bm` is AMD Zen 5). Recorded `HARDWARE-NEEDED X43-0112-03` in `LAB.md`.
- Cleanup: all temporary VMs, overlay disks, sockets, and `/home/ubuntu/xl043-work` scratch files on `aws` were removed (`pgrep -af xl043` empty; `xenlab list` shows zero `XL-043` VMs). No fixes, public prose, pushes, posts, or Matrix messages were produced.

## Models used (from transcript `/srv/lanes/XL-043/out.jsonl`)

Every assistant step in this session ran on `ai-gateway/gemini/gemini-4-neon` (reasoning effort `xhigh`, configured in `lane.conf`; no refusal fallback occurred):

| Step | Model |
|---|---|
| Reading finder/verifier inputs (`XF43-0112/FINDINGS.md`, `XV-049/VERIFY.md`, `XV-049/VARIANTS.md`, `XV-044/VERIFY.md`) and `r43`/`r44` Xen source (`spec_ctrl.c`, `spec_ctrl.h`, `vmx/entry.S`, `tsx.c`, `current.h`, `kernel.c`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Checking host CPU/KVM/bare-metal hardware inventories (`aws`, `perf3bm`, `perf2bm`, `amd1bm`, `intlab` reachability) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing `X43-0112-01` test harness (`kvm_pass_bhi_ctrl.c`, `qmp_read_xen_spec_ctrl.py`, `run_one_unmod_bhi.sh`, `probe_kernel_rdmsr.py`, `xl043-bhi-probe`, `run_probe_bhi.sh`) and running live nested `xen43` verification (3 unmodified release boots, 1 unmodified debug boot, 3 probe reboots with HVM64/PVH64/PV64 guests) and cleanup | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing internal lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
