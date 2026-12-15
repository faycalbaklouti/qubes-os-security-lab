# Kernels used by the GX-misc tests

The shared GX kernels `7.4.0-rc6-gxstock` / `7.4.0-rc6-gxpatched` are built with `CONFIG_KASAN=y` and do not boot
as Xen guests on Qubes OS 4.3.2 / Xen 4.19.6:

- PV (`smoke-kasan-gxstock/xl-dmesg-d1553.txt`): `d1553v0 Unhandled: vec 14, #PF[0002]` at
  `xen_start_kernel+0x4b`, `cr2=fffffbfff0a80fc2` (a KASAN shadow address), then `domain_crash`. The guest console
  stays empty.
- PVH (other lanes' qubes on the same host): triple fault in `xen_pvh_init`, `rax=dffffc...` (KASAN shadow offset).

So the tests use the same sources built with KASAN off (`build_nk.sh`; the only config change is KASAN and what
depends on it, `config-diff-vs-gx.config.txt`). Both kernels have identical configs apart from `LOCALVERSION`.

| Kernel | Source |
|---|---|
| `7.4.0-rc6-gxnkstock` | torvalds/linux `c7e6e95444f8ce006354c276220cbcf1948d086a` |
| `7.4.0-rc6-gxnkpatched` | `d6c58c1e348661eaee7801c45b444697946e2ab8` = base + xen-blkfront 1/2, 2/2, xen-blkback, xen-netfront, xen-netback, x86/xen discontig (`bdf9a1cc52b0`), xen/gntalloc (`d6c58c1e3486`) |

Built on an Ubuntu 24.04 host with gcc 13.3.0 (`make -j32 bzImage modules`), installed in dom0 as Qubes VM kernels
with `qubes-prepare-vm-kernel` (`install_nk.sh`, which unpacks into a staging directory) and selected per qube
with `qvm-prefs <qube> kernel <kver>`.

Both KASAN-free kernels boot as PV and PVH guests with qrexec working. As PV guests both log two warnings at boot,
unrelated to any of the patches:

```
WARNING: include/linux/pgtable.h:363 at xen_end_context_switch+0x4c/0x50, CPU#0: swapper/0/0
WARNING: include/linux/pgtable.h:320 at xen_start_context_switch+0x62/0x70, CPU#0: swapper/0/1
```
