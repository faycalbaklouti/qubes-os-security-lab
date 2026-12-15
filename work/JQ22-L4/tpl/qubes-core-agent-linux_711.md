When a NetVM's DNS servers change or `dnat-dns` switches to `drop`, active port-53 conntrack entries (including `qubes-accel` `[OFFLOAD]` flows) keep forwarding traffic from reused UDP/53 sockets or open TCP/53 streams to the old resolver.

Reuse the passed `dns` argument, apply rules via `nft -f -`, and flush IPv4 UDP/TCP port-53 conntrack entries for VM nameserver addresses (handling missing `conntrack` cleanly).

Tested with `./run-tests` (`40/40`), `pytest` (`5/5`), `pylint`, and Linux network namespaces with real `nft`/`conntrack`/`qubes-accel` `[OFFLOAD]` (`2/2` UDP and `1/1` TCP leaked pre-fix -> `0` post-fix). Clean cherry-pick to `release4.3` and `0` merge conflicts across active PRs.

End to end on a bare-metal Qubes OS 4.3.2 system (Xen 4.19.6): this commit was built into `qubes-core-agent` 4.3.48 RPMs and installed in the NetVM's Fedora 44 template. The script is the same in `main` and `release4.3`, so it is identical to this head ([backport-equivalence.txt](@@LOG QubesOS__qubes-core-agent-linux__711 backport-equivalence.txt@@)). A client kept one UDP socket querying `10.139.1.1` and one TCP/53 connection open while the NetVM's DNS changed from OLD (`192.0.2.53`) to NEW (`198.51.100.53`) and then to none (`resolvectl` + `qubes-setup-dnat-to-ns`).

| | Stock 4.3.48 | With this PR |
|---|---|---|
| UDP queries after the switch to NEW | 21, all to OLD | 21, all to NEW |
| UDP queries after the switch to drop mode | 20, all to OLD | none forwarded |
| Open TCP/53 connection across the switches | all 24 messages to OLD | reset after the switch (11 to OLD before it) |
| Fresh query after DNS was restored | 6/6 | 6/6 |

```
# stock 4.3.48: queries per upstream server per phase
count A-start OLD 19
count B-start OLD 21
count C-start OLD 20
# with this PR
count A-start OLD 19
count B-start NEW 21
# with this PR, the open TCP/53 connection after the switch
send error [Errno 104] Connection reset by peer
```

GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3187758605). Full logs: [proof](@@PROOF QubesOS__qubes-core-agent-linux__711@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-agent-linux__711 | Before: | Before: stock qubes-core-agent 4.3.48 NetVM@@

@@FOLD QubesOS__qubes-core-agent-linux__711 | After: | After: qubes-core-agent 4.3.48 with this PR (same steps)@@

Fixes QubesOS/qubes-issues#11376

Written with AI assistance.
