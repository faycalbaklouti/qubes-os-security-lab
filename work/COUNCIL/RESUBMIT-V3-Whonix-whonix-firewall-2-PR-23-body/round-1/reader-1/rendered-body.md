

If the firewall restart fails on a running Whonix-Gateway, packets from processes on the gateway itself briefly leave unfiltered. A typo in a file under `/usr/local/etc/whonix_firewall.d/` is enough to trigger it. The lockdown runs nine separate `nft` commands, deleting the loaded tables before the last three add the chains with policy drop. Workstation traffic is not affected because IP forwarding is off on the gateway.

`on_failure()` now runs `firewall_lockdown()` with `nftables_cmd="echo"` and pipes the printed statements to `nft --file -`. One transaction keeps the loaded ruleset in place until the drop policies replace it. If `nft` rejects the transaction, the commands run individually to apply as much of the lockdown as possible, but the gap can recur. Reusing the `${nftables_cmd}` hook avoids duplicating the statements.

viajred reported this on the forum: https://forums.whonix.org/t/23583. Whether to keep the working ruleset after a failed restart, as arraybolt3 suggested, remains your decision.

[collapsed: Testing and verification]

[collapsed: Before: stock package, first failed restart]

[collapsed: After: this change, first failed restart]

[collapsed: Regression: restart with the typo removed, this change]

Written with AI assistance: AI models confirmed the forum report, wrote this patch and this text, and ran the tests on a nested Qubes OS 4.3.2 system.
