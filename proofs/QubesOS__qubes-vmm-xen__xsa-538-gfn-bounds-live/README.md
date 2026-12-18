# XSA-538 on AMD: the GFN bounds check in Qubes OS Xen packages, tested live in an emulator

On an emulated AMD CPU, the Qubes OS R4.3 Xen package 4.19.6-9 rejects the out-of-range guest frame numbers that XSA-538 is about. Version 4.19.6-7 and the R4.4 development package 4.22.0-1.18 accept them. With an unfixed build, an ordinary PVH qube with no devices can make Xen write, look up, remove and free entries of its own p2m through such a frame number. On Intel hosts every package rejects them.

This is a verification record, not a new vulnerability. QSB-130 says the impact of XSA-538 on the Xen configuration Qubes uses "is not fully clear", and the [R4.4 development Xen record][r44] lists AMD as untested. The runs below fill that gap for the p2m part of the bug.

## What was run

A small [XTF][xtf] test, [`test/main.c`](test/main.c), runs as a PVH guest with 32 MiB and no devices. For five memory operations it passes a guest frame number (GFN) with bit 59 set on top of a low GFN L, where L holds a page filled with a marker. Without the bounds check, the table walk in Xen drops bit 59 and works on L instead. A step counts as aliased when the marker page at L changes. It also counts when the operation succeeds on the entry of L. The 32-bit build of the same test goes through the compat interface. Its GFN fields are 32 bits wide, so it uses bit 31 and can't reach the truncation.

Each run boots the Xen binary of a Qubes package with the Qubes R4.3 dom0 kernel `6.18.66-2.qubes.fc41` and the `xl` tools of the same Xen package, from signed Qubes RPMs. The AMD runs use Bochs with its Ryzen model, which emulates SVM with nested page tables. The Intel runs use QEMU with KVM, nested on an Intel host.

| Xen | AMD nested paging (Bochs) | Intel EPT (QEMU/KVM) |
|---|---|---|
| R4.3 `4.19.6-7` | 5 of 5 steps aliased | all 5 rejected |
| R4.3 `4.19.6-9` (shipped fix) | all 5 rejected | all 5 rejected |
| `4.19.6-9` rebuilt from its source | all 5 rejected | not run |
| `4.19.6-9` rebuilt with only `0512-xsa538.patch` reversed | 5 of 5 steps aliased | not run |
| R4.4 development `4.22.0-1.18` | 5 of 5 steps aliased | all 5 rejected |

The 32-bit test found no aliasing on any build.

<details><summary>R4.3 4.19.6-7 on AMD nested paging</summary>

```
(XEN) [    2.219765]  - Nested Page Tables (NPT)
Environment: HVM 64bit (Long mode 4 levels)
max_gpfn before: 0xfefff, high bit 0x800000000000000
add_to_physmap         gfn 0x80000000000011e (L 0x11e): rc 0 err 0, L ALIASED
add_to_physmap_batch   gfn 0x80000000000011f (L 0x11f): rc 0 err 0, L ALIASED
populate_physmap       gfn 0x800000000000120 (L 0x120): rc 1 err 0, L ALIASED
remove_from_physmap    gfn 0x80000000000011c (L 0x11c): rc 0 err 0, L ALIASED
decrease_reservation   gfn 0x80000000000011d (L 0x11d): rc 1 err 0, L ALIASED
max_gpfn after: 0x800000000000120
Test result: FAILURE
```

Full log: [`logs/npt-4.19.6-7/serial.log`](logs/npt-4.19.6-7/serial.log)
</details>

<details><summary>R4.3 4.19.6-9 on AMD nested paging</summary>

```
Environment: HVM 64bit (Long mode 4 levels)
max_gpfn before: 0xfefff, high bit 0x800000000000000
add_to_physmap         gfn 0x80000000000011e (L 0x11e): rc -22 err 0, L unchanged
add_to_physmap_batch   gfn 0x80000000000011f (L 0x11f): rc 0 err -22, L unchanged
populate_physmap       gfn 0x800000000000120 (L 0x120): rc 0 err 0, L unchanged
remove_from_physmap    gfn 0x80000000000011c (L 0x11c): rc -2 err 0, L unchanged
decrease_reservation   gfn 0x80000000000011d (L 0x11d): rc 0 err 0, L unchanged
max_gpfn after: 0xfefff
Test result: SUCCESS
```

Full log: [`logs/npt-4.19.6-9/serial.log`](logs/npt-4.19.6-9/serial.log)
</details>

<details><summary>R4.4 development 4.22.0-1.18 on AMD nested paging</summary>

