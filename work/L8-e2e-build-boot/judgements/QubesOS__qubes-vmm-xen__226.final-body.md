On R4.3, a failed `XEN_DOMCTL_createdomain` leaves Xen's `domctl_lock` held, so every later locked domctl (`xl`, `qvm-start` and so on) hangs until reboot. It happens after the 32,751 domain IDs run out, or on a request with an explicit domain ID.

The cause is in patch 1011: its three error paths `return` from `do_domctl()` instead of leaving through the normal unlock path. This PR sets `ret` and uses `break` there. Only the 1011 patch file changes. It targets `release4.3` only: on `main` the logic moved to `domid_alloc()`, and `do_domctl()` already handles its failure with `break`.

| Test | Before | With this PR (`efc337f`) |
|---|---|---|
| Nested Qubes OS 4.3.2 dom0 booted on the built RPMs: `createdomain(domain=123)`, then a locked `createdomain` | `-EINVAL`, then the next `createdomain` never returns (the session gave up after 90 s) | `-EINVAL`, then `createdomain` -> `0 (d1)` and `destroydomain(d1)` -> `0` |
| Same dom0 right after: create, start, `qvm-run` and shut down a test qube | not run (the session was already stuck on the lock) | qube runs as d2, `qvm-run` prints its kernel and Xen version, shutdown and removal succeed |
| Nested Xen with a minimal PV dom0: 32,752nd `createdomain`, then a locked `createdomain` | `-ENOMEM`, then no return within 20 s (both shipped `4.19.6-7.fc41` and a rebuild of `9a0e6ec`) | `-ENOMEM`, then the next call returns `-ENOMEM` right away |

"Before" in the first two rows is the RPM set built from `release4.3` (`9a0e6ec386ae`).

How it was tested (KSM was on in the host that runs both nested setups):

1. Built `xen-hypervisor`, `xen-libs`, `xen-runtime` and `xen-licenses` 4.19.6-7 RPMs from `release4.3` (`9a0e6ec386ae`) and from this PR (`efc337f0f399`). Installed each set in a nested Qubes OS 4.3.2 dom0 (Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`), rebooted, and ran a small probe (`probe226.c`) that issues the domctls through `/dev/xen/privcmd`. On the PR boot, a test qube from `fedora-44-xfce` then went through `qvm-create`, `qvm-start`, `qvm-run`, `qvm-shutdown --wait` and `qvm-remove`. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f6a22c2fc92eb240113d6f393cae928f98a0f1ad/proofs/QubesOS__qubes-vmm-xen__226/README.md
2. Booted the shipped `xen-hypervisor-4.19.6-7.fc41` binary (copied from a bare-metal Qubes OS 4.3.2 machine, `rpm -V` clean), a rebuild of `9a0e6ec`, and `9a0e6ec` plus this PR under QEMU/KVM with a minimal PV dom0, and ran both triggers (explicit domain ID and 32,752-domain exhaustion) from a probe program. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354/README.md

Not tested: no bare-metal machine was booted on the patched hypervisor. The 32,752-domain case came from the probe, not from 32,752 qubes started through `qubesd`. On the stock RPM boot the qube lifecycle was not tried, since the lock was already stuck.

All 80 patches apply with `-F0`, and the RPMs build with the R4.3 `config`.

<details>
<summary>Before: Qubes OS 4.3.2 dom0 on stock release4.3 RPMs (9a0e6ec386ae), the probe never returns</summary>

Commands (from the script echoed in the raw log):

```text
rpm -q xen-hypervisor
xl info | grep -E "xen_version|xen_extra|compile_date"
xl list
timeout 8 ./probe226
timeout 5 xl list
```

Output:

```text
boot_id: c5834f6e-6977-4f96-bd5b-8f55b5a41a42 hostname: dom0
xen-hypervisor-4.19.6-7.stock.9a0e6ec386ae.fc41.x86_64
xen_extra              : .6
xen_version            : 4.19.6
cc_compile_date        : Sat Dec 12 09:54:25 UTC 2026
Baseline xl list BEFORE calling XEN_DOMCTL_createdomain(domain=123):
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     8     r-----     103.1
1) XEN_DOMCTL_createdomain(explicit domain=123, iface=0x17) -> ret=-1 errno=22 (Invalid argument)
2) Lock-free XEN_DOMCTL_getdomaininfo(dom0) -> ret=0

