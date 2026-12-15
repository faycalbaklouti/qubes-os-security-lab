# FACTS for the #11352 reply (code at the versions in Qubes OS 4.3.2)

Pinned commits: qubes-core-agent-linux v4.3.48 `e1cf5585c03149ec9e331983515b0431779f2da0` (template package
qubes-core-agent-4.3.48-1.fc44, `firewall.py` sha256 1c7f00bc...), qubes-core-admin v4.3.53 `16d5a7333423497c0dcfd4ced50a69e958b0743b`
(qubes-core-dom0-4.3.53-1.fc41), qubes-core-admin-client v4.3.36 `57a4b6c6baff05217abf071452da141e5a800f33`,
qubes-core-qrexec v4.3.15 `205db68abd6d89dff1bc03bce8ce0c88749b7248`, qubes-core-qubesdb v4.3.3
`aeb3c8d8486673636964bc3beb4819d981dd3920` (qubes-db-vm-4.3.3-1.fc44).

AGENT = https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0
ADMIN = https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b
CLIENT = https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33

## Inside sys-firewall (start)
1. `ip_forward` is 0 until qubes-network.service runs `network-proxy-setup.sh`, which sets it to 1
   (AGENT/vm-systemd/network-proxy-setup.sh#L19, IPv6 #L23). No sysctl file in the template sets it (live check).
2. qubes-network.service is ordered after qubes-firewall.service (`Before=qubes-network.service`,
   AGENT/vm-systemd/qubes-firewall.service#L5) but does not require it (AGENT/vm-systemd/qubes-network.service#L1-L11).
3. qubes-firewall is `Type=notify-reload` (#L8): systemd counts it started when the daemon sends READY=1, which it does
   after `init()` created its tables (AGENT/qubesagent/firewall.py#L350-L354). The `forward` chain has
   `policy drop` and jumps to per-client chains only for clients whose rules are loaded (#L650-L680), so a client
   without loaded rules is dropped (rules load right after READY, #L359-L362).
4. If qubes-firewall fails to start, qubes-network starts anyway and forwards with only the base table, whose
   `forward` chain has `policy accept` (AGENT/network/qubes-ipv4.nft#L22-L28). `Restart=on-failure`, `RestartSec=5s`
   (qubes-firewall.service#L10-L11). Open request: QubesOS/qubes-issues#2248.
5. dom0 marks sys-firewall (also a disposable one) as ProxyVM, whose default services include qubes-firewall and
   qubes-network (ADMIN/qubes/ext/r3compatibility.py#L53-L61, AGENT/vm-systemd/qubes-sysinit.sh#L10).

## dom0 (start)
6. A client starts its net qube only if that qube is not running; "running" means the libvirt domain exists, booting
   included (ADMIN/qubes/vm/qubesvm.py#L1453-L1460, #L2501-L2526). So a client can be started and attached while
   sys-firewall still boots, e.g. two autostart qubes at boot (`qubes-vm@.service`, no ordering between them).
7. The client's rules are written into its net qube's QubesDB before the client's interface exists
   (ADMIN/qubes/vm/mix/net.py#L767-L775, `domain-pre-spawn`).
8. When sys-firewall (re)starts, running clients are reattached only at its `domain-start` (net.py#L332-L357), which
   fires after its qrexec agent connected (qubesvm.py#L1562-L1566); the agent starts after network.target, so after
   qubes-network (live unit check: qubes-qrexec-agent After=systemd-user-sessions After=network.target).

## Shutdown
9. Plain `qvm-shutdown sys-firewall` is refused while connected qubes run (net.py#L411-L431). With `force=True` dom0
   detaches nothing first; clients are detached after sys-firewall halted (net.py#L313-L330).
10. `qvm-shutdown --all` without `--exclude` sets `force=True` and stops all qubes in one round (CLIENT/qubesadmin/tools/qvm_shutdown.py#L77, #L83-L98).
    dom0 runs exactly that at system shutdown (ADMIN/linux/systemd/qubes-core.service#L13).
11. Inside sys-firewall, systemd stops qubes-network before qubes-firewall (reverse of the start order), and
    qubes-network's `ExecStop` sets `ip_forward` (and IPv6 forwarding) to 0 (AGENT/vm-systemd/network-proxy-stop.sh#L3-L7)
    before qubes-firewall deletes its tables (`cleanup()`, firewall.py#L682-L687). This also holds for a poweroff
    started inside sys-firewall, which bypasses dom0's check in 9.
12. `qvm-kill` destroys the domain; its backend interfaces go with it.

## Run time
13. `systemctl stop` or `restart qubes-firewall` (root in sys-firewall): SIGTERM ends the loop and `cleanup()` deletes
    the tables (firewall.py#L405, #L682-L687, #L696) while qubes-network stays active, so forwarding is unfiltered
    until the daemon starts again (this issue).
14. A crash leaves the tables: `cleanup()` runs only after SIGTERM, there is no try/finally (firewall.py#L690-L698);
    a lost QubesDB connection raises `DisconnectedError` (core-qubesdb v4.3.3 python/qubesdb.c#L422-L430), which also
    ends the process without cleanup. systemd restarts it after 5 s.
15. Reload (SIGHUP, also sent on DNS changes) re-applies each client's chain in one nft transaction (firewall.py#L364-L371, #L601-L617).
16. A netvm change of a running client attaches the interface first and writes the rules after it
    (net.py#L649-L661). A firewall qube that never served the client drops its traffic until the rules load; one that
    served it before still holds its old chain until the new rules load (nothing removes it on detach).

## What a client controls
17. qubes-firewall reads only dom0's QubesDB entries and files inside sys-firewall; the one client-influenced input is
    the list of the client's own conntrack entries, read when its rules change (firewall.py#L206-L235), numeric fields
    only. Before READY it reads nothing from clients.

## Live runs
See ANSWER.md (counts per case, filled in after the runs).
