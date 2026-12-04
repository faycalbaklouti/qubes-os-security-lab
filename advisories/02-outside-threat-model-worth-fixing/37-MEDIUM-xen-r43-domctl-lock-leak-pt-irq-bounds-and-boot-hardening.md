# Xen `4.19.6-7` R4.3 `domctl_lock` leak (`Patch 1011`), `bind_pt_irq` `hvm_irq` heap OOB bit-write, `x86_emulate`/VT-d/AMD-Vi/`libxenguest` fixes, and `pvgrub2`/TrenchBoot `grub2` hardening (non-QSB)

> **Non-QSB scope & verification summary:** Across Qubes's `xen-4.19.6-7` hypervisor (`74,295` lines of `x86_emulate`, `vmx`/`svm`, `passthrough`/VT-d/AMD-Vi, `libelf`/`lz4`, and `libxenguest` read line-by-line in `Lane S1b`) plus all 10 boot/hypervisor packaging repositories in `Lane S1`, **0** findings meet the live-demonstrated QSB bar (`01-gemini-review-s1`, `16-opus-review-s1b`). Specifically:
> - **`S1-01` (Qubes R4.3 patch `1011` `domctl_lock` leak on `XEN_DOMCTL_createdomain` failure):** Reproduced live on a throwaway nested Xen `4.19` build (`createdomain` failure permanently deadlocks all subsequent lock-taking `domctl`s — qube start/destroy/pause/unpause — until hard reset); classified non-QSB because guest-triggered availability exhaustion (`32,751` non-reusable `domid`s via `@dispvm` calls) is DoS-only.
> - **`S1B-01` (`XEN_DOMCTL_bind_pt_irq` / `unbind_pt_irq` `u.pci.device` & `u.pci.intx` OOB bit-write):** Confirmed in source (`16-opus-review-s1b`) that a PCI-passthrough PV stubdomain (`sys-usb-dm`/`sys-net-dm`) passes `xsm_bind_pt_irq(XSM_DM_PRIV)` and `irq_access_permitted()` and, in release builds (`CONFIG_DEBUG=n`), flips bits up to `159` bytes from `hvm_irq->pci_intx.i` across a `116`-byte `struct hvm_irq` (`128`-byte `xmalloc` block) into the next Xen heap block's header and payload. Classified **"confirmed in source, no live security impact demonstrated"** (requires prior stubdomain QEMU compromise and IOMMU hardware not enabled in the nested lab).
> - **Upstream `4.19.6-7` (`XSA-543`) rebase note:** Qubes `qubes-vmm-xen` `4.19.6-7` (`0510-xsa543.patch`) now includes upstream `XSA-543`, which is the exact same fix as our earlier [`11327-01`](../../patches/verified/xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch); all 14 remaining `xen-qemu` patches + all `20` patches in `s1-xen-boot/` apply cleanly on `4.19.6-7`.

In plain English: (1) Qubes R4.3's custom non-reusable-`domid` Xen patch forgets to release `domctl_lock` when creating a domain fails, freezing all qube start/stop operations until reboot; (2) Xen `4.19`'s PCI interrupt binding hypercall (`bind_pt_irq`) omits bounds checks on `device` (`0..31`) and `intx` (`0..3`), allowing a compromised PCI stubdomain to corrupt adjacent Xen heap memory in release builds; and (3) `x86_emulate`, VT-d/AMD-Vi, `libelf`/`unlz4`/`libxenguest`, `pvgrub2`, and TrenchBoot `grub2` have 16 verified memory-safety and emulation bugs.

