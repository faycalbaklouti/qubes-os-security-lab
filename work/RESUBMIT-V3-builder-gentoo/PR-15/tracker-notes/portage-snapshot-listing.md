# qubes-builder-gentoo: the Portage snapshot download fails because the listing changed

Tracker note, not submitted, because this is a non-security bug (user decision of 14 Dec 2026). The original QubesOS/qubes-builder-gentoo#15 carried this fix. The rework of 16 Dec 2026 left it out: it is a separate bug with its own cause.

## What breaks

Every Gentoo template build on `main` (`c668a71`) stops at "Downloading latest Portage", right after the stage3 is extracted. Line 73 of `prepare-chroot-base` finds the newest snapshot with this command:

```sh
curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1
```

The listing now carries a `title` attribute on each link, for example `<a href="portage-20261215.tar.bz2" title="portage-20261215.tar.bz2">`. So the greedy pattern runs on to the second file name. Checked on 16 Dec 2026 at 03:44 UTC:

```console
$ curl -s https://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1
portage-20261215.tar.bz2" title="portage-20261215.tar.bz2
$ curl -s https://distfiles.gentoo.org/snapshots/ | grep -o 'portage-[^"]*\.tar\.bz2">' | sed 's/">//g; $d' | tail -1
portage-20261215.tar.bz2
```

The download that follows asks for a file name with a quote and a space in it. It fails with exit code 8, and the script stops. The rework runs of PR #15 show this on `main` and with the fix alike (proof folder `QubesOS__qubes-builder-gentoo__15-detached-signature`).

## Fix (not submitted)

```diff
-        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1)"
+        PORTAGE_LATEST="$(curl -s -L http://distfiles.gentoo.org/snapshots/ | grep -o 'portage-[^"]*\.tar\.bz2">' | sed 's/">//g; $d' | tail -1)"
```

With this pattern, the run of 12 Dec 2026 on the original PR head got through the Portage check, the snapshot sync and the first package builds (tracker `proofs/QubesOS__qubes-builder-gentoo__15/`).

Written with AI assistance: an AI agent ran these checks and wrote this note, and no step was checked by hand.
