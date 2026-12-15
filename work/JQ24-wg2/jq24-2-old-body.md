Fixes the issues reported in #1: validates WireGuard `.conf` fields before generating nftables rules, flushes active conntrack flows on server switch (`qvpn use`), rejects symlink/traversal entries when unpacking `/dev/xvdb` configs, and keeps IPv6 disabled cleanly.

Verified live on bare-metal Qubes OS 4.3.2 (Xen 4.19.6 PVH chain; Traces 60 and 63: symlink-tar refused, persistent UDP socket switches cleanly, `0` cleartext leaks, `0/8` IPv6 frames emitted by gateway).

Fixes #1

Written with AI assistance.