```
(XEN) [00000000bac0fe87] Xen version 4.22.0 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Tue Dec  8 00:00:00 UTC 2026
add_to_physmap         gfn 0x80000000000011e (L 0x11e): rc 0 err 0, L ALIASED
add_to_physmap_batch   gfn 0x80000000000011f (L 0x11f): rc 0 err 0, L ALIASED
populate_physmap       gfn 0x800000000000120 (L 0x120): rc 1 err 0, L ALIASED
remove_from_physmap    gfn 0x80000000000011c (L 0x11c): rc 0 err 0, L ALIASED
decrease_reservation   gfn 0x80000000000011d (L 0x11d): rc 1 err 0, L ALIASED
max_gpfn after: 0x800000000000120
Test result: FAILURE
```

Full log: [`logs/npt-4.22.0-1.18/serial.log`](logs/npt-4.22.0-1.18/serial.log)
</details>

The other logs, including the reversed-patch build and the Intel runs, are in [`logs/`](logs/).

## How to check a system

In dom0:

```sh
rpm -q xen-hypervisor
xl info | grep -E 'xen_version|virt_caps'
```

On R4.3, `xen-hypervisor-4.19.6-8` or later has the fix. The R4.4 development repository still offered `4.22.0-1.18` without it on 17 December. The maintainers take such fixes into R4.4 through Xen point releases, and that repository carries no security support.

## What these runs don't show

- Anything outside the test domain's own p2m. The dangerous half of XSA-538 needs a device assigned to the qube, so that an IOMMU mapping can outlive a page freed this way. No device was assigned and no such attempt was made.
- Real AMD hardware. Bochs is an emulator, and the Intel runs are a nested virtual machine. Neither is a full Qubes OS install. The shipped 4.19.6-9 and the 4.19.6-7 hypervisor later ran this test on a real AMD Zen 5 CPU with the same results ([bare-metal record](../QubesOS__qubes-vmm-xen__4.19.6-9-amd-zen5-svm-npt/README.md)).
- A newer R4.4 build than `4.22.0-1.18`.

## Versions and reproduction

| Input | Version or SHA-256 |
|---|---|
| R4.3 Xen | `xen-hypervisor`, `xen-libs`, `xen-runtime` `4.19.6-7.fc41` and `4.19.6-9.fc41` from `r4.3/current-testing`, signatures checked against the Qubes R4.3 release key |
| R4.4 Xen | `xen-hypervisor-4.22.0-1.18.fc41` from `rdevel/current-testing`, SHA-256 `c6203f00d1282ead897c2e51104c9e0ed10fa8eb16e2b171221de561149fe456`, build ID `0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5`, the build the [R4.4 record][r44] examined. Its signing key `c7abbe591cbe626c` was not on keys.qubes-os.org on 17 December, so that signature was not checked. |
| dom0 kernel | `kernel-6.18.66-2.qubes.fc41`, `kernel-modules-6.18.66-2.qubes.fc41` |
| Rebuilt arms | the 4.19.6-9 source tree (`RELEASE-4.19.6` plus the 84 patches of qubes-vmm-xen `release4.3` at `60777e87`), the Qubes `config`, Fedora 41 GCC 14.3.1, the same compiler as the package |
| XTF | `453490df6f65` plus [`test/`](test/) |
| Bochs | `7b1baa792be0`, configured with `--enable-x86-64 --enable-svm --enable-avx --enable-evex`, model `ryzen`, one CPU, with [`bochs/bochsrc`](bochs/bochsrc) and [`bochs/grub.cfg`](bochs/grub.cfg) |
| QEMU | 8.2.2, `-accel kvm -cpu host -smp 2 -m 3072`, booting `xen` with the dom0 kernel and initramfs as multiboot modules |

Each run's first lines list the SHA-256 of the Xen image, the dom0 kernel and the initramfs it used. The initramfs holds busybox, the Xen tools and libraries of the matching package, the dom0 Xen driver modules and the test. Its init script is [`logs/init`](logs/init).

The logs are the raw output with two changes: the lab host names are replaced by neutral names, and the run markers are renamed. Nothing else in the output changed.

[r44]: ../QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/README.md
[xtf]: https://xenbits.xen.org/docs/xtf/

Models used: the test, the builds, the runs and this text by Claude Opus 5.5. The independent rerun of the emulator and nested arms by Gemini 4 Neon. The link to the bare-metal record by Claude Opus 5.5.

Written with AI assistance: Claude Opus 5.5 wrote the test, ran the builds and boots and wrote this text, and the results are the attached logs.
