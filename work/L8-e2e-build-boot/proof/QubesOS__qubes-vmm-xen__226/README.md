# End-to-End Proof: QubesOS/qubes-vmm-xen#226

PR head tested: `efc337f0f399a4e03fb4512f8fa8554d9cdbcef3` (base `release4.3`: `9a0e6ec386ae5e0960a63c665147bf8c67abe0b7`)

## Environment

- Nested Qubes OS 4.3.2 dom0 (`Xen 4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, 8 vCPU / 12 GiB QEMU/KVM lab, KSM on at L0)
- Full RPM sets built from `release4.3` base `9a0e6ec386ae` (`xen-hypervisor-4.19.6-7.stock.9a0e6ec386ae.fc41.x86_64` + `xen-libs` + `xen-runtime` + `xen-licenses`) and PR #226 head `efc337f0f399` (`xen-hypervisor-4.19.6-7.pr226.efc337f0f399.fc41.x86_64` + `xen-libs` + `xen-runtime` + `xen-licenses`), installed in `/boot/xen-4.19.6.gz` and booted in Qubes OS 4.3.2 dom0
- Probe binary: `probe226.c` (`XEN_DOMCTL_createdomain` with explicit `domain=123` -> contrast lock-free `XEN_DOMCTL_getdomaininfo(0)` -> locked auto-allocated `XEN_DOMCTL_createdomain(0xFFFF)` + `XEN_DOMCTL_destroydomain`)
- Companion bare-hypervisor proof covering both the explicit-domid (`-EINVAL`) and 32,752-domain exhaustion (`-ENOMEM`) paths on shipped Qubes `xen-hypervisor-4.19.6-7.fc41`: `proofs/QubesOS__qubes-issues__11354/README.md` (commit `dea665bf92126e1ef60cc28555806bb69fbb4b59`)

## Results

| Qubes OS 4.3.2 dom0 hypervisor boot | `XEN_DOMCTL_createdomain(domain=123)` | Follow-up locked `XEN_DOMCTL_createdomain(0xFFFF)` | Normal Qubes PVH guest lifecycle (`qvm-create` / `qvm-start` / `qvm-run` / `qvm-shutdown`) |
|---|---|---|---|
| Stock `release4.3` (`9a0e6ec386ae`) | `ret=-1 errno=22 (Invalid argument)` | **Hung indefinitely in hypercall** (`domctl_lock` leaked; did not return within 90 s) | Blocked once `domctl_lock` leaked (32,752-domain `-ENOMEM` trigger also verified in `dea665bf92`) |
| PR #226 (`efc337f0f399`) | `ret=-1 errno=22 (Invalid argument)` | `ret=0` (`allocated_domid=1`), `XEN_DOMCTL_destroydomain(d1) -> ret=0` | `qvm-start` booted PVH guest `d2` (`6.18.64-1.qubes.fc41.x86_64`), `qvm-run` succeeded, `qvm-shutdown --wait` clean |

## Scope Not Covered

The 32,752-domain exhaustion (`-ENOMEM`) trigger was verified in the companion nested-Xen run (`dea665bf92`, 11 s for 32,751 PV creates/destroys) rather than by starting 32,752 full Qubes VMs through `qubesd`. Bare-metal dom0 was not rebooted onto a custom hypervisor RPM.

## Raw Files

- `e2e-pr226-live-xen-reboot.log`
- `probe226.c`
