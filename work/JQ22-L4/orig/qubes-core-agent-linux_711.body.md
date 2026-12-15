When a NetVM's DNS servers change or `dnat-dns` switches to `drop`, active port-53 conntrack entries (including `qubes-accel` `[OFFLOAD]` flows) keep forwarding traffic from reused UDP/53 sockets or open TCP/53 streams to the old resolver.

Reuse the passed `dns` argument, apply rules via `nft -f -`, and flush IPv4 UDP/TCP port-53 conntrack entries for VM nameserver addresses (handling missing `conntrack` cleanly).

Tested with `./run-tests` (`40/40`), `pytest` (`5/5`), `pylint`, and Linux network namespaces with real `nft`/`conntrack`/`qubes-accel` `[OFFLOAD]` (`2/2` UDP and `1/1` TCP leaked pre-fix -> `0` post-fix). Clean cherry-pick to `release4.3` and `0` merge conflicts across active PRs.

Fixes QubesOS/qubes-issues#11376

Written with AI assistance.
