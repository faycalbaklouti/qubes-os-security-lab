# XL-042 summary

## Outcome

- `X44-0343-01`: **reproduced** — confirmed 3/3 times on unmodified `xen44` (`Xen 4.22.0` release, plus `xen44` debug and unmodified `xen43` `Xen 4.19.6` release) via QMP live memory reads (`default_xen_spec_ctrl=0x00000403`, CPU 0 `cpu_info->xen_spec_ctrl=0x00000003`, CPUs 1–3 `0x00000403`), and confirmed 3/3 times via direct live hardware `rdmsrl(MSR_SPEC_CTRL)` right after HVM64, PVH64, and PV64 guest entries (`0x00000003` on CPU 0 vs `0x00000403` on CPUs 1–3, `spec_ctrl.c` untouched). Normal-use HVM64, PVH64, and PV64 XTF tests passed on every boot.
- `X44-0343-02`: **blocked (hardware)** — requires an Intel TAA-vulnerable CPU with usable TSX/RTM, `MDS_NO`, `TSX_CTRL`, `FB_CLEAR`, `!TAA_NO`, `!RTM_ALWAYS_ABORT`, and BIOS HT enabled (e.g. Cascade Lake / Cooper Lake); verified absent on `aws` (Granite Rapids `06-ad-01` KVM rejects `hle`, `rtm`, `tsx-ctrl`, `fb-clear`), `perf3bm`/`perf2bm` (Rocket Lake `06-a7-01`), and `amd1bm` (AMD Zen 5). Recorded `HARDWARE-NEEDED X44-0343-02` in `LAB.md`.
- `X44-0343-03`: **blocked (hardware)** — requires a bare-metal Intel 6th-gen Core / Xeon E3 v5 Skylake client host (`06-4e` or `06-5e`) with AVX/AVX2 and pre-GDS microcode lacking `GDS_CTRL` and `GDS_NO`; verified absent on all available hosts (`aws` is virtualised Granite Rapids with `GDS_NO`, `perf3bm`/`perf2bm` are Rocket Lake `0xa7` with `GDS_CTRL`, `amd1bm` is AMD Zen 5). Recorded `HARDWARE-NEEDED X44-0343-03` in `LAB.md`.
- Cleanup: all temporary nested VMs, qcow2 overlays, and `/srv/e2e/XL-042` scratch artifacts on `aws` were stopped and removed (`xenlab list` and `ps` verified zero running `XL-042` VMs). No fixes, public prose, pushes, posts, or Matrix messages were produced.

## Models used (from transcript `/srv/lanes/XL-042/out.jsonl`)

Every assistant step in this lane ran on `ai-gateway/gemini/gemini-4-neon` (reasoning effort `xhigh`, configured in `lane.conf`; no refusal fallback occurred):

| Step | Model |
|---|---|
| Reading finder/verifier inputs (`XV-044`, `XF44-0343`, `XV-049`) and `r43`/`r44` Xen source (`spec_ctrl.c`, `spec_ctrl.h`, `spec_ctrl_asm.h`, `entry.S`, `setup.c`, `tsx.c`, `cpu-policy.c`, `kernel.c`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Checking lab host CPU/KVM/bare-metal hardware inventories (`aws`, `perf3bm`, `perf2bm`, `amd1bm`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing test harness and diagnostic probe (`kvm_pass_bhi_ctrl.c`, `qmp_read_xen_spec_ctrl.py`, `get_xen_syms.py`, `probe_rdmsr_spec_ctrl.patch`, XTF `xl042-bhi-probe`, runner scripts) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Running live nested Xen verification (`unmod-xen44-rel-1..3`, `unmod-xen44-dbg-1`, `unmod-xen43-rel-1`, `probe-xen44-rel-run1..3`) and cleanup | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing internal lane notes (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
