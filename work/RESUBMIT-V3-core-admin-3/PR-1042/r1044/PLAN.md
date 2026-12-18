# PLAN: can #1042's drop-all write in property-set:netvm stop a default_netvm change? (round 3)

ben-grande on our draft #1044 (comment 7821201640, 17 Dec 21:15 UTC): "It also doesn't fix the original issue: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989, because `detach_network` failure can break the loop also." #1042's revision c99659fd writes its drop-all rules in property-set:netvm. An exception there skips the rest of that qube's handler (the attach to the new net qube) and, in a default_netvm change, the later qubes of the loop in `Qubes.on_property_set_default_netvm()`.

## What the write can raise (c99659fd on main fb2b66d8)
`on_property_set_netvm()` calls `block_in_netvm(old netvm, saved addresses)`, which catches `qubesdb.Error` around `untrusted_qdb` and `reload_firewall_for_vm(vm, blocked_addresses=...)`. QubesDB: a failed connect makes `untrusted_qdb` return None, and `rm` and `write` raise `qubesdb.Error`. The binding maps EINTR to `OSError`, which stays uncaught without a demonstrated case. The shared-address check can raise `libvirtError`. It calls `other.is_running()` for another qube behind the old net qube with the same address (a manually set IP). If qubesd has no cached state for that qube (`_is_running` is None after a failed kill), libvirt is asked, and a dead connection that can't be reopened raises.

## Decision: A
Also catch `libvirt.libvirtError` in `block_in_netvm()` and log it with the existing warning, as net.py does for per-qube network steps (`on_domain_started_net()`). A failed shared-address check no longer stops the handler before it can attach the qube. Rejected: B (rely on #1044's catch in the loop, which misses direct changes and the skipped attach, and #1044 is a draft) and C (`except Exception`). The revision also handles libvirt errors during cleanup. The QubesDB catch already exists.

## The pre-set probe stays (round 2 RESPONSES, point 1)
The snapshot needs `self.netvm.is_running()`, because otherwise loading a saved netvm loop follows the loop while reading `ip6` (test_148). A failed libvirt lookup isn't cached. A scratch run used an old net qube unknown to libvirt, a paused qube first and a lookup that fails the second time. On main, the new default is stored and then main's own `oldvalue.is_running()` in the set handler breaks the loop. On the branch, the probe refuses the change before it's stored. The paused qube keeps its deferred feature in both cases. So the probe makes the change fail earlier, and adds no failure main doesn't already have.

## Firewall safety of a failed write
A failed update can leave the previous rules active in the old net qube, as on main. A paused qube defers its detach until it resumes. If the write succeeds, the old net qube keeps the drop-all rules after the client resumes (test_147). A set of entries that was removed but not rewritten has no `policy`. qubes-firewall reports that as a parse error and blocks the address when it next reads it (qubesagent/firewall.py:122-123, 313-318).

## Not in scope (tracker note, and the #1044 lane is told)
In the same handler, main's `reload_connected_ips()` and `oldvalue.is_running()` have no catch. An unreachable QubesDB (`qubesdb.Error`, which #1044's catch doesn't cover) or such a libvirt error still stops the loop.

## Tests (tests commit only; tree 3d32d322: fix 92df3379, tests 8425caef)
`test_213_default_netvm_change_firewall` in `qubes/tests/app.py`, with the real `qubes.Qubes` app as in test_208 and test_209. The template stays on netvm1 with the first client's address, and its `is_running()` raises `libvirtError`. `app.default_netvm = netvm2` must complete, with a warning on the first client's log. `attach_network` must be called for `test-alt-dvm` and `test-dvm`. The second client's entries in netvm1 must be exactly `{base: "", base + "/policy": "drop"}`. Results: fails on c99659fd's fix (the libvirtError) and on main (no warning), passes with A. Our own tests were compacted to make room, with no check weakened. style-check shape: 120 test code lines for 36 non-test lines (WARN). Full CI on each commit.

## Live proof (perf2bm: bare-metal Qubes OS 4.3.2, dom0 without KSM, only dom0 running now; aws3, aws4 and e2e1 don't answer)
Safety: the whole run holds /root/e2e/LOCK, with SWAP.log START and END and the boot_id in every log. It lists every qube that inherits the default and stops unless each one outside the test set is halted. Before any change it records the default in qubesd and qubes.xml, and the active and enabled state of libvirtd, virtxend and their sockets. An EXIT trap restores the default, the services and sockets, the stock package and the qube list. All of them are checked with `rpm -V` before the lock is released.
Qubes: throwaway net qubes A and B (netvm none), clients c1 and c2 that follow the default, started once so libvirt knows them, and S on A with c1's manually set address. c1 sorts before c2. Packages in turn: stock 4.3.53, then the previous revision (4.3.53 plus c99659fd's fix), then 4.3.53 plus the new fix, then stock again.
- N1 (all packages): c1 and c2 running, default A -> B. A's entries for both addresses before and after, and both clients on B.
- N2 (all packages): c1 paused when the default changes, then unpaused. A's entries for c1 before, after the change and after the resume, and c1 ends up on B.
- F1 (previous and new package): A restarted, c1 and c2 halted, S running, both clients' A entries recorded. Stop libvirt (virtxend and its sockets), `qvm-kill S` (fails, so qubesd loses S's cached state), `qubes-prefs default_netvm B`, start libvirt again, and record how long it was down. The journal must name the failing call: on the previous package the traceback through `reload_firewall_for_vm()` into `is_running()`, on the new package the warning on c1's log. Record c2's A entries (absent before, drop-only after on the new package and still absent on the previous one) and the default in qubesd and qubes.xml.
If F1 can't be completed with both packages, the revision is held.

## Text
The sentence leads with the firewall behaviour, with the #1044 discussion in a reference line. The body is regenerated from the final diff and FACTS.md (prose_writer.py), with the bold Testing and verification fold first, then a cut-only prose round.
