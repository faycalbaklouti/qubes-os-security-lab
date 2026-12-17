# LAB-HOST-UPDATE-20261217: perf2bm dom0 update (in progress)

**State at 2026-12-17T03:06Z: waiting for a quiet window on perf2bm. No dom0 change has been made yet.**

The update and reboot wait until no other lane's e2e- qubes are running and nobody holds `/root/e2e/LOCK`. Right now two lanes use the host:

- EXP-U73 runs the Whonix test qubes e2e-exp-u73-net, -gw and -ws, and steps dom0's clock under LOCK. Its brief is 4 to 5 hours, started 01:56Z.
- SG-S16-split-gpg-11398 starts and stops e2e-sg11398-* qubes and takes LOCK for its integration runs. It started 01:10Z.

The package update waits as well, not only the reboot. It changes the default VM kernel (qubes-prefs default-kernel) and the split-gpg dom0 package, which would change the environment of both running experiments in the middle of their arms.

A watcher on aws2 polls perf2bm every minute (`work/quietmon.sh`). It fires after three quiet polls in a row, meaning no other e2e- qube running, no lock held, no other lane's script or qvm command running, and no other lane's ssh session to the host. Then this lane takes LOCK, logs START in `/root/e2e/SWAP.log`, records the state and shows the final transaction before applying it.

## Transaction (dry run, 02:09Z, `--assumeno`)

The command is the one used for the 10 Dec update (dnf history 1), plus qubes-dom0-update's template exclude. perf2bm has no UpdateVM (`qubes-prefs updatevm` is empty) and its qubes have no network, so `qubes-dom0-update` can't run here.

`dnf5 --setopt=reposdir=/etc/yum.repos.d --enablerepo=qubes-dom0-security-testing --setopt=fedora.skip_if_unavailable=True --setopt=updates.skip_if_unavailable=True --exclude='qubes-template-*' --refresh upgrade`

| Package | Before | After | Repository |
|---|---|---|---|
| xen, xen-hypervisor, xen-libs, xen-runtime, xen-licenses, python3-xen | 4.19.6-7 | 4.19.6-9 (XSA-537, XSA-538 in -8; XSA-552 in -9) | security-testing |
| kernel, kernel-modules, kernel-devel, kernel-qubes-vm | 6.18.64-1, 6.18.51-1 | 6.18.66-2 added, both old ones kept | security-testing |
| qubes-gpg-split-dom0 | 2.0.87-1 | 2.0.89-1 | current |
| qubes-pdf-converter-dom0 | 2.2.1-1 | 2.2.2-1 | current |
| fwupd-qubes-dom0 | 2.0.16-3 | 2.0.16-4 | current |

The packages are already downloaded into dnf's cache, at 02:12Z.

## Before (02:01Z)

boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da, booted 10 Dec 11:31. KSM run=0, pages_shared=0, pages_sharing=0. Running: Xen 4.19.6-7 (build_id 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733, built 4 Dec) and dom0 kernel 6.18.64-1.qubes.fc41. qubes-core-dom0 4.3.53-1, kernel-latest not installed. The full record goes into the final summary.

## Boot safety

There is no out-of-band console, so the reboot works like this:

- **Xen -7 copy:** the upgrade overwrites `/boot/xen-4.19.6.gz` in place, because -7 and -9 use the same file name. Before dnf runs, the -7 hypervisor is copied to `/boot/prev-xen-4.19.6-7.fc41.gz`.
- **Fallback entry:** `/boot/grub2/custom.cfg` (sourced by 41_custom) gets an entry "previous Xen 4.19.6-7.fc41 and Linux 6.18.64-1". Kernels 6.18.64-1 and 6.18.51-1 keep their generated entries.
- **One-time trial boot:** GRUB's saved default becomes that fallback entry, and `grub2-reboot` boots the new top entry (Xen 4.19.6-9, Linux 6.18.66-2) once. If the new boot panics, Xen resets the machine. A manual reset (provider) also comes back on the old Xen and kernel.
- **After verification:** the saved default goes back to what the packages wrote.
- **Kernel evidence:** perf3bm is the same board (MX33-BS1-V1, Xeon E-2386G, X550 NICs). It has run dom0 kernel 6.18.66-2 since 15 Dec.
- **Hypervisor check:** `xl info` shows xen_version 4.19.6 and xen_extra .6 for both builds. The running hypervisor is identified by build_id instead: -9 ships 893686539984cf2275dd415f89754cb2c87dede0.

STATUS is written last, after the reboot is verified or if the host doesn't come back.
