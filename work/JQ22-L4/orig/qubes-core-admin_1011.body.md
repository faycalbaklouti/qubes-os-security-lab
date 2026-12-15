Prevent two running qubes on the same NetVM from sharing an IP address and overwriting each other's `/qubes-firewall/<ip>/` rules in QubesDB, while keeping `qvm-clone` working on static-IP qubes.

`qvm-clone` creates the destination qube halted and copies `ip` via the Admin API. Rejecting duplicate IPs on halted qubes breaks `qvm-clone`, while letting two qubes share an IP on the same NetVM lets the second replace the first's firewall rules in `sys-firewall`.

Halted qubes may still share an address, while at most one non-halted qube per address may use a given NetVM:

- `on_pre_spawn()` and `attach_network()` refuse to connect when another non-halted qube holds the IPv4/IPv6 address on that NetVM. Active qubes track their live interface address until detach or shutdown (recovered from libvirt XML on `domain-load`) so online `ip` edits keep protecting the live interface.
- Changing `ip`, `ip6`, `netvm`, or `default_netvm` on a non-halted qube fails on collision (checking auto IPv6 only when enabled on the target NetVM, without leaking qube names in Admin API errors).
- `reload_firewall_for_vm()` and `set_mapped_ip_info_for_vm()` skip halted duplicates when a running qube owns the address; pre-existing running duplicates fail closed to `drop` until one halts.
- `ip`/`ip6` use `clone=False` so disposables do not inherit static IPs, and new `qid`/`dispid` allocation avoids existing static addresses when free IDs exist.

### Verification

- Unit tests: 15 new tests in `qubes/tests/vm/mix/net.py` fail on `main` and pass here (and on a `release4.3` backport; 100% diff coverage, `black -l 80`, 0 `pylint` 4.2 messages in touched files, conflict-free with #999/#1000/#1008/#1009/#1010).
- Live Qubes OS 4.3.2 `dom0` (`qubes-core-dom0` 4.3.53): cloned a running `drop`-locked static-IP qube (`rc=0`), changed the clone's firewall to `accept` (`sys-firewall` stayed `drop`), confirmed `qvm-start` on the clone was refused before and after an online `ip` edit on the source, and started cleanly with `accept` once the source halted.

Fixes QubesOS/qubes-issues#11365

Written with AI assistance.