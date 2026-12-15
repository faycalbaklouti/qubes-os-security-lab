GX kernels: usage notes (GX-build, 12 Dec 2026)

WARNING: these two kernels are built with CONFIG_KASAN=y (generic, inline) and they do NOT boot as Xen
guests (PVH triple-faults in xen_pvh_init, PV page-faults in xen_start_kernel, both on KASAN shadow
addresses; see the SMOKE entries in READY). KASAN instruments early Xen boot code that runs before the
shadow is mapped. Use the KASAN-free rebuilds by GX-misc instead (GX-misc/knk/<variant>,
7.4.0-rc6-gxnk{stock,patched}). The notes below still describe where everything is and how it is installed.

Kernels
  variant   kernel release        qvm-prefs name         source commit
  stock     7.4.0-rc6-gxstock     7.4.0-rc6-gxstock      c7e6e95444f8ce006354c276220cbcf1948d086a (torvalds/linux)
  patched   7.4.0-rc6-gxpatched   7.4.0-rc6-gxpatched    d6c58c1e348661eaee7801c45b444697946e2ab8

Patched = stock + these commits (git am of G-linux-rfc/kits, in this order):
  c759eba447fc00c72dd43466c33a7b35804b7afe xen-blkfront: do not set up the rings of a closed device again   (kits/xen-blkfront/0001)
  5d8bc89954df6858e68f21f7f6f9b057fdee18dc xen-blkfront: do not connect a device again after an error      (kits/xen-blkfront/0002)
  c9a021298b99cdc60fdbb09aeb09a9dd8dfc2dd1 xen-blkback: mark a ring active only after it was set up       (kits/xen-blkback/0001)
  d893592f07c5f126c633ac3b2c2010d5c568a1a9 xen-netfront: do not read RX responses twice                   (kits/xen-netfront/0001)
  b7f52edfc22fc17aa2401d6da7fe3798caaf6ab9 xen-netback: check the control ring producer index             (kits/xen-netback/0001)
  bdf9a1cc52b04602b7b48fad66e89f0f161610c7 x86/xen: free the unused discontig frames array with its own order (kits/xen/0001)
  d6c58c1e348661eaee7801c45b444697946e2ab8 xen/gntalloc: fix page leak and gref_size underflow in add_grefs() (kits/xen/0002)
All seven applied cleanly (logs/git-am.log).

Source
  GX-kernels/src          clone of torvalds/linux (depth-1 fetch of c7e6e95444f8; the reference repo
                          /srv/qubes-lab/tcb/linux-6.18 does not contain that commit), branch stock
  GX-kernels/src-patched  git worktree, branch patched
  Keep both: the build/ dirs below point at them.

Config (identical for both; LOCALVERSION from the environment: -gxstock / -gxpatched)
  GX-kernels/config/gx.config       final .config
  GX-kernels/config/config-base, config-qubes   from QubesOS/qubes-linux-kernel e5a69ec5ac2d (origin/main, 7.3.7-2)
  GX-kernels/config/config-gx       additions: KASAN (generic, inline, vmalloc), DEBUG_VM, KPROBES,
                                    DEBUG_KMEMLEAK (default on, pool 40000), DWARF5 + DEBUG_INFO_REDUCED,
                                    BTF off, XEN_PV/PVH=y, xen blk/net front+back, gntdev, gntalloc, loop =m
  Merged with scripts/kconfig/merge_config.sh -m, then olddefconfig (scripts/mkconfig.sh checks every
  requested option survived). MODULE_SIG stays on (selected by the Qubes config), key type RSA,
  MODULE_SIG_FORCE off, so unsigned out-of-tree modules load (taint E).
  Built on aws with gcc 13.3.0, nice -n 19, -j12 (scripts/build.sh, logs/build-*.log).

Files per variant (GX-kernels/<variant>/)
  vmlinuz-<kver>          bzImage
  System.map-<kver>, config-<kver>, KVER, SHA
  staging/lib/modules/<kver>/   installed module tree (stripped, uncompressed, depmod done)
  build/                  O= build dir pruned for external modules: .config, Module.symvers, include/,
                          arch/x86/include/generated, scripts/, tools/objtool/objtool, certs/signing_key.pem,
                          vmlinux (with reduced debug info, for symbolizing), System.map. ~520 MB each.

Out-of-tree module build
  make -C /srv/qubes-lab/runs/completion-20261212/GX-kernels/<variant>/build M=$PWD modules
  Tested with a hello-world module (scripts/hello): vermagic "7.4.0-rc6-gx<variant> SMP preempt mod_unload".
  Optional signing: <variant>/build/scripts/sign-file sha512 <variant>/build/certs/signing_key.pem \
                    <variant>/build/certs/signing_key.x509 foo.ko

Installed on perf2bm (dom0, boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da)
  /var/lib/qubes/vm-kernels/7.4.0-rc6-gxstock/   {vmlinuz, initramfs, modules.img}   12:48Z
  /var/lib/qubes/vm-kernels/7.4.0-rc6-gxpatched/ {vmlinuz, initramfs, modules.img}   12:55Z
  How: tar of lib/modules/<kver> + boot/vmlinuz-<kver> copied to /root/e2e/GX-build/, then
  /root/e2e/GX-build/install-kernel.sh <kver> (under flock /root/e2e/LOCK): extract to /, chmod -R go-w and
  chown root (vm-modules-genfs rejects group-writable inodes; the first stock attempt failed on that),
  qubes-prepare-vm-kernel <kver>, then rm -rf /lib/modules/<kver> /boot/vmlinuz-<kver>. Verified: no gx
  entries left in /lib/modules or /boot; the tars were deleted. Logs: /root/e2e/GX-build/install-<kver>.log.
  dom0 state before: GX-kernels/host-state-before.txt (vm-kernels had 6.18.51-1.fc41 and 6.18.64-1.fc41).
  KSM in perf2bm dom0: off (/sys/kernel/mm/ksm/run = 0).

Point a qube at a kernel
  qvm-prefs <qube> kernel 7.4.0-rc6-gxstock      (or 7.4.0-rc6-gxpatched)
  qvm-prefs <qube> virt_mode pv                  (PV; default for AppVMs is PVH)
  qvm-prefs <qube> kernel ''  /  --default kernel   to go back.

Smoke test
  /root/e2e/GX-build/smoke.sh <kver> (throwaway e2e-gx-smoke, PVH then PV, kasan/kmemleak/modprobe/insmod
  checks, removes the qube) was prepared but not run by GX-build; GX-blk and GX-misc found both modes fail
  to boot (READY). Not used.

Removal at the end (after ALL GX lanes are done; GX-build does not do it)
  on perf2bm: flock /root/e2e/LOCK rm -rf /var/lib/qubes/vm-kernels/7.4.0-rc6-gxstock \
                                         /var/lib/qubes/vm-kernels/7.4.0-rc6-gxpatched
  first make sure no qube still uses them: qvm-ls --raw-data --fields NAME,KERNEL | grep gx
  then compare ls /var/lib/qubes/vm-kernels and qvm-ls with host-state-before.txt.
  /root/e2e/GX-build/ (scripts, logs, hello-*.ko) can go too.
