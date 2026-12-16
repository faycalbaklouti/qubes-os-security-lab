# dom0 did not enumerate four hot-added PCIe devices (Qubes OS 4.3.2)

dom0 saw none of four PCIe devices that were hot-added through spare root ports while Qubes OS 4.3.2 ran. After 56 seconds, dom0 still showed no new PCI device, network interface, disk or USB bus. This check found no problem.

dom0's kernel is built without PCI hotplug support, so it doesn't enumerate a device that appears in a slot. After a manual bus rescan by root in dom0, all four devices got dom0 drivers. The manual rescan served as the control.

## Results

| Hot-added device | dom0, 56 seconds later | After the manual rescan (control) |
|---|---|---|
| e1000e network card | Not enumerated | `e1000e` bound, interface `eth0` in dom0 |
| NVMe disk | Not enumerated | `nvme` bound, disk `nvme0n1` in dom0 |
| xHCI USB controller with a USB stick | Not enumerated | `xhci_hcd` bound, the stick is `sdb` in dom0 |
| Second SD card reader | Not enumerated | `sdhci-pci` bound |

QEMU accepted every hot-add command and then listed the devices on buses 1 to 4. The numbered files in `logs/` record each step. This is dom0 after the hot-add, and the file from before it has the same lines. `[...]` stands for lines that are left out:

```text
### lspci -nnk (bus 01-04 = the spare root ports)
13
### network interfaces
lo               UNKNOWN        00:00:00:00:00:00 <LOOPBACK,UP,LOWER_UP> 
[...]
### USB buses
```

The PCI device count stayed at 13, and the bus range 01 to 04 stayed empty. The file from after the hot-add also lists two loop devices. They belong to a qube that started in the meantime.

After `echo 1 > /sys/bus/pci/rescan` as root in dom0 (`logs/5-dom0-after-rescan.txt`):

```text
/sys/bus/pci/devices/0000:01:00.0 -> e1000e
/sys/bus/pci/devices/0000:02:00.0 -> nvme
/sys/bus/pci/devices/0000:03:00.0 -> xhci_hcd
/sys/bus/pci/devices/0000:04:00.0 -> sdhci-pci
```

## What the control shows

Qubes OS hides network and USB controllers from dom0 once, early at boot. The control shows that this does not cover a device that is enumerated later: the network card and the USB controller got dom0 drivers. On Qubes OS 4.3.2 such a rescan needs root in dom0, so this is not a finding. It matters for the work on PCIe hotplug in dom0 ([QubesOS/qubes-issues#6620](https://github.com/QubesOS/qubes-issues/issues/6620)): if hotplug is switched on, new devices need the same hiding as devices present at boot.

## Why nothing is enumerated

The Qubes kernel configuration switches PCI hotplug off ([`config-qubes`, line 71](https://github.com/QubesOS/qubes-linux-kernel/blob/e5a69ec5ac2d816a274c482051e33acccd8f9a0f/config-qubes#L71)). The running kernel of the test system had the same setting: `# CONFIG_HOTPLUG_PCI is not set` is in the kernel configuration section of the [baseline record](../QubesOS__qubes-issues__2055-sd-udev/logs/baseline.txt).

## Setup

Qubes OS 4.3.2, installed in a QEMU/KVM guest with four spare `pcie-root-port` devices (`scripts/boot-u32.sh`). KSM was on in the KVM host, which changes timing and memory accounting. None of the results here is a timing or memory measurement.

| Component | Version |
|---|---|
| dom0 kernel, Xen | `6.18.64-1.qubes.fc41`, 4.19.6 |
| QEMU | 8.2.2, machine type `q35` |
| Kernel command line | Includes `rd.qubes.hide_all_usb`, the installer default |

## How the run was done

The scripts ran on the KVM host. They send QMP commands and run commands in dom0 through a helper, so they need that test setup. They record how the run was done and are not a kit to run elsewhere.

1. The test system ran from `scripts/boot-u32.sh`.
2. `scripts/hotadd.sh stock` recorded dom0's devices, hot-added the four devices with the QMP command `device_add`, waited 45 seconds and recorded dom0 again. In this run, that second record was taken 56 seconds after the hot-add. Then the script ran the rescan in dom0 and recorded a third time.

`logs/phase-chain4.log` is the step log. Its last section is this run, and the sections before it belong to the [SD card tests](../QubesOS__qubes-issues__2055-sd-udev/README.md).

## Not tested

- Real hardware, for example a Thunderbolt dock or an ExpressCard.
- Hot-removal.
- A kernel with PCI hotplug switched on.

## Files

The logs and scripts are as recorded, except for these replacements:

| In the files | Stands for |
|---|---|
| `/lab`, `/root/test` | Paths of the test setup |
| `labhost`, `the lab host` | The name of the KVM host |
| `run 1` | The internal name of the run |

Names that contain `u32` are tags of this audit's test programs, for example `boot-u32.sh`.

Models used: test by Claude Opus 5.5 and Gemini 4 Neon, source verification by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
