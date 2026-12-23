# Summary — Chunk Q43-D-0036

- **Chunk:** `Q43-D-0036` (`tree: r43`, `class: R43D`, `258` lines)
- **Files audited:**
  - `qubes-vmm-xen-stubdom-linux/qemu/patches/0019-pc-bios-ignore-prebuilt-binaries.patch:1-79`
  - `qubes-vmm-xen-stubdom-linux/qemu/patches/0020-Add-stubdom-xengt-support.patch:1-91`
  - `qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:1-88`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger check:** `OK Q43-D-0036 rows=13` (`ledger_check.py` exit `0`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 13 |
| `clean` | 12 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

### High (0)
- None.

### Medium (1)
- **`LEAD Q43-D-0036-01`** | `qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:64` (`<patch:qemu/hw/xen/xen_pt_config_init.c>`) — Uncoordinated `PCI_PM_CTRL` `PowerState` passthrough (`.emu_mask = 0x0108`) with hardcoded `No_Soft_Reset = 1` (`.init_val = 0x0008`) lets an unprivileged HVM guest (`permissive=0`, no stubdom compromise) when `dom0` enables `suspend-s0ix` place active PCIe hardware into `D3hot` (bypassing Xen `memory_decoded()` MSI-X masking) or trigger `NoSoftRst-` `D3hot -> D0` hardware reset clearing physical `PCI_COMMAND_MEMORY`/BARs/MSI-X behind QEMU and Xen. Also present identically in `r44`.

### Low (0)
- None.
