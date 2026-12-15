# Qubes R4.3 VM packages: Debian 12 (bookworm) vs Debian 13 (trixie) repositories

Source: deb.qubes-os.org/r4.3/vm, dists bookworm, bookworm-securitytesting, trixie, trixie-securitytesting (Packages.gz fetched 2026-12-14 13:15 UTC); highest version per package.

Packages in both: 133; same upstream version: 122; different: 11; only in trixie: 6; only in bookworm: 0.

Every core Qubes package (agent, qrexec, utils and `libqubes-pure0`, GUI agent, qubesdb, input and USB proxies, converters, split GPG, `qubes-vm-*`, salt connector) has the same upstream version in both. The Debian 12 build of `libqubes-pure0` still differs in content from the Debian 13 one, because the allow-list table is regenerated at build time (finding-01).

Packages with different versions: `salt-api`, `salt-cloud`, `salt-common`, `salt-doc`, `salt-master`, `salt-minion`, `salt-proxy`, `salt-ssh`, `salt-syndic`, `xfwm4`, `xfwm4-dbgsym`

Only in trixie (Debian 12 templates don't get the R4.3 notification proxy; notifications from a Debian 12 qube still go through its own notification daemon and the GUI): `notification-proxy`, `notification-proxy-dbgsym`, `qubes-notification-agent`, `qubes-notification-agent-dbgsym`, `qubes-notification-daemon`, `qubes-notification-daemon-dbgsym`

Only in bookworm: 
