# SR-IOV VFs on Qubes OS 4.3.2: what a reset clears, what it keeps, and what xen-pciback filters

An SR-IOV virtual function (VF) kept two MAC filters of its previous qube after the normal Qubes OS reset path, in runs on a nested Qubes OS 4.3.2 system with an emulated Intel 82576. The VF went from one HVM qube to the next. xen-pciback reset it, and Xen held it in quarantine in between. The next qube received no frames for the old primary MAC address or the old VLAN. It still received unicast frames for both extra filters that the first qube had added, although the first qube had deleted the interface of one of them. This is the igb filter leak from the [igb proof](../linux__igb__vf-mac-filter-takeover-and-reset-leak/README.md), seen through Qubes OS.

The other checks held. With `permissive` off, xen-pciback filtered config space writes. The igb driver refused to remove assigned VFs, and Xen kept each VF in the domain that held it.

The first audit pass ran these tests, and the verification pass did not repeat them. Its own runs of the igb bug are in the igb proof. The runs here add the Qubes OS reset path, the one run in which a separate qube took the traffic of the physical function in dom0 (phase 2A), and the checks that held.

## Setup

| Part | Details |
|---|---|
| Outer virtual machine | QEMU 8.2.2 with KVM, machine type q35, 4 vCPUs, 8 GiB, emulated VT-d with interrupt remapping and snoop control, emulated Intel 82576 on a PCIe root port |
| dom0 | kernel 6.18.64-1.qubes.fc41, xen-hypervisor 4.19.6-7, qubes-core-dom0 4.3.53-1, xen-hvm-stubdom-linux 4.3.4-1 |
| Qubes | template `fedora-44-xfce`, kernel 6.18.64-1.fc41, 1 vCPU, 700 MB, no net qube |
| `tenant-a` | HVM qube with VF0, switched to PV mode for phase 2B |
| `tenant-b` | HVM qube with VF0 in the reuse run, PV qube with VF1 afterwards |

[`scripts/boot-outer-vm.sh`](scripts/boot-outer-vm.sh) has the QEMU command line. The outer host had KSM on, and QEMU ran with `mem-merge=on`. The header of each log says that dom0 had KSM off, but that header is a fixed line in [`scripts/lib.sh`](scripts/lib.sh), and no script read the value. KSM matters for timing and memory figures, not for the frame counts and register values here.

In dom0 the physical function (PF) of the card sat at `0000:01:00.0`. pciback held it at the start, as `PF current driver: pciback` in the first log shows. The qubes had other names during the runs, and these files call them `tenant-a` and `tenant-b`.

## VF reuse

The log is [`01-vf-reuse.log`](01-vf-reuse.log). `tenant-a` got VF0 with strict reset. Inside it, the test set the MAC address to 02:41:aa:00:00:01 and the MTU to 4000. It also created a VLAN 42 interface and two macvlan interfaces, with the addresses 02:41:aa:00:00:11 and 02:41:aa:00:00:12. Then it deleted the second macvlan interface. igb in dom0 rejected the clear request with `VF 0 attempted to set invalid MAC filter`, and both filters stayed in the receive address table.

`tenant-a` then stopped, and pciback logged that it reset the device (`reset done`). Xen listed VF0 in quarantine: `0000:01:10.0 - DomIO:8007`. VF0 then went to `tenant-b`, which came up with a random MAC address and without promiscuous mode. The PF in dom0 sent these frames:

| Destination | Received by `tenant-b` |
|---|---|
| its own MAC address (control) | 3 of 3 |
| old primary MAC address of `tenant-a` | 0 of 3 |
| macvlan address 02:41:aa:00:00:11 of `tenant-a` | 3 of 3 |
| deleted macvlan address 02:41:aa:00:00:12 of `tenant-a` | 3 of 3 |
| broadcast on VLAN 42 | 0 of 3 |
| broadcast without VLAN (control) | 3 of 3 |

## Default VF policy (phase 2A)

