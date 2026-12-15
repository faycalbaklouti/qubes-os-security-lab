Fixes #238 (`specialtarget=dns` combined with `proto=udp/tcp` skipping DNS IP and port-53 checks, plus inter-client forwarding isolation) and #239 (resolving `dsthost=` rules in `--ipv4-gw` / OpenBSD-flip topology and failing closed on unresolvable names).

Verified on bare-metal Xen 4.19.6 with real OpenBSD 7.6 HVM (`xnf0`, `pf rdr-to unbound`): `0/5` blocked packets leaked, `3/3` allowed packets forwarded, and `0.000 s` idle CPU across interleaved 60 s rounds.

Fixes #238
Fixes #239

Written with AI assistance.
