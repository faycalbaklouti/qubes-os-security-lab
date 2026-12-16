# Xen XSA-534 and XSA-540: unfixed in Qubes OS, but only very large Intel hosts or a non-default boot option are exposed

Security grounds for XSA-534: the attacker is a compromised 64-bit PV guest. On Qubes OS that is the stub domain that runs the device model of an HVM qube, or a qube whose `virt_mode` was set to `pv`. The Xen [advisory][x534] says that such a guest may infer the contents of host memory, including the memory of other qubes. The reason is that XPTI, the Meltdown protection of Xen, leaves part of the memory of Xen mapped. The precondition is rare: an Intel host that uses XPTI and has RAM above the 5 TiB address boundary.

Security grounds for XSA-540: the attacker is any compromised qube, on a host where the administrator turned grant tables version 2 back on with `gnttab=max-ver:2` on the Xen command line. Xen's [advisory][x540] says the qube can keep access to grant status pages after Xen frees them, which can lead to privilege escalation, a crash of the whole host and information leaks. Qubes OS turns grant tables version 2 off by default.

Both cross the boundary between qubes. No default install meets the precondition of XSA-540, and XSA-534 needs the rare hardware described above. This audit showed that both fixes are missing from R4.3 and R4.4, in the source and in the binaries, and that the defaults that protect a normal host are in place. Nothing was exploited.

| | |
|---|---|
| **Classification** | Folder `02`, LOW (`sec:low`). Real boundary breaks when the precondition holds. XSA-540 needs a non-default boot option and XSA-534 rare hardware, and Qubes OS [lists both][xsapage] as not affecting it. |
| **Affected** | R4.3 up to at least Xen 4.19.6-9 and R4.4 development builds up to at least 4.22.0-1.18, only on hosts that meet one of the preconditions above. |
| **How it was proven** | Both advisory patches apply to the Qubes source trees, except for one hunk of XSA-540 explained in the [proof record][proof]. Source, build configuration and binaries show the defaults: no `CONFIG_BIGMEM`, release builds, and grant tables limited to version 1. Read-only checks ran on a bare-metal R4.3.2 host with KSM off. Nothing was exploited. |
| **Verified fix** | None in a Qubes package yet. |
| **Upstream** | Xen [XSA-534][x534] and [XSA-540][x540]. Xen has both fixes on `staging` and on the staging branches for 4.19 to 4.22. |

See the [proof record][proof] for commands, logs and results for all eight advisories and the [audit notes][notes] for all findings.

## Impact

XSA-534: with XPTI, a 64-bit PV guest runs on minimal page tables, so that it can't learn other guests' data by speculation. But those page tables still map the mapcache, where Xen keeps short-lived mappings of pages from any owner. Qubes OS builds Xen in release mode without `CONFIG_BIGMEM`, so Xen maps pages below 5 TiB directly and uses the mapcache only above that boundary ([source][mapdomain], [build configuration][config]). So a host without RAM above that boundary has nothing to leak there.

XSA-540: only grant tables version 2 has status pages. When a qube switches back to version 1, Xen frees those pages, but the qube can keep access to them. Qubes patch 1015 limits grant tables to version 1 by default ([patch][p1015]). All three examined builds store that limit ([binary check][limit]). On both test systems, `xl info` lists only `gnttab-v1` ([log][xlinfo]).

## Am I affected?

For XSA-540, in dom0:

```sh
xl info | grep virt_caps
```

XSA-540 applies only if the line lists `gnttab-v2`. A default host lists only `gnttab-v1`, like the bare-metal host here:

```text
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1
```

For XSA-534, run these soon after boot, before `xl dmesg` loses the early Xen log:

```sh
xl dmesg | grep -A60 'RAM map:' | grep usable | tail -1
xl dmesg | grep XPTI
```

The first command shows the highest range of usable RAM. XSA-534 needs a range that ends at `0x50000000000`, the 5 TiB boundary, or higher. The second shows whether Xen uses XPTI. If it says `DomU disabled` and the Xen command line has no `xpti=` option, the CPU doesn't need XPTI, and XSA-534 doesn't apply. The bare-metal host printed this on 16 December ([log][dom0log]):

```text
(XEN)  [0000000100000000, 000000085fffffff] (usable)
(XEN)   XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)
```

## Workaround

For XSA-540, remove `gnttab=max-ver:2` from the Xen command line. In dom0, delete it from `GRUB_CMDLINE_XEN_DEFAULT="..."` in `/etc/default/grub`, then regenerate the GRUB configuration and reboot, as [WORKAROUNDS.md, section 15][wa] shows for other Xen options. Removing the option restores the version 1 limit. Only qubes that need version 2 break, and default qubes don't.

XSA-534 has no practical workaround on affected hosts. Xen's mitigation is to run no 64-bit PV guests, and on Qubes OS that would rule out every HVM qube, because its stub domain is one ([log][stubdom]).

## Verify the fix

After the reboot without the option:

```sh
xl info | grep virt_caps
```

The line should list `gnttab-v1` and no `gnttab-v2`. For XSA-534 nothing changes on a host without RAM above the 5 TiB boundary.

## Fix state

No Qubes package has either fix. On 15 December, Qubes OS patched only XSA-537, XSA-538 and XSA-552 in R4.3 Xen 4.19.6-8 and 4.19.6-9. The R4.4 branch `main` hadn't changed since 8 December ([log][fixstate]). The Qubes [XSA tracker][xsapage] lists both advisories as not affecting Qubes OS, which matches the default setup. Xen has both fixes on `staging` and on the staging branches for 4.19 to 4.22 ([log][upstream]).

Nothing was sent upstream: Qubes OS applies Xen's advisory patches itself, and its default setup isn't affected.

## What was not tested

- No host had RAM above the 5 TiB boundary, and no host was booted with `gnttab=max-ver:2`. Both cases come from the advisories, the source and the build configuration.
- No qube ran with `virt_mode` set to `pv`.
- No exploit was run, and the audit has no proof of concept.
- Only the R4.4 source, package and binary were checked.

[x534]: https://xenbits.xen.org/xsa/advisory-534.html
[x540]: https://xenbits.xen.org/xsa/advisory-540.html
[xsapage]: https://www.qubes-os.org/security/xsa/
[proof]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md
[notes]: ../../docs/audits/exp-u60-2026-12-15.md
[wa]: ../WORKAROUNDS.md#15-optional-cpu-side-channel-hardening-boot-options
[mapdomain]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/03-inspect-code.txt#L717-L738
[config]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/02-verify-trees.txt#L159-L161
[p1015]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/02-verify-trees.txt#L152-L157
[limit]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/09-binary-disasm.txt
[xlinfo]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/06-live-and-qubes-repos.txt#L15
[stubdom]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/11-stubdom-and-freshness.txt
[fixstate]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/fix-state-check.log
[upstream]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/02-verify-trees.txt#L24-L120
[dom0log]: ../../proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/fix-state-2026-12-16/dom0-commands.log

Models used: finding and first checks by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, verification by Gemini 4 Neon and Gemini 4 Carbon, the 16 December checks and this text by Claude Opus 5.5.

Written with AI assistance.
