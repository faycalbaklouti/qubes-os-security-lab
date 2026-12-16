Starting, stopping or pausing any qube hangs until reboot once Xen refuses one domain creation on R4.3. This happens when Xen runs out of domain IDs (32,751 per boot) or a toolstack requests an explicit ID. The Qubes toolstack normally doesn't.

On these errors, patch 1011 returns from do_domctl() without releasing domctl_lock. Set ret and break instead to reach the normal unlock path. On main, do_domctl() already uses break on allocation failure.

<details><summary><strong>Testing and verification</strong></summary>

I built release4.3 4.19.6-8 with and without this commit and booted each build, plus the shipped xen-hypervisor-4.19.6-7.fc41, in a Qubes OS 4.3.2 dom0 in a virtual machine. On fresh boots, a dom0 test program triggered each failure, then waited 20 seconds for a locked createdomain. On the shipped and unpatched builds that call never returned, and on the unpatched build `qvm-start` then hung. With this commit it returned at once, and a test qube started, ran a command and shut down. I didn't test on bare metal, reach the ID limit through qubesd, exercise the -EEXIST path or build the merge with 4.19.6-9, whose XSA-552 patches don't touch domctl.c.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a6b3483864333de18368c838907fdddb780de9e/proofs/QubesOS__qubes-vmm-xen__226/README.md

</details>

<details><summary>Before: release4.3 rebuilt without this commit</summary>

```
./domctl-probe explicit
timeout 120 qvm-start <qube>
./domctl-probe exhaust
```

Each trigger ran on a fresh boot. The proof page has the full traces, including the shipped 4.19.6-7 runs.

```
-- xen-hypervisor-4.19.6-8.fc41.rcw2stock8.x86_64
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
qvm-start exit=124 (124 = still not started after 120 s)
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (5s)
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
```

</details>

<details><summary>After: release4.3 with this commit</summary>

```
./domctl-probe explicit
timeout 120 qvm-start <qube>
./domctl-probe exhaust
```

Each trigger ran on a fresh boot. The full traces, including the shipped 4.19.6-7 runs, are on the proof page.

```
-- xen-hypervisor-4.19.6-8.fc41.rcw2merge8.x86_64
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: locked XEN_DOMCTL_createdomain -> 0 (d1)
[probe] after explicit-domid create: XEN_DOMCTL_destroydomain(d1) -> 0
qvm-start exit=0 (124 = still not started after 120 s)
lifecycle: OK
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (5s)
[probe] after domid exhaustion: locked XEN_DOMCTL_createdomain -> -12 (d65535)
[probe] after domid exhaustion: RESULT domctl lock free (locked domctl completed)
```

</details>

Fixes QubesOS/qubes-issues#11354

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests, with no step checked by hand.
