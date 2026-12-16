## Description

A malicious net qube, or an attacker on the network path, can forge DNS answers to a qube based on the OpenBSD template. With them, it can attempt to exploit OpenBSD 8.0 erratum 015, "a buffer overflow in the libc stub DNS resolver", when a program in that qube looks up a name. On Qubes OS 4.3.2, both tester drops (8.0.1-1 and 8.0.2-1) list no installed patches under `syspatch -l`. `syspatch -c` offers 015_libcasr. The shipped libc still has the old bound in `unpack_dname`. I didn't demonstrate control of a program through a forged answer or write an exploit.

The README says "8.0, errata up to 035". That's true of the drop 1 Xen kernel, but neither drop's base system. Both images lack nine userland errata, and OpenBSD labels seven of them "SECURITY FIX".

The template stays unpatched because its update check never runs. The check starts only when qubesdb has `/qubes-service/qubes-update-check` = 1 ([rc script, lines 12-14](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/files/etc/rc.d/qubes_update_check#L12-L14)). dom0 writes that service only to turn it off, and the Linux agent treats a missing service as on. By default, the template never notifies dom0 of pending updates.

Networked qubes based on the shipped template are affected until it's updated. Workaround: after installation, manually select the template in the Qubes Update tool or run `syspatch` as root in the template. Then restart its qubes.

## Steps to Reproduce

On Qubes OS 4.3.2, with the drop 2 template installed as `openbsd-8`:

1. `qvm-start openbsd-8`
2. `qvm-run -p -u root openbsd-8 'syspatch -l; qubesdb-read /qubes-service/qubes-update-check'`
3. `qvm-run -p -u root openbsd-8 'sh -lc "syspatch -c"'` (a login shell, so /etc/profile sets the updates proxy)
4. In dom0: `qvm-features openbsd-8 updates-available`

## Expected Behavior

`syspatch -l` lists the errata the README claims, or dom0 shows that updates are available.

## Actual Behavior

`syspatch -l` prints nothing and the service key is unreadable. `syspatch -c` lists 17 patches, including 015_libcasr, and dom0 has no update notice.

## Comments

I haven't written or tested a fix. The check should start unless dom0 disables it, as in the Linux agent. Drop 2 already handles `qubes-user-doas` this way. Shipping a patched base would also protect new installs.

On drop 1, the template's updater installed all 35 patches. But the statically linked `qubes-img-rgba` and `qubes-set-monitor-layout` kept the old resolver code. OpenBSD's patch for 015 says to rebuild statically linked programs after libc. I don't claim an attack through them.

I'm reporting this publicly because private reporting is off, SECURITY.md lists no other contact, and OpenBSD already documents the bugs in its errata.

[collapsed: Decisive lines]

Written with AI assistance: the AI found the problems, ran the tests on Qubes OS 4.3.2 and wrote this text. No person re-ran the steps by hand.