TIMEOUT waiting for __END_36ff5ce8a1__
```

Step 3 (the locked `createdomain`) never printed. Even `timeout 8` did not return, so the probe was stuck inside the hypercall, and the session runner stopped waiting after 90 s.

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f6a22c2fc92eb240113d6f393cae928f98a0f1ad/proofs/QubesOS__qubes-vmm-xen__226/e2e-pr226-live-xen-reboot.log
</details>

<details>
<summary>After and regression: same dom0 on the PR's RPMs (efc337f0f399), probe completes and a test qube runs</summary>

Commands (the script runs under `set -euo pipefail`, so a failing `qvm-*` command would have stopped it):

```text
rpm -q xen-hypervisor
xl info | grep -E "xen_version|xen_extra|compile_date|changeset"
./probe226
xl list
qvm-create --template fedora-44-xfce --label red --property netvm="" --property memory=450 --property maxmem=700 --property qrexec_timeout=300 test-qube
qvm-start test-qube
xl list
qvm-run -p test-qube "uname -r && cat /sys/hypervisor/version/extra" < /dev/null
qvm-shutdown --wait test-qube
qvm-remove -f test-qube
```

Output (Xen boot banner trimmed, the test qube's lab name replaced by `test-qube`):

```text
boot_id: e11bf3c0-1aa7-4c25-9ad8-fa12cc354b9a hostname: dom0
xen-hypervisor-4.19.6-7.pr226.efc337f0f399.fc41.x86_64
xen_extra              : .6
xen_version            : 4.19.6
xen_changeset          : 
cc_compile_date        : Sat Dec 12 09:27:38 UTC 2026
(XEN) Xen version 4.19.6 (@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Sat Dec 12 09:27:38 UTC 2026
(XEN) build-id: d48d67b0d6b9cf31bcc8bf4031dd00d7cc40182c
1) XEN_DOMCTL_createdomain(explicit domain=123, iface=0x17) -> ret=-1 errno=22 (Invalid argument)
2) Lock-free XEN_DOMCTL_getdomaininfo(dom0) -> ret=0
3) Locked XEN_DOMCTL_createdomain(auto) -> ret=0 errno=0 (Success) allocated_domid=1
4) Locked XEN_DOMCTL_destroydomain(d1) -> ret=0
probe226 exit_code=0
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     8     r-----      94.4
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  4080     8     r-----     118.1
test-qube                                    2   450     2     r-----      62.5
6.18.64-1.qubes.fc41.x86_64
.6
```

The raw log also contains an unrelated `qubes-core-dom0-linux#251` check that ran on the same nested dom0 before this one: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f6a22c2fc92eb240113d6f393cae928f98a0f1ad/proofs/QubesOS__qubes-vmm-xen__226/e2e-pr226-live-xen-reboot.log
</details>

<details>
<summary>Domain ID exhaustion: 32,752nd createdomain on shipped 4.19.6-7.fc41 (lock leaks) and with this PR (lock free)</summary>

Shipped `xen-hypervisor-4.19.6-7.fc41`, `probe=exhaust`:

```text
(XEN) Xen version 4.19.6 (mockbuild@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Fri Dec  4 04:44:15 UTC 2026
[probe] baseline XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] created+destroyed 28672 domains (last d28672, 8s)
(XEN) domctl: out of available domid values, reboot the system
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (11s)
[probe] after domid exhaustion: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
```

`release4.3` (`9a0e6ec`) plus this PR, `probe=exhaust`:

```text
(XEN) Xen version 4.19.6 (@[unknown]) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)) debug=n Sat Dec 12 12:22:17 UTC 2026
[probe] baseline XEN_DOMCTL_getdomaininfo(0) -> 0
[probe] created+destroyed 28672 domains (last d28672, 6s)
(XEN) domctl: out of available domid values, reboot the system
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (8s)
[probe] after domid exhaustion: lock-free XEN_DOMCTL_getdomaininfo(0) -> 0
(XEN) domctl: out of available domid values, reboot the system
[probe] after domid exhaustion: locked XEN_DOMCTL_createdomain -> -12 (d65535)
[probe] after domid exhaustion: RESULT domctl lock free (locked domctl completed)
```

The intermediate progress lines (every 4,096 domains) are left out here. Full logs, including the rebuilt-stock run and the explicit-domid runs: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/dea665bf92126e1ef60cc28555806bb69fbb4b59/proofs/QubesOS__qubes-issues__11354/logs
</details>

Fixes QubesOS/qubes-issues#11354

Written with AI assistance.
