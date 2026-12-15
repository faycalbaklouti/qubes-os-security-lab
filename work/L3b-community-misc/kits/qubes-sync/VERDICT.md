# unman/qubes-sync: rsyncd binds all addresses, README suggests chmod 777

Recommendation: DO_NOT_SEND. Reason: hardening with no demonstrated impact on a Qubes system; project dormant since 2022.

## Facts
- Upstream `https://github.com/unman/qubes-sync`, `master` `2a439e0c2c9e68e5cbfa1b8dbc960fa066cea04e` (2022-04-21). Unchanged since the audit. 0 issues, 0 PRs ever.
- `rsyncd.conf` has `port = 873`, no `address`, no `hosts allow`; the `qubes.Rsync` service only does `socat STDIO TCP:localhost:873`. README lines 31 and 92 suggest `chmod 777` on the shared directories.
- On Qubes 4.3 qubes the stock `qubes-ipv4.nft`/`qubes-ipv6.nft` input chain drops unsolicited connections to port 873, so only processes inside the same qube (or a user who opened the input firewall) can reach the daemon. The advisory itself (row 12) says so.
- The one security-looking sub-claim (symlink escape) was refuted in advisory 56: `use chroot` is the default for a root daemon.

## Why not send
Same-qube or user-opened-firewall only; root inside a qube attacking that qube is not a security issue. A PR would be unrequested hardening on a dormant repo. Keep in tracker.
