# OpenBSD template, drop 2: sshd listens on all addresses, pf allows inbound IPv4, and app qubes share SSH host keys

Kind: bug, mid (default network exposure without demonstrated compromise; tracker note only).

## What breaks

Every OpenBSD 8.0 app qube created from tester drop 2 (`8.0.2-1`, commit `7824c4da`) still runs `sshd` on `0.0.0.0:22` and `[::]:22`, shares the template's generated SSH host keys across every app qube, and uses a `pf` ruleset that passes all inbound IPv4 traffic from its net qube.

A net qube can connect to `sshd` and to any user-started TCP listener on the OpenBSD qube's IPv4 address. A stock Linux app qube drops both by default. No login is possible as shipped because `root` and `user` passwords are `*` and all `authorized_keys` files are empty.

## New drop 2 detail on IPv6

When `/qubes-ip6` is absent (default IPv4-only Qubes setup), `qubes-setup-network` loads `/var/run/qubes-ra6-pf.conf`, which appends `block drop in on xnf0 inet6 all` (allowing only NDP, link-local router advertisements, and ICMPv6 errors). Inbound IPv4 remains open via the stock `pass` rule from `/etc/pf.conf`. If Qubes IPv6 (`/qubes-ip6`) is enabled on the qube, `ra6_pf` does not run and inbound IPv6 remains open as well.

## Evidence

Live probes from the net qube into the OpenBSD drop 2 app qube (`logs/raw/B2-appvm-drop2.log`, `logs/raw/C-live-full.log`, `logs/raw/C3-clip-usb-listener.log`):

```
OBSD-DROP2:22 (sshd) (10.137.0.27:22): CONNECTED banner=b'SSH-2.0-OpenSSH_10.6
'
CONNECTED :8001 -> b'OBSD-DROP2-USER-LISTENER-OK
'
```

Shared SSH host key generated on the template's first boot (`logs/raw/B1-template-drop2.log`, `logs/raw/B2-appvm-drop2.log`):

```
SHA256 (/etc/ssh/ssh_host_ed25519_key.pub) = 8d57720076279c301e9493cf2ca2d8cfa0700d736b72262398ba4c9c4fb63b5a
```

## Suggested fix

Disable `sshd` in the template (`sshd_flags=NO` in `/etc/rc.conf.local`), delete any generated `/etc/ssh/ssh_host_*` keys from the template image, and set `/etc/pf.conf` to `set skip on lo`, `block return`, `pass out` (matching a Linux app qube's default inbound drop policy).

Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neon, text by Gemini 4 Neon.

Written with AI assistance.