The log is [`02-spoof-and-policy.log`](02-spoof-and-policy.log). In this phase `tenant-a` was an HVM qube with VF0, and `tenant-b` a PV qube with VF1. The first qube added a macvlan interface with the MAC address of the second. The table got the entry `RAR[ 1] 5a:b6:d3:d4:e0:aa -> vf0`, and both qubes received the 3 frames sent to `tenant-b`.

Then `tenant-a` added a macvlan interface with the PF address. Entry 0 moved to VF0: `RAR[ 0] 52:54:00:12:34:56 -> vf0`. The PF then received 0 of 3 frames sent to it, against 3 of 3 before, and `tenant-a` received all 3. Entry 0 stayed with VF0 after `tenant-a` deleted both interfaces. After both qubes had stopped and dom0 had taken the PF link down and up, entry 0 belonged to the PF again and the other entries were gone.

In the same phase, `tenant-a` sent frames with a forged source MAC address, and they reached `tenant-b` although spoof checking was on. QEMU 8.2.2 probably doesn't emulate the transmit anti-spoofing of the card, so this says nothing about igb. No real card was tried.

## MAC address and VLAN set by the host (phase 2B)

dom0 set a MAC address and a VLAN for each VF: 02:41:00:00:00:10 with VLAN 10 for VF0, and 02:41:00:00:00:20 with VLAN 20 for VF1. Spoof checking stayed on and trust stayed off. `tenant-b` came up with the forced MAC address and received 3 of 3 frames sent to it on VLAN 20, with the tag stripped. The part of `tenant-a` in this phase didn't run. After its switch to PV mode, the test found no igbvf interface in it (`no igbvf interface found`). So this phase only shows that the host's settings reach the VF.

## xen-pciback and config space

The log is [`03-pciback-config-reset.log`](03-pciback-config-reset.log). [`scripts/g_cfg.py`](scripts/g_cfg.py) writes to the config space of the VF from inside the qube. It writes to the command register, the first BAR, the interrupt line, MSI-X control and the device control register, including its FLR bit. It also writes to extended config space and to one unclaimed byte. dom0 dumps the real config space of the VF before and after.

| Run | Changes on the device |
|---|---|
| `tenant-a`, HVM through the stubdomain, `permissive` off | Command register 0x0406 to 0x0402, and MSI-X turned off. Both probably follow from the guest driver unbinding, and the QEMU passthrough code applies those writes. The other registers stayed as they were. |
| `tenant-b`, PV, `permissive` off | Command register 0x0406 to 0x0402, which turns bus mastering off and which pciback allows. MSI-X control and the other registers stayed as they were. |
| `tenant-b`, PV, `permissive=True` | Command register 0x0406 to 0x0000 and MSI-X control 0x8002 to 0x0002. This fits the FLR request from the qube reaching the device, which is what the option permits. |

## Reset, VF removal and Xen ownership

- Writing 1 to the `reset` file of VF0 in dom0 succeeded, and pciback logged `reset done`.
- Writing 0 to `sriov_numvfs` of the PF failed while pciback held VF0. The PF kept its 2 VFs, because igb refuses to remove assigned VFs.
- Xen kept the PF in dom0 with MSIs 36 to 38. Each VF sat in the domain that held it, with its own MSIs: 39 to 41 for VF0 and 42 to 44 for VF1. Between two owners VF0 sat in quarantine, as `xl debug-keys Q` showed.

## Restore policy (phase 3F)

