# Tracker notes from EXP-11352-F2-FABLE (not submitted anywhere)

Observations made while fixing the stale firewall rules (QubesOS/qubes-issues#6733). None of them is part of the pull request. Each one says what was seen, on what, and what it would take to act on it. No security impact was demonstrated for any of them unless the note says so.

## 1. A qube that leaves and returns while the firewall worker is busy the whole time

Kind: `sec:low`, the remaining part of this finding. Shown live on stock 4.3.53 and with the fix (scenario L1 in the proof): the worker in the net qube is resolving another qube's hostname rule; within that time a qube is moved to another net qube, its rules are tightened and it is moved back. Its old chain is still in place when its interface comes up, and it stays until the worker gets to the queued events. qubesd can't close this: the worker reads the published rules only when it handles the event.

What would close it: `network/vif-route-qubes` in qubes-core-agent-linux empties the address's `qbs-<ip>` chain when the interface goes offline, next to the conntrack purge it already does there. It needs a guard for an address that another interface still uses (an HVM's stubdomain interface goes offline when the guest unplugs the emulated card, while the PV interface keeps the address), and it only holds together with the qubesd change, because the worker fills chains from QubesDB again at every reload.

## 2. A start that fails before the domain is created leaves the qube's rules published

Not reproduced; from reading `QubesVM.start()`. `domain-pre-spawn` publishes the rules; if `createWithFlags()` then fails (a libvirt error), only `domain-start-failed` fires, not `domain-shutdown`, so the net qube keeps the rules of a qube that isn't running. They are that qube's current rules, so this matters only if the rules are tightened before the next start. A `domain-start-failed` handler in the net mixin would cover it.

## 3. An address changed by hand on a running qube

Not reproduced; from reading. `qvm-prefs <qube> ip` on a running qube doesn't re-attach the interface, which keeps the old address. Later firewall changes are published under the new address, and at shutdown the drop goes to the new address too; the old address keeps its last rules in the net qube.

## 4. IPv6 rules stay published when `ipv6` is switched off on a running qube

Not reproduced; pointed out in the plan review. `ip6` is `None` once the feature is off, so nothing is written for the IPv6 address at shutdown.

## 5. A qube that stops while qubesd is not running

Not reproduced. No `domain-shutdown` fires for it, so its rules stay published until the net qube restarts.

## 6. One unresolvable hostname stalls the worker for every qube behind that net qube

Seen on stock (first harness attempt, `attempt1-stock-harness-flaw/f2/dns-journal.txt`): with a DNS server that answers too late for systemd-resolved, one `getaddrinfo()` for one qube's `dsthost=` rule kept the single-threaded worker busy for more than a minute. In that time a newly started qube had no chain at all (blocked), and rule changes of every other qube waited. Robustness, not a boundary break by itself; it widens the window of note 1.

## 7. `vif-route-qubes offline` removes a shared address from the `downstream` set

Not reproduced; from reading `network/vif-route-qubes` L224-225. When an HVM's stubdomain interface goes offline at unplug, the address is deleted from the `downstream` anti-spoofing set although the PV interface still uses it. `qubes-firewall`'s own prerouting rule built from `/connected-ips` still covers the address.

## 8. Changing a qube's netvm while its old netvm shuts down fails with an unhandled exception in qubesd

Seen on stock 4.3.53-1 and with the fix alike (regress2 S01 in every arm of the end-to-end runs, `traces/*/regress2/s01-journal-excerpt.txt` in the proof folder): `qvm-prefs <client> netvm <other>` while the old netvm is shutting down answers `Failed to access 'netvm' property`, and qubesd logs `unhandled exception while calling ... admin.vm.property.Set ... arg=b'netvm'` with a traceback through `property.__set__`. The netvm is set to the new value anyway and the client works on the restarted net qube afterwards. Robustness (an error message and a traceback for a request that took effect), not a boundary break; not part of the pull request.

## 9. From the verifier lane, unchanged

`qubesdb.Error` (104) from `reload_connected_ips()` when a qube starts while its net qube shuts down (their finding 1, `bug:low`); duplicate jump rules after `kill -9` of `qubes-firewall`.
