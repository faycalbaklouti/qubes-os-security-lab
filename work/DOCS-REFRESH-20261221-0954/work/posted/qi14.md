### Qubes OS release

Qubes OS R4.3, `xen-hypervisor 4.19.6-9.fc41`

### Brief summary

The kernel of an x86 PV domain can crash Xen and reset the host with a grant-table cache flush of one byte at a non-zero offset in its own page. In Qubes OS this means a qube switched to `virt_mode=pv` (not the default) or an HVM qube's PV stub domain after a QEMU compromise. HVM and PVH guests can't reach this operation. Xen 4.19 flushes a whole page starting at the given offset, so the flush runs into the next page of Xen's direct map. The crash needs a guest that owns the last page of a RAM region whose next page Xen doesn't map. I don't know which real hosts have that layout. I reproduced the crash with the shipped R4.3 hypervisor binary in KVM with OVMF and S3 enabled. No security impact demonstrated.

For the user, a compromised PV qube or stub domain can reset the whole machine.

### Steps to reproduce

Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md

The proof runs `poc/lab/run_one.sh` with four XTF PV test guests:

- `exp-u67-ver-cflush-blind`
- `exp-u67-ver-cflush-low31`
- `exp-u67-ver-cflush`
- `exp-u67-ver-cflush-ctl`

### Expected behavior

Xen keeps running and either rejects the flush or confines it to the guest's page.

### Actual behavior

Xen takes a `FATAL PAGE FAULT` and the host resets.

### Additional information

Upstream Xen fixed this for 4.21 and later with 5642a6055c ("x86/gnttab: do not implement GNTTABOP_cache_flush"). The fix is on stable-4.21, stable-4.22 and staging, but not on stable-4.19 or stable-4.20. R4.4 is unaffected because it uses Xen 4.22.

I rebuilt 4.19.6-9 with 5642a6055c backported. The same call returned `-ENOSYS` and Xen kept running. Backport diff: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__gnttab-cache-flush-page-overrun/backport-5642a6055c-to-4.19.6-9.diff

I reported this publicly to security@xenproject.org on 18 Dec 2026.

All runs used KVM with an Ubuntu dom0 kernel. I didn't test on real hardware or with a Qubes dom0.

No workaround known. Not running qubes in `virt_mode=pv` removes the PV-qube path, but every HVM qube still has a PV stub domain.

Written with AI assistance: AI ran the tests and built the backport, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.
