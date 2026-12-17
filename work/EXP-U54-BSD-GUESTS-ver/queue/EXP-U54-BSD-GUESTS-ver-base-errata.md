Target: Nio692001/qubes-bsd-guests (new report; see channel note in manifest)

Title: openbsd-8 drop 1: base userland misses 7 OpenBSD security errata [sec:mid]

Form fields (if filed via the repository's "Bug" form instead of the Security tab private report form, as blank issues are disabled):
Guest: OpenBSD
Guest release or template version: qubes-template-openbsd-8 8.0.1-1 (agent 0.1.6.14, gui-agent 0.1.0.7, kernel <version>)
Area: Updates
Kind of qube: Template
Virt mode: HVM
Qubes OS version: 4.3.2
Hardware: bare-metal x86_64 host (Xeon E-2386G, Xen 4.19.6) and KVM test VM

--- text to post below this line ---

The drop 1 OpenBSD template ships an unpatched OpenBSD 8.0 base system from 7 October, although the release notes and README list "OpenBSD 8.0, errata up to 035". Only the Xen kernel carries those errata, leaving new qubes without nine userland patches, seven of which OpenBSD labels security fixes (`002_nsd`, `005_dbupdate`, `007_xlibs`, `010_xserver`, `011_zlib`, `015_libcasr`, `020_xfontlibs`).

Security grounds: the net qube or an on-path network attacker answering DNS queries can reach the unpatched libc stub resolver buffer overflow (`015_libcasr`), and a peer or qube supplying PNG, XPM, or X11 data can reach unpatched zlib and X library bugs (`011_zlib`, `007_xlibs`, `010_xserver`, `020_xfontlibs`) across the network or inter-qube boundary into the OpenBSD qube. Every qube created from drop 1 starts exposed before `syspatch` runs in the template, and two statically linked GUI helpers stay exposed even after `syspatch` runs. Shown: binary disassembly against OpenBSD's signed syspatches and live Qubes OS 4.3.2 runs before and after running `qubes.InstallUpdatesGUI`; no exploit was written or run.

| Check | Fresh drop 1 template | After `qubes.InstallUpdatesGUI` |
|---|---|---|
| `syspatch -l` / `syspatch -c` | 0 installed / 35 missing | 35 installed / 0 missing |
| `libz.so.7.2`, `libXpm.so.10.0`, `Xorg` | Oct 7 unpatched (`2e31a936...`, `3a790418...`, `dc8edd6c...`) | Patched (`4ec3a37d...`, `5f74302e...`, `26866ef0...`) |
| `qubes-img-rgba`, `qubes-set-monitor-layout` | Static, unpatched 011/007/015 (`ec53fe3e...`, `ff659b9c...`) | Unchanged (`ec53fe3e...`, `ff659b9c...`) |

Disassembly confirms unpatched `unpack_dname` (`015_libcasr`), `inflate`/`inflateSync` (`011_zlib`), and `xpmParseData`/`XRenderQueryFormats` (`007_xlibs`) in both the base shared libraries and the statically linked GUI helpers (`/usr/local/libexec/qubes/qubes-img-rgba`, used by `qubes.GetImageRGBA`, and `/usr/local/libexec/qubes/qubes-set-monitor-layout`).

dom0 also never alerts testers that patches are pending because `qubes_update_check` requires `/qubes-service/qubes-update-check` to equal `1`, which dom0 leaves unset by default (Linux qubes treat a missing key as on). Running `qubes.InstallUpdatesGUI` right after boot also fails (`rc=24`) until background `reorder_kernel` finishes.

Run `syspatch` in `openbsd/template/mkimg-tmplx-openbsd-rel.sh` before packing the image, and rebuild the static GUI helpers against patched libraries or link them dynamically. Until drop 2, clarify that errata 035 is kernel-only and put the template update first in `docs/TESTER-GUIDE.md`. Not tested: rebuilding the template or GUI agent package.

<details>
<summary>Before and after traces: binary disassembly and live Qubes OS 4.3.2 template update (0 to 35 patches, static helpers unchanged)</summary>

```
# Binary check against signed OpenBSD 8.0 syspatches (qubes-template-openbsd-8-8.0.1-1.noarch.rpm)
# 785 regular base files in /bin /sbin /usr/bin /usr/sbin /usr/lib /usr/libexec dated 2026-10-07; /var/syspatch empty
$ objdump -d --disassemble=unpack_dname img-libc.so.104.0 | grep -E '0x402|0x100'
     a5397: 49 81 f8 02 04 00 00  cmp    $0x402,%r8
$ objdump -d --disassemble=unpack_dname syspatch80-015_libcasr/usr/lib/libc.so.104.0 | grep -E '0x402|0x100'
     a5397: 49 81 f8 00 01 00 00  cmp    $0x100,%r8
$ objdump -d --disassemble=unpack_dname img-qubes-img-rgba | grep -E '0x402|0x100'
    1a76a7: 49 81 f8 02 04 00 00  cmp    $0x402,%r8
$ objdump -d --disassemble=unpack_dname img-qubes-set-monitor-layout | grep -E '0x402|0x100'
    145f17: 49 81 f8 02 04 00 00  cmp    $0x402,%r8
# inflate in img-qubes-img-rgba (2882 insns) lacks erratum 011 cmp $0x7,%r13d / ja before inflate_fast (patched: 2887 insns)
# xpmParseData in img-qubes-img-rgba (744 insns) matches unpatched Oct 7 libXpm (patched syspatch80-007_xlibs: 732 insns)
# XRenderQueryFormats in img-qubes-set-monitor-layout (531 insns) differs from patched syspatch80-007_xlibs (527 insns)

# Live Qubes OS 4.3.2 template (qubes-core-dom0-4.3.53, qubes-core-admin-client-4.3.36, Xen 4.19.6-7)
# Before qubes.InstallUpdatesGUI:
syspatch_l_before=       0
var_syspatch_before=       0
dom0_updates_available_before=UNSET
syspatch -c -> 001_ppp .. 035_pfafto (35 lines; userland security: 002_nsd 005_dbupdate 007_xlibs 010_xserver 011_zlib 015_libcasr 020_xfontlibs; reliability: 006_isakmpd 013_libressl)
SHA256 (/usr/lib/libz.so.7.2) = 2e31a93681362b560f789a605bbc0e64a512ccccdfff0b28f7a8cf881d5b8b67
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 3a7904185606cdb32a74240afcc6c6c5234523f83419c25b98c268c183c2d416
SHA256 (/usr/X11R6/lib/libX11.so.19.0) = 97a716400e2bf438d4ac8dff9df905bf3265a02706f4f6d733666434df3092a4
SHA256 (/usr/X11R6/bin/Xorg) = dc8edd6c700bd0a4bf1edd3c68bd6060513654494ad56ff16070e0a45033c0bf
SHA256 (/usr/local/libexec/qubes/qubes-img-rgba) = ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
SHA256 (/usr/local/libexec/qubes/qubes-set-monitor-layout) = ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d

# After qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI (rc=0, 113 s, after reorder_kernel exited):
syspatch_l_after=      35
syspatch -c -> (empty, rc=0)
SHA256 (/usr/lib/libz.so.7.2) = 4ec3a37d702ad9907467659d27bce472c53ec41c6b43d5d129877d3d1e48faed
SHA256 (/usr/X11R6/lib/libXpm.so.10.0) = 5f74302e535b04302b65dcaff1e7cea46818cd46b1ddc0d21bb662d6de302aeb
SHA256 (/usr/X11R6/lib/libX11.so.19.0) = 7c36aea15c3055796ffa5b5876c1e981331b037d9b9fe48f6f74e71b6f32eecf
SHA256 (/usr/X11R6/bin/Xorg) = 26866ef0c6990b0ae8937388272604a1a30bdeee483edf22422fd40cdd021bd8
SHA256 (/usr/local/libexec/qubes/qubes-img-rgba) = ec53fe3ef5f470f7d4b3e425238e271e39d6401af3a0a1ca09d9e95e23564446
SHA256 (/usr/local/libexec/qubes/qubes-set-monitor-layout) = ff659b9ca5a3ff6948d3098900ff65d55587c014f37eee074cb4f10cdbe3545d
```

</details>

Full logs and binary verification record: PROOF_URL

Written with AI assistance.
