If the firewall restart fails on a running Whonix-Gateway, packets from processes on the gateway itself briefly leave unfiltered. A typo in a file under `/usr/local/etc/whonix_firewall.d/` is enough to trigger it. The lockdown runs nine separate `nft` commands, deleting the loaded tables before the last three add the chains with policy drop. Workstation traffic is not affected because IP forwarding is off on the gateway.

`on_failure()` now runs `firewall_lockdown()` with `nftables_cmd="echo"` and pipes the printed statements to `nft --file -`. One transaction keeps the loaded ruleset in place until the drop policies replace it. If `nft` rejects the transaction, the commands run individually to apply as much of the lockdown as possible, but the gap can recur. Reusing the `${nftables_cmd}` hook avoids duplicating the statements.

viajred reported this on the forum: https://forums.whonix.org/t/23583. Whether to keep the working ruleset after a failed restart, as arraybolt3 suggested, remains your decision.

<details><summary><strong>Testing and verification</strong></summary>

I tested this on Qubes OS 4.3.2 with a throwaway Whonix-Gateway 18 and a Whonix-Workstation 18 behind it, where a typo in `50_user.conf` made each restart fail while a process on the gateway sent test packets to 192.0.2.0/24. With both the stock package and a master build, each failed restart took 7 nft transactions and let 55 to 95 test packets reach the sys-net uplink. With this change, all three failed restarts took one transaction each. No test packets reached the uplink. After the typo was removed, the firewall loaded again, pages loaded over Tor from the gateway and the workstation, and the repository's dry-run tests pass with byte-identical rulesets. The fallback ran only with an `nft` stand-in that rejects `--file`, and Non-Qubes-Whonix, the host firewall and an IPv6-enabled gateway weren't tested.

Logs, captures and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/Whonix__whonix-firewall__23-one-transaction/README.md

</details>

<details><summary>Before: stock package, first failed restart</summary>

```text
window with no output filter: 338.6 ms (delete table inet filter -> add chain inet filter output, 5 transactions apart)
--- generations (one per nft transaction) during the restart: 7
sys-net uplink (eth0): probe packets seen: 95
```

</details>

<details><summary>After: this change, first failed restart</summary>

```text
'delete table inet filter' and 'add chain inet filter output' are in the same nft transaction: no time without an output filter
--- generations (one per nft transaction) during the restart: 1
sys-net uplink (eth0): probe packets seen: 0
```

</details>

<details><summary>Regression: restart with the typo removed, this change</summary>

```text
systemctl restart whonix-firewall (config fixed): exit 0; state: active
Dec 16 07:27:01 host enable-firewall[9957]: 2026-12-16 07:27:01 - whonix-gateway-firewall - OK: Whonix firewall loaded.
```

</details>

Written with AI assistance: AI models confirmed the forum report, wrote this patch and this text, and ran the tests on a nested Qubes OS 4.3.2 system.
