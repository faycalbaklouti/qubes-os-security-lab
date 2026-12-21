### Qubes OS release

R4.3: `xen-hypervisor-4.19.6-9.fc41` from the current repository has the bug (the live run used `4.19.6-6.fc41`). The R4.4 development branch has the same code (qubes-vmm-xen `main` 9b0525d, Xen 4.22.0-1).

### Brief summary

A compromised QEMU in a stub domain can leave a freed host memory page mapped read-write in its HVM qube. That qube can then read and write the page after Xen gives it to another qube. The attacker controls the device-model calls that the stub domain may make against its own HVM qube, and no Qubes boot option or XSM rule blocks them. The attack first needs a QEMU compromise inside the stub domain, which wasn't demonstrated. Default installs run two such stub domains, `sys-net-dm` and `sys-usb-dm`.

This was shown live on Qubes OS 4.3.2 with the shipped Xen: `sys-usb` read and overwrote a marker in the memory of `sys-net`. Dom0 code execution was shown only with a dom0 test helper placing the freed page.

This breaks the stub-domain containment that Qubes OS relies on for HVM qubes.

### Steps to reproduce

The proof is in the [advisory](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md) and in two traces from live runs on Qubes OS 4.3.2 under KVM:

- before, with the shipped Xen: [trace 23](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt)
- after, with a patched Xen 4.19.6 build: [trace 33](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt)

The traces run `m501_remote` and `test_11325`.

### Expected behavior

Once Xen frees the legacy ioreq page, the HVM qube no longer has it mapped.

### Actual behavior

Xen frees the legacy ioreq page back to its heap while GFN `0xfeff0` stays mapped `p2m_ram_rw` in the HVM qube.

### Additional information

Xen hasn't fixed this as of 21 Dec 2026, and there is no XSA for it (the newest is XSA-552 of 15 Dec). `hvm_add_ioreq_gfn()` still adds the legacy ioreq page to the HVM qube's memory map without checking that the page is still allocated. `ioreq_server_get_info()` also still maps a legacy page on a server that is already enabled. This holds in staging at 4d908c5ec8 (18 Dec) and on stable-4.19 at f671f965a5, stable-4.20 at fd2ecf4e2b and stable-4.22 at 59e7e39179. Commit 1c07278d90 (11 Dec) only rejects special pages in `guest_remove_page()`. Commit fefe9682f9 (10 Dec) only adds a mapped-page check to `ioreq_send()`.

Qubes OS has no patch on qubes-vmm-xen `release4.3` (60777e8) or `main`. Qubes OS closed QubesOS/qubes-vmm-xen#227 on 10 Dec and will apply the official fix when there is one.

Xen's contributor guide treats a defect that needs "the privileges of a device-model or stub domain over its target domain" as an ordinary bug, "defence in depth: worth doing, in public". That rule is in section 5.1 of `AGENTS.md` in xen.git staging. Xen also can't take the [patch for Xen 4.19.6](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch), because it has no Signed-off-by from a real person (Stefano Stabellini on xen-devel, 15 Dec, msg01088).

The bug was reported to security@xenproject.org on 2 Dec, with a follow-up and a boot-tested patch on 10 Dec, and posted on xen-devel on 11 Dec (msg00877). Neither the security team nor xen-devel has answered as of 21 Dec.

No workaround is known: no Xen boot option or runtime setting avoids the bug.

Written with AI assistance: AI analysed the bug, ran the live tests and wrote the patch, and Claude Opus 5.5 wrote this text, which GPT 6.3 Astra reviewed.
