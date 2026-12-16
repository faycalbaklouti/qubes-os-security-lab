Starting a second qube with the same IP on the same net qube replaces the first qube's firewall rules for that IP. The net qube stores rules by IP in QubesDB. A clone typically keeps the original's manually set IP.

qubesd now refuses to start a qube if another qube on the same net qube has a matching IPv4 or IPv6 address and isn't halted. The error is "IP address already in use on <net qube>". 

This also blocks a second disposable with the same manually set IP while the first runs, including preloaded disposable refills. The check runs only at start: simultaneous starts can both pass, and later IP or net qube changes go unchecked.

[collapsed: Testing and verification]

[collapsed: Signed 4.3.53]

[collapsed: 4.3.53 with the change]

[collapsed: Unit test with main's code]

Fixes QubesOS/qubes-issues#11365

Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.
