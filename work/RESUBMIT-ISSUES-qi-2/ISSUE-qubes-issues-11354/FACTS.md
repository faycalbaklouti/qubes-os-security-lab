# Fact lists for the eight bodies (D1.1), with the source of each claim

Tracker = faycalbaklouti/qubes-os-security-lab. Snapshot = GITHUB-SNAPSHOT of 14 Dec 19:17 UTC. "PR fold 1" = the first `<details>` of the PR body in that snapshot. Every excerpt in a body was cut by script from the named file and line range; renamed strings are listed.

## #11354 (bug:mid, unchanged)

- Run: tracker dea665b `proofs/QubesOS__qubes-issues__11354/logs/before-shipped-4.19.6-7-exhaust.log` (Actual = lines 605-608). Shipped `xen-hypervisor-4.19.6-7.fc41` in QEMU, test program `probe/domctl-probe.c`: it creates and destroys domains until a creation fails, then a child makes one more `XEN_DOMCTL_createdomain` call and the parent waits 20 s.
- Steps: proof README "How it was run" and `probe/nested-run.sh` (usage: xen binary, mode, log; it expects `probe/nested/vmlinuz` and `probe/nested/initramfs.cpio.gz`, which are not in the folder); `probe/init` loads `/xen-privcmd.ko` and runs `/domctl-probe`.
- Expected (`-ENOMEM` again): `logs/built-pr226-exhaust.log` line quoted in the proof README ("locked XEN_DOMCTL_createdomain -> -12").
- Explicit domain ID: `logs/before-shipped-4.19.6-7-explicit.log` lines 598-600.
- IDs never reused: Qubes patch 1011 on release4.3 (`rover++`, no wrap). Every domain creation takes one.
- `main`: patch 1011 there changes `domid_alloc()` only (qubes-vmm-xen main); Xen RELEASE-4.22.0 `xen/common/domctl.c` leaves the `createdomain` case with `break` when `domid_alloc()` fails, so `domctl_lock_release()` runs. Read, not run: said in the body.
- What the PR tested (QubesOS/qubes-vmm-xen#226 body): explicit domain ID on a nested Qubes OS 4.3.2 dom0 with rebuilt RPMs (before and after, plus a qube lifecycle after); exhaustion in QEMU with a minimal PV dom0 (shipped binary, rebuild, rebuild plus the PR). Its third fold shows part of the same exhaustion log, so the fold here overlaps it; it stays because the issue claims this live result (D3.7).
- "I expect every later start or shutdown of a qube to hang": inference from the lock (creation and destruction take it); not run through libxl or qubesd (proof README "Not covered").
- Fold (cut by script, carriage returns removed): tracker dea665b `proofs/QubesOS__qubes-issues__11354/logs/before-shipped-4.19.6-7-exhaust.log`, lines 3-5, 596-609; a `[...]` line marks each gap. Nothing renamed.

## Round-3 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Lock statement and the expectation: QubesOS/qubes-vmm-xen#226 body ("a failed `XEN_DOMCTL_createdomain` leaves Xen's `domctl_lock` held, so every later locked domctl (`xl`, `qvm-start` and so on) hangs until reboot"); the lane tested only the next creation request (exhaust log lines 607-608).
- "With the fix, the next request returned `-ENOMEM` in the same QEMU test": proof README at dea665b, table row "same tree + PR #226" (`-12`, then create `-12` again) and its key line "[probe] after domid exhaustion: locked XEN_DOMCTL_createdomain -> -12 (d65535)" from `logs/built-pr226-exhaust.log`.
- Step 2 paths: `probe/nested-run.sh` reads `probe/nested/vmlinuz` and `probe/nested/initramfs.cpio.gz`; neither is in the proof folder.

## Round-4 changes (Claude Opus 5.5, 15 Dec 2026), with sources

- Steps: `probe/nested-run.sh` runs `qemu-system-x86_64 -enable-kvm` with the given hypervisor and `probe/nested/vmlinuz` plus `probe/nested/initramfs.cpio.gz` as modules; `probe/init` uses `/bin/busybox`, loads `/xen-privcmd.ko`, runs `/domctl-probe` and ends with `poweroff -f`. `probe/domctl-probe.c` includes `xenpub/xen.h` and `xenpub/domctl.h` ("symlink to <xen-src>/xen/include/public").
- PV dom0 kernel: proof README "How it was run" (the host's Ubuntu kernel plus a busybox initramfs).
- Explicit-ID run on Qubes OS: QubesOS/qubes-vmm-xen#226 table rows 1 and 2 ("the next `createdomain` never returns (the session gave up after 90 s)"; with the PR, a test qube went through create, start, `qvm-run`, shutdown and removal).

## Round-5 change (Claude Opus 5.5, 15 Dec 2026), with source

- Record link of the Qubes OS run of the explicit-ID case: tracker f6a22c2fc92eb240113d6f393cae928f98a0f1ad proofs/QubesOS__qubes-vmm-xen__226/README.md, table row "Stock release4.3 (9a0e6ec386ae) | ret=-1 errno=22 (Invalid argument) | Hung indefinitely in hypercall (domctl_lock leaked; did not return within 90 s)". The raw log of that run is named e2e-..., which the style checker rejects, so the body links the README.
