# Xen MSI-X stale table entry and descriptor race on bare-metal AMD-Vi, Xen 4.19.6-9

Both Xen MSI-X bugs that went to the Xen Project on 17 December also show on bare metal. The host was an AMD Ryzen 7 9700X with AMD-Vi interrupt remapping and Qubes OS 4.3.2's current Xen 4.19.6-9, with a real Intel I210 NIC passed through to an HVM qube. After a forced detach, the old owner masked the interrupts that dom0 then used for the NIC, and dom0's driver reset the adapter after a transmit timeout. Reads of the MSI-X table while the other vCPU toggled MSI-X restarted the host within seconds, in 2 of 2 runs. The same toggling with reads of an ordinary device register ran 300 s without a restart.

The earlier records ran Qubes OS under KVM with emulated VT-d and the older package 4.19.6-7: the [stale entry](../xenproject__xen__msix-stale-entry-after-forced-detach/README.md) and the [descriptor race](../xenproject__xen__msix-desc-free-race/README.md). Their pages give the mechanism, the source lines and the security grounds. The forced detach is an administrator action that the Qubes OS tools don't take. The race needs root in a qube with an MSI-X device, such as the default sys-net or sys-usb, and Qubes OS counts a host crash as denial of service.

## Stale table entry after `xl pci-detach -f`

The old owner is an HVM qube with the NIC's spare port (two vCPUs, its device model in a stub domain). The new owner is dom0 with its `igb` driver. The helper is the one of the earlier record, [poc/msix-stale.c](poc/msix-stale.c), unchanged.

| Step | What Xen and dom0 showed |
|---|---|
| the old owner unbinds its driver and binds one vector (entry 4) | IRQ 115, the old owner's, `mask=1/ G/1` |
| `xl pci-detach -f`, the qube keeps running | the device moves to DomIO, IRQ 115 stays listed on it |
| dom0 binds `igb` | dom0's five vectors, IRQ 116 to 120, unmasked (`mask=1/  /0`) |
| the old owner reads entries 0 to 4 through its old table address | `entry0=0x0 entry1=0x0 entry2=0x0 entry3=0x0 entry4=0x1`, dom0's live mask bits |
| the old owner writes mask=1 to entries 0 to 4 | IRQ 116 to 119 `mask=1/ G/1`, IRQ 120 `mask=1/  /1`; dom0's interrupt counts stop |
| 40 pings from dom0 on that port while masked | no interrupt in dom0, then `NETDEV WATCHDOG: CPU: 6: transmit queue 1 timed out 5008 ms` and `Reset adapter` |
| the old owner writes mask=0 | `mask=1/  /0` again, and dom0's interrupts resume (queue 1 from 41 to 45) |

<details><summary>Decisive lines</summary>

```
--- Xen state: dom0 owns and uses the device ---
(XEN)  MSI-X  116 vec=66  fixed  edge   assert phys    cpu dest=0000000e mask=1/  /0
(XEN)    IRQ: 116 vec:66 PCI-MSI/-X      status=030 aff:{14}/{14} in-flight=0 d0:1661(---)
=== 5. old owner reads vector control of entries 0-4 through its old table address ===
MSIX_READ entry0=0x0 entry1=0x0 entry2=0x0 entry3=0x0 entry4=0x1
=== 6. old owner writes mask=1 to entries 0-4 ===
--- Xen state: after the old owner's stale mask write ---
(XEN)  MSI-X  116 vec=66  fixed  edge   assert phys    cpu dest=0000000e mask=1/ G/1
(XEN)    IRQ: 116 vec:66 PCI-MSI/-X      status=030 aff:{14}/{14} in-flight=0 d0:1661(---)
=== 7. pings while the old owner holds the entries masked ===
dom0 enp7s0 interrupts: enp7s0=1 enp7s0-TxRx-0=0 enp7s0-TxRx-1=41 enp7s0-TxRx-2=4 enp7s0-TxRx-3=5
dom0 enp7s0 interrupts: enp7s0=1 enp7s0-TxRx-0=0 enp7s0-TxRx-1=41 enp7s0-TxRx-2=4 enp7s0-TxRx-3=5
[  322.586199] igb 0000:07:00.0 enp7s0: NETDEV WATCHDOG: CPU: 6: transmit queue 1 timed out 5008 ms
[  322.587117] igb 0000:07:00.0 enp7s0: Reset adapter
```

Full log: [logs/stale-20261217T231644Z.log](logs/stale-20261217T231644Z.log)
</details>

The ping command itself returns 0 in every phase, because Linux answers its own multicast echo locally. The interrupt counts show whether the NIC's vectors fired. The [first run](logs/stale-20261217T231416Z.log) on this host doesn't count. There dom0 couldn't bind its driver, because the passthrough setup had left the device reserved for pciback (`driver_override`). The second run cleared that first.

## MSI-X descriptor race