The qrexec policy parser evaluated the policy installed in dom0, which includes the shipped restore policy. For a caller with the restore tag and a target being restored, it allowed `admin.vm.feature.Set+sriov-pool`. It also allowed setting the property `template_for_dispvms`. It found no matching rule for `admin.vm.device.pci.Assign` or `Attach`. The live restores in the [#1013 proof](../QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/README.md) also showed that the policy allows the feature change and denies the device assignment.

## How the tests were run

These are the scripts used for the runs, with the substitutions listed below. They are a record, not a turnkey reproduction, and two steps happened outside them. Those two steps come from the session record of the first pass, not from a log in this folder.

Use an isolated test system with no qubes named `tenant-a` or `tenant-b`. The scripts change dom0 state. They unassign the card from `sys-net`, rebind it, and create and remove VFs. They also change the preferences of any existing qubes with those two names, and delete both qubes at the end.

1. [`scripts/boot-outer-vm.sh`](scripts/boot-outer-vm.sh) started the outer virtual machine from a prepared Qubes OS 4.3.2 disk image, which is not in this folder. It also calls a capacity check script of the lab, which is not in this folder either.
2. The other scripts ran as root in dom0, from one directory, `/root/sriov-bed`. [`scripts/lib.sh`](scripts/lib.sh) holds the PCI addresses of the PF and the VFs, which must match the machine.
3. [`scripts/00-setup.sh`](scripts/00-setup.sh) moved the PF from pciback to igb and created the two qubes. Its attempt to create VFs failed: writing to `sriov_numvfs` gave `Operation not permitted`. So [`00-setup.log`](00-setup.log) shows no VFs.
4. Outside the scripts, the PF was unbound from igb, returned to dom0 with `xl pci-assignable-remove`, and bound to igb again. Xen had still listed it in quarantine before that. Writing 2 to `sriov_numvfs` then created the VFs.
5. [`scripts/01-vf-reuse.sh`](scripts/01-vf-reuse.sh) ran the reuse test.
6. Outside the logs, an earlier phase 2 script recreated the VFs. It gave VF0 to `tenant-a` and VF1 to `tenant-b`, and started the first of them. `tenant-b` didn't boot as an HVM qube on the loaded host, so it was switched to PV mode by hand and started.
7. [`scripts/02b-run-remaining.sh`](scripts/02b-run-remaining.sh) then ran phases 2 and 3 with both qubes already running. It wrote the two remaining logs and removed both qubes at the end.

The qube kernel must include the igbvf driver.

## What this doesn't show

- Real hardware.
- The transmit anti-spoofing of the card (phase 2A).
- Whether the host settings worked for `tenant-a` in phase 2B.
- A second run. The verification pass didn't repeat these runs.

## Files

- [`00-setup.log`](00-setup.log): the first setup attempt, with versions and qube settings and without VFs
- [`01-vf-reuse.log`](01-vf-reuse.log): VF reuse from `tenant-a` to `tenant-b`
- [`02-spoof-and-policy.log`](02-spoof-and-policy.log): default VF policy and the policy set by the host
- [`03-pciback-config-reset.log`](03-pciback-config-reset.log): config space, reset, VF removal and the policy check
- [`scripts/boot-outer-vm.sh`](scripts/boot-outer-vm.sh): QEMU command line of the outer virtual machine
- [`scripts/00-setup.sh`](scripts/00-setup.sh), [`scripts/01-vf-reuse.sh`](scripts/01-vf-reuse.sh): setup and the reuse run
- [`scripts/02b-run-remaining.sh`](scripts/02b-run-remaining.sh): phases 2 and 3
- [`scripts/lib.sh`](scripts/lib.sh), [`scripts/frame.py`](scripts/frame.py): shared helpers, and the sender and counter of test frames
- [`scripts/g_cfg.py`](scripts/g_cfg.py): config space writes from inside the qube
- [`scripts/pfregs.py`](scripts/pfregs.py): prints the receive address entries of the PF from `ethtool -d`. The `cannot map BAR0` line in the first log came from an earlier version of this script.

These files were changed before publication in these ways only. The qube names were replaced with `tenant-a` and `tenant-b`. The script directory in dom0 became `/root/sriov-bed`, and the frame helper was renamed to `frame.py`. In the boot script, the name of the virtual machine and the lab directory in its paths were replaced. All other bytes are as recorded.

Models used: finding and test runs by Gemini 4 Neon and Claude Fable 5.2, log check by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1.

Written with AI assistance.
