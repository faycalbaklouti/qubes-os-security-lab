# EXP-U60: Audited Surfaces Verified Clean or Non-Applicable

Checked 2026-12-15 12:45 UTC across `QubesOS/qubes-vmm-xen` (`release4.3` `9a0e6ec386ae`, `main` `9b0525df4bcc`), `QubesOS/qubes-linux-kernel` (`main` `869282a`, `stable-6.18` `bca48be`, `stable-6.12` `5c1ab40`), `QubesOS/qubes-secpack` (`808dbca88743`), `xen.git` (`staging` `217b999d4264`), `libvirt` (`10.5.0`, `12.8.0`), `qubes-core-admin` (`fb2b66d8`), `qubes-core-libvirt` (`7f44946`), `yum.qubes-os.org`, and bare-metal R4.3.2 (`perf3bm`, `boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd`, KSM off).

## 1. `qubes-linux-kernel` 7.3.9 (and 6.18.68 / 6.12.122) XSA-544 and XSA-546 reverts — VERIFIED SAFE

The reverts of `Apply XSA-544 patches` and `Apply XSA-546 patch` on `main` (`18a5b15`, `0e2a15b`, merged in `869282a` for kernel `7.3.9`), `stable-6.18` (`3c5360d`, `ada3d61`, merged in `bca48be` for `6.18.68`), and `stable-6.12` (`7a05b74`, `5d1d6b9`, merged in `5c1ab40` for `6.12.122`) do **not** drop any fix. All four December 2026 Linux Xen advisories (XSA-544, XSA-545, XSA-546, XSA-547) are already included upstream in all three stable tags, confirmed by both commit log and `git apply --cached --check -R` returning `REVERSE-OK` for all five patch files:

| Kernel tag | Commit | XSA-544 1/2 (`xen/events`) | XSA-544 2/2 (`xen/blkback`) | XSA-545 (`xen/pciback`) | XSA-546 (`xen-netback` multicast) | XSA-547 (`xen-netback` hash) |
|---|---|---|---|---|---|---|
| `v7.3.9` | `d88db0afbbce` | `5c1bc78775` (REVERSE-OK) | `17982623c0` (REVERSE-OK) | `6e96eea17a` (REVERSE-OK) | `5b8278bd00` (REVERSE-OK) | `3aa9fd6ae6` (REVERSE-OK) |
| `v6.18.68` | `a3c82e3f4eda` | `32f2d674c0` (REVERSE-OK) | `2f5d0c6f88` (REVERSE-OK) | `9c77dbde5e` (REVERSE-OK) | `9d9c2bcfca` (REVERSE-OK) | `b3ac1cb3df` (REVERSE-OK) |
| `v6.12.122` | `d55bde465369` | `16c47eb5ad` (REVERSE-OK) | `fe8d74082f` (REVERSE-OK) | `97fed5b967` (REVERSE-OK) | `74f80df37c` (REVERSE-OK) | `a030d0a7f5` (REVERSE-OK) |

## 2. Advisories verified non-applicable to Qubes OS R4.3 and R4.4

- **XSA-533 (`CVE-2026-119785`, `tools/9pfsd/io.c`):** Requires C xenstore running as a stubdomain with live update via `xen-9pfsd` (Xen 4.21+ live-update path). Qubes builds `xen.spec.in` with `%define build_stubdom 0`, enables `xenstored.service` in dom0, and runs `/usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid` (verified on `perf3bm`). Although `/usr/libexec/xen/bin/xen-9pfsd` is packaged in `xen-runtime` (and `io.c` has the overlapping `memcpy` in both 4.19.6 and 4.22.0), no Qubes unit or tool invokes it, and upstream impact is DoS-only.
- **XSA-536 (`CVE-2026-119784`, `tools/helpers/init-dom0less.c`):** Arm-only `dom0less` helper. Qubes OS R4.3 and R4.4 target x86_64 only; `xen.spec.in` has zero `dom0less` entries and `init-dom0less` is absent on `perf3bm`.
- **XSA-539 (`CVE-2026-119788`, `tools/libs/light/libxl_genid.c`):** Requires x86 HVM guests configured with VM Generation ID (`ms_vm_genid="generate"`). Both `libvirt` `10.5.0` (R4.3, `src/libxl/libxl_capabilities.c:692`) and `libvirt` `12.8.0` (R4.4, `src/libxl/libxl_capabilities.c:702`) explicitly set `domCaps->features[VIR_DOMAIN_CAPS_FEATURE_GENID] = VIR_TRISTATE_BOOL_NO` and never reference `ms_vm_genid`. `qubes-core-admin`, `qubes-core-libvirt`, and `qubes-core-admin-linux` have zero `genid` references. Unreachable through Qubes or libvirt.
- **XSA-541 (`CVE-2026-142562`, `xen/arch/arm/mm.c`):** Arm-only `replace_grant_host_mapping()` bug. Qubes OS R4.3 and R4.4 are x86_64-only.

## 3. Default configurations verified mitigated / unaffected for conditional advisories

- **XSA-534 (`CVE-2026-142561`) on standard Qubes hosts:** Both `release4.3` and `main` Xen configs set `# CONFIG_DEBUG is not set` and `# CONFIG_BIGMEM is not set`. `mapcache_domain_init()` (`xen/arch/x86/domain_page.c`) skips PV mapcache creation unless host RAM exceeds the 5 TiB directmap range. All AMD hosts, all Meltdown-immune Intel CPUs (XPTI disabled, verified on `perf3bm`), and all Intel hosts with <= 5 TiB RAM are unaffected.
- **XSA-540 (`CVE-2026-142560`) on default Qubes hosts:** Both `release4.3` and `main` apply `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`#define GNTTAB_MAX_VERSION 1`), enforcing XSA-540's mitigation (`gnttab=max-ver:1`) by default. Verified live on `perf3bm`: `xl info` reports `gnttab-v1` only.

## 4. Linux drivers check for the eight 15 December advisories

Checked `xsa.json` and all eight advisory texts: zero of XSA-533, 534, 536-541 name Linux kernel drivers or include Linux patches. All twelve official patch files target `project: "xen"`.
