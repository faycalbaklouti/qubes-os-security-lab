# OpenBSD template, drop 1: the base system has no OpenBSD patch installed, although the release says "errata up to 035"

Kind: security-relevant packaging fault, mid. Prepared as a report to the project. The grounds and the limits of
the claim are stated first.

## On what grounds this is a security matter

- Who: whoever can answer the qube's DNS lookups (its net qube, or the network behind it) for erratum 015; for the
  zlib and X errata, whoever supplies the data that is parsed.
- Boundary: from the network or the net qube into the OpenBSD qube.
- Precondition: a qube started from the drop 1 template before `syspatch` was run in the template.
- Shown: the shipped base system has none of OpenBSD's binary patches; nine of them are userland fixes that the
  running template lists as missing; OpenBSD marks seven of the nine as security fixes; the template's own update
  service installs them.
- Not shown: an exploit for any of them. The vulnerabilities are OpenBSD's published errata, not our findings.

## What is wrong

The release notes and the README list "OpenBSD: 8.0, errata up to 035". That is true for the Xen kernel only
(`bsd.xen` is built from sources with the 26 kernel errata). The rest of the base system is the 8.0 release as
built on 7 October 2026:

- `/var/syspatch` is empty and `syspatch -l` prints nothing;
- all 785 regular files in `/bin`, `/sbin`, `/usr/bin`, `/usr/sbin`, `/usr/lib` and `/usr/libexec` carry the date
  2026-10-07, and under `/usr/X11R6/bin` and `/usr/X11R6/lib` nothing is newer than that except the two Qubes X
  driver modules added on 13 December.

Missing in userland:

| Erratum | OpenBSD's label | What it fixes |
|---|---|---|
| 002_nsd | security | nsd(8) fixes (the daemon is off in the template) |
| 005_dbupdate | security | new `cert.pem`, `dbupdate` tool |
| 006_isakmpd | reliability | isakmpd(8) crash (off in the template) |
| 007_xlibs | security | X client libraries, 17 CVEs |
| 010_xserver | security | X server: Resources, Test, Xv, EDID parsing |
| 011_zlib | security | out-of-bounds reads and writes in zlib |
| 013_libressl | reliability | out-of-bounds read in TLS 1.2 renegotiation |
| 015_libcasr | security | buffer overflow in the libc stub DNS resolver |
| 020_xfontlibs | security | X server font and encoding libraries |

A tester who reads "errata up to 035" has no reason to run `syspatch` before making qubes from the template. Every
such qube then resolves names with the unpatched libc resolver and runs the unpatched X server and X libraries.

OpenBSD's patch for 015 is a one-line bound fix in `unpack_dname()` (`lib/libc/asr/asr_utils.c`), the function
that copies a domain name out of a DNS packet. The data that reaches it comes from whoever answers the lookup,
which for a qube is its net qube or the network behind it.

The guide does say that errata come through `syspatch` in the template. Nothing prompts the tester, though: with
dom0's default settings the template's update check never runs (note 08), so the Qubes updater does not flag the
template. A tester has to think of running the update unprompted, against a version table that says it is not
needed.

## How to see it

Static, from the package:

```
entries under /var/syspatch: 0
modification dates of regular files in /bin /sbin /usr/bin /usr/sbin /usr/lib /usr/libexec:
    785 2026-10-07
errata in the kernel package: 001_ppp 003_aesgmac 004_video 008_pffq 009_unveil 012_syszlib 014_kbind ... 035_pfafto
```

Live, in the template right after `qvm-template install openbsd-8` (nested Qubes OS 4.3.2 lab):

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
...
035_pfafto
```

(27 lines in all. `syspatch -c` also lists kernel errata, because it only knows `/var/syspatch` and nothing about
`bsd.xen`; those are in the running kernel already. It skips a patch when none of its files is on the system yet,
which is why eight kernel errata are not in this list.)

## After the update

The template's own update service installs everything. It is the service dom0's updater calls; here it was
started by hand, because dom0 never offers the update (note 08).

```
$ qvm-run -p -u root openbsd-8 /etc/qubes-rpc/qubes.InstallUpdatesGUI
qubes-update-run: OpenBSD 8.0, proxy http://127.0.0.1:8082
our repository: off
run: syspatch
Get/Verify syspatch80-001_ppp.tgz
Installing patch 001_ppp
...
Installing patch 035_pfafto
Relinking to create unique kernel... failed!
syspatch: patches installed; the /bsd relink (KARL) failed: not fatal here, this qube boots /bsd.xen, not /bsd
run: pkg_add -u -I bzip2-1.0.8p0 gettext-runtime-1.0 ...
run: pkg_delete -a -I
updated

openbsd-8# syspatch -l | wc -l
      35
openbsd-8# syspatch -c            # prints nothing: no patch missing
```

| | Before | After |
|---|---|---|
| `syspatch -l` | 0 patches | 35 patches, 015_libcasr among them |
| `/usr/lib/libz.so.7.2` | 7 Oct, sha256 `2e31a936...` | 10 Nov, `4ec3a37d...` |
| `/usr/X11R6/lib/libXpm.so.10.0` | 7 Oct, `3a790418...` | 4 Nov, `5f74302e...` |
| `/usr/X11R6/bin/Xorg` | 7 Oct, `dc8edd6c...` | 10 Nov, `26866ef0...` |
| `qubes-img-rgba` (static helper) | 2,138,592 bytes, 13 Dec | the same file |
| dom0 `updates-available` for the template | not set; `1` once the check was started by hand | cleared |

The run took about ten minutes in the lab. Qubes made from the template before the update keep the old files until
they are restarted. The relink message is expected: `syspatch` also puts the kernel errata into the stock kernel's
link kit, which this template does not boot.

## What does not get fixed by `syspatch`

Three helper programs of the GUI agent are statically linked: `qubes-img-rgba` (the image converter behind
`qubes.GetImageRGBA`, which reads PNG and XPM images that another qube may send), `qubes-set-monitor-layout` and
`qgui-xwin`. `qubes-img-rgba` contains its own zlib, libpng 1.6.59, libXpm and X client library code (its symbol
table has `inflate`, `png_read_info`, `XpmReadFileToXpmImage`, `XOpenDisplay`). Whether those copies were built
from patched libraries could not be told from the binaries. They only change with a new GUI agent package.

## What would close it

- In `openbsd/template/mkimg-tmplx-openbsd-rel.sh`: run `syspatch` in the image before it is packed (or unpack the
  signed syspatch sets, as the recipe already does for the X sets), then rebuild the static helpers against the
  patched libraries or link them dynamically.
- Until then: change the version row to say that the errata level is the kernel's, and put "start the template and
  run the updater before you make qubes from it" as the first step after the install in the tester guide.

## Evidence

- `logs/01-release-verify.log`, `logs/02-image-inspect.log` (section "base patches recorded in the image").
- `logs/03-openbsd-errata80.txt`: OpenBSD's errata list for 8.0 as fetched on 14 Dec 2026.
- `logs/04-openbsd-erratum-015-patch.txt`: OpenBSD's signed patch for 015, as published.
- `logs/12-live-template.log`: `syspatch -l`, `syspatch -c` in the fresh template.
- `logs/16-live-update.log`: the update run and the state after it.
- Tier: image (static) and live (nested Qubes OS 4.3.2, KSM on at L0). No exploit was written or run.
