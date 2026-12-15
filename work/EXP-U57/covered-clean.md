# EXP-U57 covered-clean: what held up

Lane EXP-U57, Claude Opus 5.5, 15 Dec 2026. Bare metal: perf3bm (Xeon E-2386G, family 6 model 0xa7 stepping 1, `smt=off`, KSM off in dom0 on every boot), `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, dom0 kernel 6.18.66-2.qubes.fc41, VM kernel 6.18.66-2.fc41, template `fedora-44-xfce`. Source: Xen 4.19.6 as built for Qubes OS 4.3.2 (qubes-vmm-xen release4.3 `9a0e6ec`, baseline commit `ef003c89764b`) and upstream `RELEASE-4.22.0` (`d45d5687`). Line numbers in `source-review.md`.

| Surface | What was checked | Result | Why it holds |
|---|---|---|---|
| Eager FPU on (stock Intel family 6, Rocket Lake) | 18 XGETBV(1) runs over two stock boots (covert at 50/20/10/5 ms slots with sleeping and runnable senders, passive AVX2 and SHA-512) | 0 of 7,954,615,477 reads showed AVX state in use | `should_use_eager_fpu()` returns true for this model (unlisted family 6 model, `spec_ctrl.c:1033`); with `fully_eager_fpu` the full state is restored at every switch-in (`i387.c:222-235`) |
| Xen 4.22.0 FPU switching | source | no lazy mode on any CPU | `vcpu_restore_fpu()` restores `XSTATE_ALL` at every switch (`i387.c:175-187`, called from `domain.c:2136`); upstream 70a6abd2cd17 |
| Eager FPU cost | hypercall loops, 90 qrexec calls, five 1 GiB qrexec transfers, three qube starts, two qubes running AVX2 on one core, per boot | no consistent difference between eager on and off | the stock boots spread as wide as the eager-off boot |
| Lock hardening cost on qrexec, transfers, qube starts | as above, lock-harden boot against two stock boots | within the range of the two stock boots | medians 163.3 vs 159.4/161.7 ms (qrexec, stock HWP), 7063 vs 7089/6982 ms (starts) |
| Lock hardening setting | `xl dmesg` on every boot | `LOCK_HARDEN` listed only on the lock-harden boot; `HARDEN_LOCK` compiled in on all | `opt_lock_harden` defaults to false and patches out the barriers (`spec_ctrl.c:68`, `:2321-2322`) |
| `desired:35` against the frequency channel | 9 runs with the sleeping receiver, 2 with the averaging receiver, HDC on and off | near chance (25-33/64 in 8 runs, 42/64 in 1; 28 and 29/64) | the clock stayed at 3.43-3.45 GHz whether the sender was busy or asleep |
| HWP request restore | `xenpm get-cpufreq-para` before and after every change, all boots | identical after every restore | restored with `minimum:1 maximum:255 desired:0 energy-perf:128 act-window:0` |
| One-shot boots | GRUB `next_entry` with `/boot/grub2/custom.cfg` | every option applied to one boot only; `saved_entry` unchanged; no `custom.cfg` or `next_entry` left | `oneshot.sh clear` after each boot, checked in `cleanup.sh` |
| Host state at the end | `rpm -V`, GRUB env, HWP request, turbo, KSM, `xl list` | stock; only the vfat mode flag on `/boot/efi/EFI/qubes/xen-4.19.6.efi` (fmask=0077), no digest or size change | no package was changed |

Not covered here (needs hardware or a later lane): AMD Zen (lazy FPU is the default there on R4.3.2), Intel hybrid 12th to 15th generation CPUs (E-core L2 clusters; also unverified whether their leaf 0x1F enumerates a module level at all, since Linux derives the L2 cluster from leaf 4), power use under `performance` or `desired`, `desired` values other than 35, and the first record's shared-L3 run and nested boots, which this lane didn't repeat.
