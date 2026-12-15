# Xen: an HVM guest with a passed-through MSI-X device can crash the host

An HVM guest can crash Xen, and with it every domain on the host. One vCPU of the guest reads the MSI-X table of its passed-through device while another vCPU turns MSI-X off and on. Xen walks the list of MSI descriptors of the device without a lock, while the device model tears the vectors down and Xen frees their descriptors. The reader then follows a list node that was already unlinked, and Xen stops with a general protection fault.

Under Xen's own security rules this is an unprivileged guest crashing the host, through MMIO and two racing vCPUs. The guest needs an assigned MSI-X device and two vCPUs, as the default `sys-net` and `sys-usb` of Qubes OS have. Only a crash was observed. The report to the Xen Project describes the bug, the reproducer and what a fix has to do, without a patch. A description of this race was first published in this tracker on 5 December 2026, in commit `d43756b8684e`.

## Results

| Hypervisor | What it is | Result | Log |
|---|---|---|---|
| shipped | the hypervisor of `xen-hypervisor-4.19.6-7.fc41` from Qubes OS 4.3.2, sha256 `03dbf51f24df...`; `earlier-runs/logs/run01-sys-usb.log` shows the package, `rpm -V` clean and the same hash | 3 of 3 runs crashed; harness elapsed times (`wall_sec`) 15, 143 and 675 s | `earlier-runs/logs/`, `logs/shipped-build.log` |
| 08 only | the same source with one change: `msi_free_irq()` unlinks with `list_del_rcu()` and frees after an RCU grace period, the two insertions use `list_add_tail_rcu()`, and `msixtbl_addr_to_desc()` walks with `list_for_each_entry_rcu()`; sha256 `a4ab024a66bd...` | no crash in 1,200 seconds, 18,937 rounds of setting and clearing MSI-X Enable | `logs/test-build-08-only.log` |
| all seven | the 08 change plus six test changes for other bugs; sha256 `5cc46915c939...` | no crash in 1,200 seconds, 19,437 MSI-X toggles | `logs/test-build-all-seven.log` |
| reverted | the same source without any change, same compiler; sha256 `b026ff7dab26...` | crash; harness elapsed time (`wall_sec`) 38 s | `logs/reverted-build.log` |

| Shipped run | Qube (defaults) | Device, vectors | Harness elapsed time (`wall_sec`) |
|---|---|---|---|
| earlier run 1 | `sys-usb`, HVM, 2 vCPUs | NEC xHCI, 16 | 143 s |
| earlier run 2 | `sys-net`, HVM, 2 vCPUs | Intel 82574L, 5 | 15 s |
| later run | `sys-net`, HVM, 2 vCPUs | Intel 82574L, 5 | 675 s |

The harness starts its clock about 3 seconds after the reproducer, checks the serial console about every 12 seconds and records `wall_sec` 5 seconds after it sees the crash. So these times are neither fault times nor detection times. Every crash shows the same fault in the descriptor walk, called from the MSI-X table range check. One register holds the list poison value (`0100100100100100`), and the console names vCPU 1 of the guest as the context. A run without a crash doesn't prove that the race is gone. The change in the test build also doesn't add the run-time check that a fix needs in `msixtbl_write()`, which was found by reading the source.

## Setup

- Qubes OS 4.3.2 nested under KVM with emulated Intel VT-d and interrupt remapping. KSM was on in the outer host, so the crash times only show that the window is easy to hit there. Bare metal wasn't tested.
- Xen with the Qubes OS default options plus `console=vga,com1 com1=115200,8n1 noreboot`. All four hypervisors are release builds (`debug=n`) of Xen 4.19.6 with the 80 Qubes patches and the Qubes configuration. The three rebuilds used gcc 13.3.
- The guests are the default `sys-net` and `sys-usb`, each with its device model in a Linux stub domain. No test device shared an interrupt line or a 4K page with another device.
- The stub domain package is `xen-hvm-stubdom-linux-4.3.4-1.fc41`, named in `earlier-runs/logs/run01-sys-usb.log`. Tag `v4.3.4` of QubesOS/qubes-vmm-xen-stubdom-linux builds QEMU 9.0.2 ([`.qubesbuilder`, line 11](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/blob/v4.3.4/.qubesbuilder#L11)).
- During the all-seven and reverted runs, the stub domain images also held a test program for other bugs, which only polls xenstore once a second and got no command in these runs. The later shipped run happened before the program was added, and the 08-only run after the original images were put back from the copies kept at setup.

## Reproduce

`poc/msix-race.c` is the reproducer: build it with `gcc -O2 -Wall -Wextra -Werror -static -pthread -o msix-race msix-race.c`. In the guest, as root, unbind the driver of the MSI-X device and run `msix-race <BDF> 900 1`. One thread sets and clears MSI-X Enable, so the device model maps and unmaps every vector each time. The other reads the vector control word of the last table entry. `scripts/run08.sh` and `earlier-runs/scripts/` drive it from the lab host and watch the serial console.

## Code history

Checked by reading, in xen.git and in the Qubes OS patch queue:

- The unlocked walk of the descriptor list came with commit `a35137373aa9` in 2013, first in 4.4.0-rc1 by `git tag --contains`. Its subject is `x86: allow guest to set/clear MSI-X mask bit (try 2)`. Commit `43147e03e8f4` from 2015, first in 4.6.0-rc1, gave the walk its current form.
- The descriptor walk and the free in `msi_free_irq()` are the same, byte for byte, in `staging` and in `stable-4.19` to `stable-4.22`. That holds at `staging` `217b999d4264` and at `63ff34b475b8`.
- None of the 80 patches of the Qubes OS package `xen-4.19.6-7` touches the files involved: `msi.c`, `hvm/vmsi.c` and `include/asm/msi.h` under `xen/arch/x86/`.

## Must keep working

- With the test change, the guest keeps its device: after the 1,200-second run the host and the qube answer, and the driver binds again (end of `logs/test-build-08-only.log`).

## Notes on the logs

- The lab's own paths are shortened to `<lab>`. The reproducer got a plain name for publication (`msix-race`), and its output tags start with `MSIX_`. The binary hashes in the logs are those of the lab builds.
- The Xen console lines in these logs carry line numbers that the harness added with `grep -n`. In the 675-second run, two console lines of the crash are interleaved with dom0 kernel output, as they came from the serial port.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.
Written with AI assistance.
