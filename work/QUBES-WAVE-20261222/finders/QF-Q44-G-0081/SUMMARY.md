# Summary: Q44-G-0081

- Chunk: `Q44-G-0081` (`r44`, class `G`, 228 lines)
- Repository: `qubes-vmm-xen-stubdom-linux`
- Files:
  - `qubes-vmm-xen-stubdom-linux/linux/patches/0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch` (lines 1-39)
  - `qubes-vmm-xen-stubdom-linux/linux/patches/0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch` (lines 1-85)
  - `qubes-vmm-xen-stubdom-linux/linux/patches/pci_op-cleanup.patch` (lines 1-104)
- Model run: `ai-gateway/gemini/gemini-4-neon` (thinking/reasoning level `xhigh`)

## Counts

- Total functions: `10`
- `clean`: `8`
- `lead`: `0`
- `unreachable`: `0`
- `not-built`: `2`

## Leads by confidence

- High (`0`): none
- Medium (`0`): none
- Low (`0`): none

## Notes

- All 10 entries in `chunks/Q44-G-0081.tsv` were audited in source order against the Qubes OS cross-boundary threat model, stubdom Linux kernel configs (`linux/config/*`), `Makefile.stubdom`, `rootfs/init`, and Linux 6.18 upstream sources.
- The two `not-built` entries (`<patch-hunk-3>` and `<patch:drivers/xen/xen-pciback/pciback_ops.c>` in `pci_op-cleanup.patch`) target `drivers/xen/xen-pciback/pciback_ops.c`, which is not compiled into `qubes-vmm-xen-stubdom-linux` because `CONFIG_XEN_BACKEND` and `CONFIG_XEN_PCIDEV_BACKEND` are unset in the stubdom kernel configuration (`merge_config.sh -n /dev/null`). Even in a dom0 kernel where `xen-pciback` is built, the one-line change only normalizes negative MSI-X enable errors to `XEN_PCI_ERR_op_failed`.
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0081 LEDGER.tsv` passed (`OK Q44-G-0081 rows=10`, exit `0`).
