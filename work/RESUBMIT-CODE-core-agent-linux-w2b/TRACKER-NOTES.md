# Tracker notes from lane RESUBMIT-CODE-core-agent-linux-w2b (14 Dec 2026)

Things noticed while revising the five PRs that are not part of them. None is a security issue and none is queued;
each stays here unless a maintainer asks. Written by Claude Opus 5.5 from the lane notes.

## qubes-setup-dnat-to-ns ignores the DNS list it is given

`install_firewall_rules(dns)` is called with `get_dns_resolved()` and then calls `get_dns_resolved()` again inside
(network/qubes-setup-dnat-to-ns line 111 on main 573c5c05); the argument is unused. Behaviour is the same, the second
D-Bus call is redundant. The posted head of #711 changed it; the revision leaves it out because it is not that bug.

## qvm-copy-to-vm.gnome (#716): keeping the checker's two streams apart

The kept change captures the checker's stderr together with its stdout. A line that something other than the
checker writes to its stderr during a successful check then breaks the size arithmetic (stub tools in a container,
PR-716/stub-stray-stderr.txt; main copies in the same setup). No Qubes code writes there. If a maintainer asks for
separate streams, the options are: run the checker a second time only when it failed, to get its message; a temporary
file for stderr, whose cleanup must share the EXIT trap of the move name; or a process substitution that feeds the
dialog. The first is the smallest and keeps the success path byte for byte as on main.

## qubes-open (#715): the refusal message prints the file name with echo

Under dash, `echo` interprets backslashes. On the qrexec path the name can't contain one (vm-file-editor.c lines
101-119 replace it), so only a user running qubes-open by hand on their own file sees it. `printf '%s\n'` would avoid
it if the file is touched again.

## Council slots on the lane host

`acquire_slot()` in /srv/lanes/council.py polls every 15 s without a queue, and `running_critics()` counts every omo
print-mode process on the host. With 70-80 waiting council threads, a round's last critic waited 2 h 40 min (714 round
1) and three critics of 712 round 2 ended within seconds with empty answers. A FIFO queue (for example a ticket file
per waiter) would make waiting fair; that is a lane-tooling change for the orchestrator.