| | |
|---|---|
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, MEDIUM availability / source-confirmed Ring -1 bounds / boot hardening)** |
| **Sources tested** | `qubes-vmm-xen` `release4.3` (`4.19.6-7`, `9a0e6ec`), `qubes-linux-pvgrub2` (`main` & `release4.3`), `qubes-grub2` (`release4.3` `00e34f1`) |
| **Verification** | Throwaway nested Xen `4.19` live hang -> clean error proof (`S1-01`), GCC (release & debug) + Clang `-Werror` builds of `xen/xen.gz`, `libxenguest.so`, `grub-i386-xen_pvh.bin`, and `test_x86_emulator`, CPU-differential `x86_emulate` harness (`4` diffs vs hardware pre-fix -> `0` post-fix), and `18/18` ASan/UBSan/LSan pre-fix FAIL -> post-fix PASS suites |
| **Hostile reviews** | [`01-gemini-review-s1-xen-boot.md`](../../verification/verified-patches/saturation/reviews/01-gemini-review-s1-xen-boot.md) & [`16-opus-review-s1b-xen-15patches.md`](../../verification/verified-patches/saturation/reviews/16-opus-review-s1b-xen-15patches.md) (`claude-fable-5-2` review unavailable) |
| **Verified patches** | [`patches/verified/saturation/s1-xen-boot/`](../../patches/verified/saturation/s1-xen-boot/) (`20` patch files) |

## Summary of verified fixes

1. **`S1-01` (`qubes-vmm-xen-r43-1011-domctl-lock-leak.patch` & `xen-4.19-domctl-createdomain-lock-leak.patch`):** Breaks out through `domctl_lock_release()` instead of `return -EINVAL` / `-ENOMEM` / `-EEXIST` in Qubes R4.3 patch `1011`'s `XEN_DOMCTL_createdomain` path (`dom0` lockup eliminated in live nested-Xen test).
2. **`S1B-01` (`0012-x86-passthrough-validate-PCI-device-intx-bounds-and-.patch`):** Rejects `u.pci.device > 0x1f` or `u.pci.intx > 3` for non-hardware domains in `pt_irq_create_bind()` and `pt_irq_destroy_bind()` (matching `XEN_DMOP_set_pci_intx_level`) and bounds-checks `machine_gsi < d->nr_pirqs` / `irq <= 0`.
3. **Hypervisor `x86_emulate`, VMX/SVM, & VT-d/AMD-Vi (`0001`–`0008`, `0013`):** Fixes AMD-Vi IVRS-aliased MSI/HPET NULL dereference (`0001`), VMX `vpid=0` skipped `INVEPT` (`0002`), VT-d primary fault register / RMRR / OOM / quirk bounds (`0003`–`0005`, `0013`), `FEMMS` lazy-FPU `get_fpu()` on AMD 3DNow! (`0006`), 32-bit `VPCMPESTRM`/`VPCMPESTRI` `VEX.W` hardware mismatch (`0007`), and SVM OSVW shift-by-64 UB (`0008`).
4. **Bootloaders & `libelf`/`lz4`/`libxenguest` (`S1-02`, `S1-03`, `0009`–`0011`, `0014`–`0015`):** Fixes `pvgrub2` `kern/xen/cmdline.c` OOM NULL write, memory leak, and 32/64-byte word-boundary `grub_fatal()` (`S1-02`); fixes Intel TXT ACM processor-list OOB read in `qubes-grub2` TrenchBoot `acmod.c` (`S1-03`); and hardens `libelf` unaligned loads/overflows, `lz4`/`unlz4` bounds *(noting `unlz4`'s output-size-driven decoder limit in commit message)*, and `libxenguest` inflate/restore bounds.

## Am I affected? & Workaround (for `S1-01` `@dispvm` `domid` exhaustion)

```bash
# In dom0: check highest allocated domid since boot (exhausts at 32,751 on R4.3):
xl list
```

Default Qubes 4.3 ships nine `@anyvm @dispvm allow` rules (`VMShell`, `VMExec`, `OpenInVM`, `OpenURL`, `StartApp`, `GetImageRGBA`, `PdfConvert`, etc.). To prevent an untrusted qube from churning disposable `domid`s without confirmation before patching, clear its `default_dispvm` (`qvm-prefs untrusted default_dispvm ""`) or add `* * untrusted @dispvm ask` in `/etc/qubes/policy.d/30-user.policy` (`qubes-policy-lint /etc/qubes/policy.d/30-user.policy`).
