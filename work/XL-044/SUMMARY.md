# XL-044 summary

## Outcome

- `V-001C-03` (`xen/common/domctl.c:421`, `XEN_DOMCTL_iomem_permission(allow=0)` leaving `p2m_mmio_direct` mappings created by `XEN_DOMCTL_memory_mapping` intact): **reproduced** across 3/3 independent fresh boots of unmodified `xen44` release (`Xen 4.22.0`, `dom0_boot_id`s `6a87fdd1-1400-4bdb-9946-170e1dec4f8d`, `b689d9de-11bc-4769-80a4-9b96b18590e6`, `ee3017a8-2fda-47db-ab7c-b7b89d8802f0`), 1/1 fresh boot of `xen44` debug (`debug=y`, `5054808b-577f-4cd3-892a-f5db1fc44d56`), and 1/1 fresh boot of unmodified `xen43` release (`Xen 4.19.6`, `72c7a279-aa4e-46dd-9c5a-e9af705920be`) on `aws` (`ksm/run = 0`, QEMU `mem-merge=off`, nested dom0 `ksm/run = 0`).
- Verified every part of the verifier's prediction in `R/XV-001C/VARIANTS.md`:
  1. After `xl pci-detach`, `xl debug-keys q` confirms `d->iomem_caps` (`I/O Memory`) changes from `{ fea00-feaff }` to `{ }`, while `xl dmesg` shows `memory_map:add` with no matching `memory_map:remove` when `XEN_DOMCTL_memory_mapping(add=0)` is skipped.
  2. Reading old BAR0 (`0xfea00000`) from the detached HVM domain returns the live `edu` device registers (`id=0x010000ed`, `live=0xedcba987`) instead of `0xffffffff` (whereas the normal-use `xl pci-detach` control on the same boot logs `memory_map:remove` and returns `0xffffffff`).
  3. A PV64 stubdomain (`XSM_DM_PRIV` via `xc_domain_set_target`, with its `iomem_caps` revoked as `libxl` does on detach) calling `XEN_DOMCTL_memory_mapping(add=0)` afterwards fails with `-1` (`-EPERM`) on both `xen44` and `xen43` (and on `xen43`, even `dom0` calling `add=0` fails with `-EPERM` while `d->iomem_caps` is empty because `r43` `domctl.c:454` checks `!iomem_access_permitted(d, ...)` on remove as well).
  4. Reattaching `0000:00:05.0` to a second HVM domain lets the first (detached) HVM domain read and overwrite the second domain's live MMIO registers (`0xa5a5edcb` -> `0xf4523f21`). The same cross-domain MMIO access also reproduces with unmodified stock `qemu-system-i386` (no `LD_PRELOAD`) under `xl pci-detach -f` when the first HVM domain ignores ACPI hot-unplug (`0xccbbaa99` -> `0x88776655`).
  5. Normal-use checks (`Case 1` normal `xl pci-detach` control plus XTF `test-hvm64-example` and `test-pv64-example`) passed (`SUCCESS`) on every boot.
- Cleanup and scope compliance: no fix code, public prose, `proof-for-publish`, or `JUDGE-QUEUE` items were written; no pushes, posts, comments, mails, or Matrix messages were sent; all temporary QEMU processes, qcow2 overlays, and `/tmp/xl044-*` directories on `aws` and local scratch under `/srv/lanes/XL-044/work` were removed.

## Models used (verified from `/srv/lanes/XL-044/out.jsonl` and session transcript)

`ai-gateway/gemini/gemini-4-neon` (`xhigh`) ran the initial investigation and exploratory prototype until an automated provider stop on turn 11 triggered a model fallback to `ai-gateway/gemini/gemini-4-carbon`, which completed the test suite, multi-boot runs, cleanup, and lane deliverables:

| Step | Model |
|---|---|
| Reading `R/XV-001C/VARIANTS.md`, `VERIFY.md`, `xenlab/README.md`, `xenwave/README.md`, and `r44`/`r43` source (`xen/common/domctl.c`, `iocap.h`, `libxl_pci.c`, `pci.c`, `p2m.c`, `dummy.h`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Checking `aws` lab capacity, QEMU VT-d/`edu` capabilities, and read-only bare-metal Qubes host inventory (`perf3bm`, `perf2bm`, `amd1bm`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Prototyping `scripts/vm.sh`, `xtf-xl044-iomem` HVM64 MMIO harness, `skip_unmap.c`, `ctl.c`, and exploratory `xen44` release run | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Adding PV64 `XSM_DM_PRIV` stubdomain delayed-unmap check (`CMD_STUB_UNMAP`), `xl debug-keys q` `iomem_caps` verification, `dom0-unmap` check, and `run_one_boot.sh` | `ai-gateway/gemini/gemini-4-carbon` |
| Running 5 clean fresh-boot cycles (`xen44-release-run1..3`, `xen44-debug-run1`, `xen43-release-run1`) and normal-use XTF checks (`test-hvm64-example`, `test-pv64-example`), archiving `logs/` and `scripts/`, and removing all lab VMs/overlays | `ai-gateway/gemini/gemini-4-carbon` |
| Writing internal lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) in `R/XL-044/` | `ai-gateway/gemini/gemini-4-carbon` |
