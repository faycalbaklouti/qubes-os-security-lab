# OpenBSD template, drop 2: update notifications stay off by default and static GUI helpers stay unpatched

Kind: bug, mid (carry-forward of drop 1 update-check and base-errata gaps; tracker note only, because the base-errata security report is already tracked separately).

## What breaks

An OpenBSD 8.0 template installed from tester drop 2 (`qubes-template-openbsd-8-8.0.2-1.noarch.rpm`, source commit `7824c4da`) still does not run its update check under stock Qubes OS 4.3 dom0 settings, so dom0 never flags pending updates for the template.

The template also still ships with zero OpenBSD userland patches applied (`syspatch -l` is empty and all 785 base files in `/bin`, `/sbin`, `/usr/bin`, `/usr/sbin`, `/usr/lib`, and `/usr/libexec` carry the 2026-10-07 build date). Even after an administrator runs `syspatch` and `pkg_add -u`, two statically linked GUI helpers (`qubes-img-rgba` and the rebuilt `qubes-set-monitor-layout`) keep unpatched copies of OpenBSD 8.0 base libraries (`011_zlib`, `007_xlibs`, and `015_libcasr`), because `syspatch` cannot patch static binaries and `/etc/qubes/pkg-repo.conf` has `url=` empty.

## Why it happens

With dom0's default `check_updates_vm = True`, dom0 does not write `/qubes-service/qubes-update-check` to QubesDB (it writes `0` only when updates checking is disabled). A Linux qube treats a missing key as enabled. Both `/etc/rc.d/qubes_update_check` and `/usr/local/libexec/qubes/qubes-late-start` still require the key to equal `1`, so the update loop never starts in either the template or its app qubes.

What drop 2 fixed: `/etc/profile` now exports `http_proxy` and `https_proxy` to `http://127.0.0.1:8082` in `TemplateVM` login shells (and leaves them empty in app qubes). Both `pkg_add -u` and `syspatch -c` now reach `qubes.UpdatesProxy` when invoked in the template.

## Evidence

Static inspection of `qubes-template-openbsd-8-8.0.2-1.noarch.rpm` (`logs/02-inspect-drop2.log`):

- `/var/syspatch` has 0 entries; `/usr/lib/libc.so.104.0` `unpack_dname` has `cmp $0x402,%r8` (unpatched `015_libcasr`, patched is `0x100`).
- `/usr/local/libexec/qubes/qubes-img-rgba` (`ec53fe3e...`, unchanged from drop 1): static-pie; `xpmParseData` has 744 instructions (unpatched `007_xlibs`), `inflate` lacks the `011_zlib` guard before `inflate_fast`, and `unpack_dname` has `cmp $0x402,%r8`.
- `/usr/local/libexec/qubes/qubes-set-monitor-layout` (`644381f7...`, rebuilt for drop 2): static-pie; `XRenderQueryFormats` has 531 instructions (unpatched `007_xlibs`), and `unpack_dname` has `cmp $0x402,%r8`.

Live check in the installed drop 2 template and app qube (`logs/raw/B1-template-drop2.log`, `logs/raw/B2-appvm-drop2.log`):

```
$ qubes-prefs check_updates_vm
True
# qubesdb-read /qubes-service/qubes-update-check
Failed to read /qubes-service/qubes-update-check
qdb_rc=2
# pgrep -lf qubes-update-check-loop
pgrep_rc=1
Tue Dec 15 04:12:19 UTC 2026 qubes_update_check: the qubes-update-check service is off for this qube: not started
$ qvm-features openbsd-8 updates-available
[rc=1]
```

Template updates proxy verification (`logs/raw/B1-template-drop2.log`): `su -l root -c "pkg_add -u -n -I bzip2"` and `su -l root -c "syspatch -c"` both sent `CONNECT cdn.openbsd.org:443 HTTP/1.1` through `127.0.0.1:8082` to the `qubes.UpdatesProxy` target, while `http_proxy` stayed empty in app qubes.

## Suggested fix

Treat an absent `/qubes-service/qubes-update-check` key as enabled (`!= 0`) in `/etc/rc.d/qubes_update_check` and `/usr/local/libexec/qubes/qubes-late-start` for templates, app qubes, and net qubes (excluding disposables), matching `qubes-core-agent-linux`. Link `qubes-img-rgba` and `qubes-set-monitor-layout` dynamically against base OpenBSD libraries, or rebuild them on a `syspatch`-updated build host.

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon, text by Gemini 4 Neon.

Written with AI assistance.
