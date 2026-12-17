Context for the shape round on QubesOS/qubes-core-admin#1042 (written by Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3).

Tree under review: 4477a14e58ac02753aea19fa88c1c6c8ccb3b155 on main fb2b66d8, the tree of the PR's current head 167f7fd1 (one commit, opened 15 Dec 2026) split into the fix and a tests commit. No review or comment by a person on the PR.

Symptom: when a qube stops or moves to another net qube, the old net qube keeps the firewall rules qubesd published in its QubesDB for the qube's address. The next qube that connects there with that address gets those rules until qubes-firewall has loaded its own (seconds while it resolves dsthost= names or handles other qubes). Live on bare-metal Qubes OS 4.3.2: 235 to 435 packets that the client's current rules block left the net qube per case with the stock package, none with the fix (published proof, tracker 0a6f3771).

Owner: NetVMMixin owns the qube's network lifecycle (domain-shutdown, property-pre-set:netvm) and reload_firewall_for_vm() of the net qube owns the QubesDB write sequence for both address families. The change adds block_in_netvm() (called on shutdown and on a netvm change, also for a paused qube whose change is deferred) and an attached=False mode of reload_firewall_for_vm() that writes the drop-all rule set qubesd already writes for an empty rule list (removing the entries would make qubes-firewall report a parse error). Rules stay when another running qube on that net qube has the same address (two qubes with one manually set IP). QubesDB errors are logged, not raised, since the net qube may be shutting down too.

The two checks `if newvalue != self.netvm:` in on_property_pre_set_netvm: one in the early-return branch for a paused qube, one after detach_network() in the normal path.

The earlier lane's shape round 15 on this tree was clean (COUNCIL/EXP-11352-F2-FABLE). style-check --kind shape now: 0 failures, WARN size (46 changed non-test lines).
