Target: Nio692001/qubes-bsd-guests (new report; see the channel note in the manifest)

Title: openbsd-8 template (drop 1): no OpenBSD base patches installed, release says "errata up to 035" [sec:mid]

Form fields, if it goes through the repository's "Bug" issue form instead of the private report form
(blank issues are disabled): Guest: OpenBSD. Guest release or template version: qubes-template-openbsd-8 8.0.1-1
(agent 0.1.6.14, kernel <version>). Area: Updates. Kind of qube: Template. Virt mode: HVM. Qubes OS version: 4.3.2.
Hardware: a nested test VM (KVM), not a laptop. "What you did and what happened": the text below. "Logs or check
output": the two trace blocks.

--- text to post below this line ---

The drop 1 template ships the OpenBSD 8.0 base system as it was built on 7 October, with no syspatch installed. Only the Xen kernel has the errata. The release notes and the README say "OpenBSD: 8.0, errata up to 035", so a tester has no reason to run `syspatch` before making qubes from the template.

Why this is a security report: the missing patches include OpenBSD's fix for a buffer overflow in the libc DNS resolver (erratum 015, a bound in `unpack_dname()`). The attacker is whoever answers the qube's DNS lookups, which is its net qube or anyone on the network path. The boundary is from the network into the OpenBSD qube. The precondition is a qube made from the template before `syspatch` has run in the template. What I showed is that the patches are missing and that the template's own updater installs them. I did not write or run an exploit for any of them.

Nine userland errata are missing and OpenBSD marks seven of them as security fixes: 015 (libc resolver), 011 (zlib), 007, 010 and 020 (X libraries and X server), 002 (nsd) and 005 (cert.pem). The other two are 006 (isakmpd) and 013 (libressl).

In the template, right after `qvm-template install openbsd-8` (Qubes OS 4.3.2, package 8.0.1-1):

```
openbsd-8# syspatch -l
openbsd-8# ls /var/syspatch | wc -l
       0
openbsd-8# . /usr/local/libexec/qubes/qubes-update-env; syspatch -c
001_ppp
002_nsd
003_aesgmac
005_dbupdate
006_isakmpd
007_xlibs
010_xserver
011_zlib
012_syszlib
013_libressl
015_libcasr
020_xfontlibs
021_pty
[... kernel errata up to 035_pfafto; those are already in bsd.xen]
```

In the image all 785 files under `/bin`, `/sbin`, `/usr/bin`, `/usr/sbin`, `/usr/lib` and `/usr/libexec` are dated 2026-10-07. The kernel package lists the 26 kernel errata, which matches `openbsd/kernel-patches/SERIES`.

The template's own updater does install them. After `qvm-run -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI` (about ten minutes here):

```
Installing patch 035_pfafto
[...]
updated
openbsd-8# syspatch -l | wc -l
      35
openbsd-8# syspatch -c
openbsd-8#
```

libz, libXpm, libX11 and Xorg are then the November builds. Qubes made before that keep the old files until they're restarted.

dom0 doesn't prompt for it either. The template's update check starts only when qubesdb has `/qubes-service/qubes-update-check` set to 1. dom0 writes no such key by default, and a Linux qube treats the missing key as on. The comment in `rc.d/qubes_update_check` says "dom0 turns it on by default", which isn't the case. So the Qubes updater never lists the template as having updates. Switching it on by hand with `qvm-service <qube> qubes-update-check on` works (tried on an app qube).

To close it, run `syspatch` in `openbsd/template/mkimg-tmplx-openbsd-rel.sh` before the image is packed. Until a new template is out, the version table could say that the errata level is the kernel's, and the guide could make "run the updater in the template" the first step after the install. The static GUI helpers need a rebuild as well. `qubes-img-rgba` (the converter behind `qubes.GetImageRGBA`) is linked statically with zlib, libpng, libXpm and libX11, and `qubes-set-monitor-layout` with libX11. `syspatch` can't reach the library code inside them, and I couldn't tell from the binaries whether it already has 007 and 011.

Tested on a nested Qubes OS 4.3.2 system (KVM). Not tested: a rebuilt image with `syspatch` run in the recipe.

Logs (package check, image listing, the live run before and after the update): PROOF_URL

Written with AI assistance.
