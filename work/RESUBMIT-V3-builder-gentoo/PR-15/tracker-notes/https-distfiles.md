# qubes-builder-gentoo: Gentoo downloads default to plain HTTP

Tracker note, not submitted. The original QubesOS/qubes-builder-gentoo#15 changed this default. The rework of 16 Dec 2026 keeps only the stage3 signature fix.

## What it is

The build script downloads the stage3 list, the stage3, its signature and the Portage snapshot from distfiles.gentoo.org over plain HTTP. Only `GENTOO_DISTFILES` changes that. The default is on lines 26 and 73 of `prepare-chroot-base` on `main`. The retired builder v1 sets it on line 26 of `Makefile.gentoo`. Line numbers are from `c668a71`.

qubes-builderv2 doesn't pass that variable to the template scripts. It is missing from the list of variables in the template Makefile of qubes-builderv2 (lines 27-41 at `12fc331`). So every qubes-builderv2 build uses plain HTTP.

## Why it was left out

With the stage3 fix, every file the build extracts is checked against a Gentoo signature, so an attacker on the path can't put in their own files. What remains is replaying an older stage3 or Portage snapshot that Gentoo signed. Nothing beyond that was shown, so this is hardening.

The build syncs the Portage tree afterwards (line 115). Then `02_install_groups.sh` updates all packages (line 29).

## Patch (not submitted)

```diff
--- a/Makefile.gentoo
+++ b/Makefile.gentoo
@@ -23 +23 @@
-GENTOO_DISTFILES ?= http://distfiles.gentoo.org
+GENTOO_DISTFILES ?= https://distfiles.gentoo.org
--- a/prepare-chroot-base
+++ b/prepare-chroot-base
@@ -26 +26 @@
-    GENTOO_DISTFILES="${GENTOO_DISTFILES:-http://distfiles.gentoo.org}"
+    GENTOO_DISTFILES="${GENTOO_DISTFILES:-https://distfiles.gentoo.org}"
@@ -73 +73 @@
-        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
+        PORTAGE_LATEST="$(curl -s -L https://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
```

The debug output of `Makefile.gentoo` shows the same default on line 61 and would change with it.

## Checked on 16 Dec 2026

Over HTTPS, distfiles.gentoo.org serves the stage3 list, the stage3, its signature and the snapshot list, each with status 200. The server sends no HSTS header. The wget2 of the executor image is built without HSTS support, so a plain-HTTP request stays plain HTTP.

Written with AI assistance: an AI agent checked these facts and wrote this note, and no step was checked by hand.
