# EXP-U3 summary: fwupd-qubes, HVM firmware, dom0 initramfs/kernel-install (R4.3.2)

Two confirmed bugs, both low priority. Neither crosses a qube boundary in shipped R4.3.2. Nothing was posted anywhere.

| # | Proposed tag | Component (version) | What breaks | Boundary | Default? | Evidence tier | PoC result |
|---|---|---|---|---|---|---|---|
| 01 | `[bug:low]` | `qubes-core-dom0-linux-kernel-install-4.3.26` `90-xen-efi.install` (unchanged on `qubes-core-admin-linux` `main`) | With efibootmgr 18 (shipped in R4.3.2 dom0) the plugin can't parse the `xen.efi` path, exits 0, and never adds new dom0 kernels to `xen.cfg`. Direct `xen.efi` boot setups silently keep the old kernel. | none (reliability; delayed dom0 kernel fixes) | No: only direct `xen.efi` boot (R4.0-era UEFI installs, manual setups); default GRUB/BIOS installs unaffected | Container harness with the real shipped script + real efibootmgr 18 output format from the bare-metal dom0 | Before: 2/3 formats FAIL. After: 3/3 PASS. Regression 3/3 identical. |
| 02 | `[bug:low]` (upstream fwupd) | upstream `fwupd` 2.1.1–2.1.10 and `main` `contrib/qubes` `_jcat_verification()`; **not** R4.3.2 (`fwupd-qubes-dom0-2.0.16-3`, patch 0011) | dom0 treats `jcat-tool verify` exit 0 as "signed", but jcat-tool never requires a signature; an UpdateVM can pass a SHA-256-only `.jcat` or point extra items/aliases at a genuine LVFS-signed file. Daemon re-check still blocks `refresh`; the experimental Heads path has no second check. | UpdateVM -> dom0 (only in the unshipped upstream code) | Not shipped by Qubes | Real libjcat 0.2.5 on the R4.3.2 dom0 + upstream function harness on an unpatched libjcat build | 3 bypass variants ACCEPTED by upstream code; shipped R4.3.2 check rejects forged input on the live dom0. |

Fix status: 01 has a 5-line awk patch (`finding-01/patch/`), tested before/after plus regression. 02's fix is Qubes' own patch 0011 (`finding-02/patch/`), already shipped and checked on the live dom0; a port to fwupd `main` was not written. Both still need the separate priority judge, the adversarial verifier, and (for 01) an end-to-end run on a direct `xen.efi` boot install (OVMF VM on aws4) before anything goes out.

## Clean surfaces (details in `covered-clean.md`)

The R4.3.2 fwupd-qubes path verifies signatures before parsing. Only OpenSSL's CMS parser sees an untrusted `.p7b`. The `.cab` is hash-bound to signed metadata before fwupd or `gcab` parse it. The fwupd daemon re-verifies and enforces anti-rollback. libxmlb, libjcat and gcab never see unverified UpdateVM bytes.

HVM firmware has no network boot path: the boot order is cdrom/hd, the stubdom carries no NIC option ROMs, OvmfXen has no stubdom NIC driver, and Qubes builds Xen tools with `--disable-ipxe --disable-rombios`.

In the initramfs, `qubes-pciback.sh` runs before udev coldplug, every USB host controller and USB storage driver is a module, and initramfs usbguard blocks everything except hubs and HID. USB block devices can't be assembled before LUKS unlock. Known gaps (SD readers, FireWire, Thunderbolt) are already tracked upstream.

GRUB 2.06-8 carries the Fedora 2025 filesystem CVE backports.

Duplicates avoided: tracker DOM0-BOM-04/06, advisory 32 (fwupd Heads/whonix, pciback), advisory 65 (GRUB ELF loader), qubes-issues #2055/#7886/#2454/#4353/#6620/#1673.