The reproducer of the earlier record, [poc/msix-race.c](poc/msix-race.c), runs as root in the same HVM qube with its driver unbound. CPU 0 toggles MSI-X enable, and the other vCPU reads. The control arm, [poc/msix-race-ctrl.c](poc/msix-race-ctrl.c), differs only in what the reader reads ([the diff](poc/msix-race-ctrl.diff)).

| Arm | The reader reads | Runs | Result |
|---|---|---|---|
| reproducer | the vector-control word of the last MSI-X table entry, which Xen emulates | 2 | the host restarted both times: once 17 to 27 s into the run, after at least 243 toggles, and once within about 4 s |
| control | the STATUS register at offset 8 of BAR 0, mapped straight to the guest | 1 | no restart in 303 s: 4,941 toggles and 211,170,145 reads |

Each run logs its progress to disk with `fsync` every 10 s, and a restart shows as a new boot_id. The crash message of the hypervisor isn't in these logs, because the serial console of this server can't be read from the lab. The BMC event log has only its clock-sync entries at each power-on self-test. The BMC watchdog, armed during each run with a 600 s timeout, didn't cause the restarts, which came within seconds. The earlier nested runs of this reproducer captured the crash: a general protection fault in `msixtbl_addr_to_desc()` on the list poison value.

<details><summary>Decisive lines</summary>

The last two lines on disk of the first reproducer run, after which the host came back with a new boot_id:

```
23:18:36 MSIX_START bdf=0000:00:06.0 msix_cap=0x70 vectors=5 bir=3 table_off=0x0 cpus=2 readers=1 seconds=300
23:18:53 t=17s guest: MSIX_PROGRESS t=15s toggles=243 reads=846277
```

The control run, to its end:

```
23:24:14 MSIX_START control=bar0-status bdf=0000:00:06.0 msix_cap=0x70 vectors=5 bir=3 table_off=0x0 cpus=2 readers=1 seconds=300
23:24:29 t=15s guest: MSIX_PROGRESS t=15s toggles=243 reads=9760331
23:29:17 t=303s guest: MSIX_DONE no host crash in 300 s: toggles=4941 reads=211170145
23:29:17 VERDICT: NO_CRASH_IN_BUDGET wall_sec=303
```

Full logs: [first reproducer run](logs/race-20261217T231832Z.log), [control](logs/race-20261217T232410Z.log), [second reproducer run](logs/race-20261217T233636Z.log)
</details>

## Setup

| Part | Details |
|---|---|
| Host | a rented bare-metal server with an AMD Ryzen 7 9700X (Zen 5), `smt=off`, 8 CPUs. Xen reports `AMD-Vi: IOMMU 0 Enabled` and `Interrupt remapping enabled` |
| Xen | `xen-hypervisor-4.19.6-9.fc41` with the Qubes OS default command line. `rpm -V` reports only the mode of the copy on the FAT EFI partition, not its content |
| Device model | `xen-hvm-stubdom-linux-4.3.4-1.fc41`, the Qubes OS stub domain |
| Old owner | a throwaway HVM qube from `fedora-44-xfce`, 2 vCPUs and 1000 MiB, named net-qube in the logs |
| Device | the second port of an Intel I210 (`8086:1533`, 5 MSI-X vectors, FLR), which the host's network doesn't use |
| KSM | off in dom0 (`/sys/kernel/mm/ksm/run` was 0); KSM, which merges memory pages, changes timing, and these runs depend on a race window |

| Run | boot_id |
|---|---|
| stale entry, both runs, and the first reproducer run | `c30c87ab-15a3-440d-a566-79a1c18213df` |
| control | `89cd1cc3-e3f7-403f-be98-52ae8e96e6ad` |
| second reproducer run | `91e190b2-ec10-4a28-ba1c-f61cf8979f82`, a boot with the dom0 kernel's xHCI driver blocked for the [USB qube record](../QubesOS__qubes-issues__amd-zen5-xhci-usb-qube/README.md) |

## Not tested

- A guest as the new owner of the detached device. Here it was dom0.
- The fix of the earlier records on bare metal. A self-built hypervisor that failed to boot could leave this host down.

## Files

- [logs/](logs/): the stale-entry and race logs, and the markers of each sequence.
- [poc/](poc/): the helper, the reproducer, the control arm and their hashes.
- [scripts/](scripts/): the scripts that set up the qube and ran each sequence.
- [host-changes.txt](host-changes.txt): every change made to the host for this work, with the boot_id of each boot.

The test qube and lab paths had other names on the host. The logs show role names and `<lab>` instead, and public IP and MAC addresses were removed.

Models used: the test runs, the control arm and this text by Claude Opus 5.5. The helper and the reproducer are those of the earlier records, whose pages name their models. The independent check of this folder was done by Gemini 4 Neon.

Written with AI assistance: Claude Opus 5.5 ran the tests on the host and wrote this page, and the results are in the logs of this folder.
