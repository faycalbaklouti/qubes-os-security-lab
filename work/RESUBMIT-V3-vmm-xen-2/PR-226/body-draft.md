On R4.3, once one domain creation fails because Xen ran out of domain IDs or because a toolstack asked for an explicit domain ID, every later toolstack operation that takes Xen's domctl lock hangs until dom0 reboots. That covers starting, stopping and pausing qubes, and `xl` commands. Domain IDs run out after 32,751 allocations since boot, because patch 1011 never reuses an ID and every qube start, disposable and stubdomain gets one. Xen already logs "out of available domid values, reboot the system" at that point. The Qubes toolstack doesn't send explicit IDs in normal use.

Patch 1011 returns from do_domctl() on its three error paths: explicit domid, domids used up, and domid not free. That skips the release of domctl_lock at the end of the function, so Xen retries every later domctl that needs the lock forever. This change sets ret and breaks instead, so the normal unlock path runs. Only patch 1011 changes, and Marek's other lines in it stay as they are. main isn't affected: there the logic is in domid_alloc(), and do_domctl() handles its failure with break.

The branch is on release4.3 4.19.6-8 and merges cleanly into 4.19.6-9, whose only new patches (XSA-552) don't touch domctl.c.

<details><summary><strong>Testing and verification</strong></summary>

I built the RPMs from release4.3 4.19.6-8 with and without this commit, and booted each one, plus the shipped xen-hypervisor-4.19.6-7.fc41, in a Qubes OS 4.3.2 dom0 running in a virtual machine. On fresh boots, a test program in dom0 first triggered one of the two failures (explicit domain ID 5, or creating domains until the IDs ran out). It then tried a createdomain that takes the lock and waited 20 seconds. On the shipped and unpatched builds that call never returned, and on the unpatched build `qvm-start` of a qube then didn't finish within 120 s. With this commit the call returned at once, `qvm-start` worked, and a test qube was created, started, ran a command, shut down and was removed. I didn't boot on bare metal, didn't reach the ID limit through qubesd, didn't exercise the -EEXIST path and didn't build the 4.19.6-9 merge.

Proof: PROOF_URL

</details>

<details><summary>Before: release4.3 rebuilt without this commit</summary>

```
./domctl-probe explicit
timeout 120 qvm-start <qube>
./domctl-probe exhaust
```

Each trigger ran on a fresh boot. The full traces, including the shipped 4.19.6-7 runs, are on the proof page.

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
