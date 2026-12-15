If `qubes-firewall` fails to start in a net qube, `qubes-network` still enables IP forwarding. The qubes behind it then reach the network without their firewall rules, while dom0 keeps showing the rules. This is one case of QubesOS/qubes-issues#2248 (fail closed when a firewall service fails). No qube behind the net qube can cause it: the start has to fail in the net qube itself. So this is a hardening fix, not a security report.

`qubes-firewall.service` is ordered before `qubes-network.service`, but nothing checks that it started. When the daemon exits before it creates its tables, the `qubes-firewall` tables with their drop policy don't exist and forwarded packets aren't filtered per qube. In the test the daemon failed on a missing Python module, like QubesOS/qubes-issues#9238.

With this change `network-proxy-setup.sh` doesn't enable forwarding while `qubes-firewall.service` is failed or waiting for its automatic restart, and `qubes-network.service` retries every 5 s, like `qubes-firewall.service` does. Forwarding comes up by itself once the firewall has started.

Nothing else changes, following QubesOS/qubes-issues#3269: a net qube with the `qubes-firewall` service turned off forwards as before, and so does one where the service was stopped by hand or never started. The check runs only when `qubes-network` starts.

The two-line alternative is `Requires=qubes-firewall.service` in `qubes-network.service`. It keeps forwarding off in the same failure. In the same test it also turned forwarding off on `systemctl stop qubes-firewall` and left it off after `systemctl start qubes-firewall`. After a one-off start failure, forwarding stayed off until `qubes-network` was started by hand. Say if you'd rather have that.

Qubes OS 4.3 is affected (`qubes-core-agent-networking` 4.3.48); the two files are the same on `main`.

### Tested

Qubes OS 4.3.2 nested in KVM. The two changed files were installed over the packaged ones (`qubes-core-agent-networking` 4.3.48) in a clone of the Fedora 44 template; the package wasn't rebuilt and a Debian template wasn't tested. A qube behind a firewall qube has the rules `accept udp 203.0.113.10:9999` and `drop` and sends one allowed and three forbidden packets ten times per second. A third qube upstream of the firewall qube captures what arrives (tcpdump). The start failure is injected by making `import qubesdb` fail in `/usr/bin/qubes-firewall`, so the daemon exits before it creates its tables.

@TABLE@

With the stock files every forbidden packet passed for as long as the service kept failing. With this PR none passed, and once the service was repaired the allowed flow came back with the rules enforced. With the stock files written back, they passed again.

When only the first start failed, the stock files let a few forbidden packets through before systemd restarted the firewall (4 UDP packets of each kind and one SYN). With this PR none passed and forwarding came up by itself:

```
@JOURNAL@
```

Also checked with the changed files, next to the same steps with the stock files:

- a normal boot
- `systemctl restart` and `reload` of `qubes-firewall`
- `kill -9` of the running daemon: the tables stay, nothing forbidden passes, systemd restarts it
- a rule change from dom0
- `systemctl stop` and `start` by hand: forwarding stays on, as before
- `systemctl restart qubes-network` while the firewall is stopped by hand: forwarding comes back, as before
- a net qube with the service turned off: it forwards as before

`Restart=on-failure` on a oneshot unit needs systemd 244 or later; Debian 12 has 252.

Raw logs, captures, every run and the scripts: @PROOF@

@TRACES@

Related to QubesOS/qubes-issues#2248

Written with AI assistance.
