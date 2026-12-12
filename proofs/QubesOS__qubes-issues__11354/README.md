# qubes-issues#11354: domctl lock leak after a failed domain creation, re-run 2026-12-12

Issue: https://github.com/QubesOS/qubes-issues/issues/11354 (fix: QubesOS/qubes-vmm-xen#226, head `efc337f0f399a4e03fb4512f8fa8554d9cdbcef3`).

The Xen hypervisor that Qubes OS 4.3.2 ships (`xen-hypervisor-4.19.6-7.fc41`) leaves `domctl_lock` held when
`XEN_DOMCTL_createdomain` fails on an explicit domain ID (`-EINVAL`) or after the domain IDs run out (`-ENOMEM`).
The next domctl that takes the lock never returns. With the PR's change it returns and later domctls work.

## Result

| Hypervisor (booted in QEMU/KVM) | explicit domid: create, then a locked domctl | 32,752nd create, then a locked domctl |
|---|---|---|
| shipped Qubes `xen-4.19.6.gz` (from `xen-hypervisor-4.19.6-7.fc41`, signed RPM, `rpm -V` clean) | `-22`, then **no return in 20 s** | `-12`, then **no return in 20 s** |
| built from the 4.19.6-7 tree (release4.3 `9a0e6ec`) | `-22`, then no return in 20 s | `-12`, then no return in 20 s |
| same tree + PR #226 | `-22`, then create `0 (d1)` and destroy `0` | `-12`, then create `-12` again (returns) |

Key lines (`logs/before-shipped-4.19.6-7-*.log`, `logs/built-pr226-*.log`):

```text
# shipped 4.19.6-7
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] after explicit-domid create: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
(XEN) domctl: out of available domid values, reboot the system
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (11s)
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
# 4.19.6-7 + PR #226
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: locked XEN_DOMCTL_createdomain -> 0 (d1)
[probe] after explicit-domid create: XEN_DOMCTL_destroydomain(d1) -> 0
[probe] after explicit-domid create: RESULT domctl lock free (locked domctl completed)
[probe] after domid exhaustion: locked XEN_DOMCTL_createdomain -> -12 (d65535)
[probe] after domid exhaustion: RESULT domctl lock free (locked domctl completed)
```

## How it was run

- Environment: a throwaway QEMU/KVM guest on the AWS lab host (QEMU 8.2.2, `-smp 2 -m 2048`, no disks or network),
  booting the hypervisor under test with `dom0_mem=768M`. dom0 is a minimal PV Linux (the host's Ubuntu kernel
  `7.0.0-1018-aws` plus a busybox initramfs) that runs `probe/domctl-probe`, which issues the domctls directly through
  `/dev/xen/privcmd`. The Qubes toolstack (libxl, qubesd) is not involved. KSM was on in the AWS host (L0); the only
  timing involved is the probe's 20 s wait.
- Command: `probe/nested-run.sh <hypervisor> explicit|exhaust <log>` (`probe/init` is the initramfs `/init`).
- Shipped binary: `/boot/xen-4.19.6.gz` copied from the bare-metal Qubes OS 4.3.2 test machine
  (`rpm -qf`: `xen-hypervisor-4.19.6-7.fc41.x86_64`, signature key ID `1c3d9b627f3fada4`), gunzipped. Hashes in `BINARIES.sha256`.
- Source builds: Xen 4.19.6 with every patch of `qubes-vmm-xen` release4.3 `9a0e6ec` (4.19.6-7, the PR's base) applied,
  hypervisor only (`build-hypervisor.sh`: the Qubes `config` as `xen/.config`, `make prefix=/usr xen`) in a Fedora 41 container
  with `gcc-14.3.1-4.fc41` (the compiler the shipped binary reports). For the PR build, patch 1011 was swapped for the
  PR's version (`1011-stock.patch` -> `1011-pr226.patch`); the resulting source change is `pr226-effective-domctl.c.diff`.
  Build log: `logs/build.log`.

## Not covered

- No RPM was built and no Qubes system was booted with the patched hypervisor; this needs a reboot of a machine,
  and the shared labs and the bare-metal host are not rebooted for tests. The hypervisor-side behaviour does not depend
  on the dom0 userland.
- The domctls come from a test program, not from `xl`/libxl. The issue's two triggers (32,752 domain creations since boot,
  or a toolstack request with an explicit domain ID) were not produced through the Qubes toolstack.
