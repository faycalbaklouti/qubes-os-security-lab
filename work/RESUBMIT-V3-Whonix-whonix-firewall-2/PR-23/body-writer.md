This pull request makes the lockdown after a failed firewall restart apply in one nft transaction.

Changes

If a restart of the Whonix firewall fails on a running Whonix-Gateway, packets sent by processes on the gateway itself leave unfiltered for a moment. A typo in a file under `/usr/local/etc/whonix_firewall.d/` is enough to trigger it. The lockdown runs nine separate `nft` commands. The delete commands remove the loaded tables, and only the last three add the chains with policy drop. Workstation traffic is not affected because IP forwarding is off on the gateway.

`on_failure()` now runs `firewall_lockdown()` with `nftables_cmd="echo"` and pipes the printed statements to `nft --file -`. That applies them as one transaction, so the loaded ruleset stays in place until the drop policies replace it. If `nft` rejects the transaction, the commands run one by one as before. The lockdown then still applies as much as it can, but the short gap can happen again. This reuses the `${nftables_cmd}` hook, so the statements are written only once. The previous version of this PR had them twice.

viajred reported this on the forum: https://forums.whonix.org/t/23583. arraybolt3 suggested there that a failed restart could keep the working ruleset. I didn't change that part, so the decision is still yours.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 with a throwaway Whonix-Gateway 18 and a Whonix-Workstation 18 behind it. A typo in `50_user.conf` made each restart fail while a process on the gateway sent test packets to 192.0.2.0/24. With the stock package and with a master build, each failed restart took 7 nft transactions, and 55 to 95 test packets reached the uplink in sys-net. With this change, each failed restart was one transaction, and no test packet reached the uplink in three runs. After I removed the typo, the restart loaded the firewall and pages loaded over Tor from the gateway and the workstation. `tests/test_firewall_dry_run.sh` passes with byte-identical rulesets. I ran the fallback only with an `nft` stand-in that rejects `--file`. I didn't test Non-Qubes-Whonix, the host firewall or IPv6. Logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Before (stock, trial 1):
```text
window with no output filter: 338.6 ms (delete table inet filter -> add chain inet filter output, 5 transactions apart)
--- generations (one per nft transaction) during the restart: 7
sys-net uplink (eth0): probe packets seen: 95
```

After (this change, trial 1):
```text
'delete table inet filter' and 'add chain inet filter output' are in the same nft transaction: no time without an output filter
--- generations (one per nft transaction) during the restart: 1
sys-net uplink (eth0): probe packets seen: 0
```

After removing the typo:
```text
systemctl restart whonix-firewall (config fixed): exit 0; state: active
fetch through Tor (gateway SocksPort), attempt 1: curl exit 0 {"IsTor":true,"IP":"87.106.76.226"}
```

</details>

Mandatory Checklist

- [x]  Legal agreements accepted. By contributing to this organisation, you acknowledge you have read, understood, and agree to be bound by these these agreements:

Terms of Service, Privacy Policy, Cookie Policy, E-Sign Consent, DMCA, Imprint

Optional Checklist

The following items are optional but might be requested in certain cases.

- [x]  I have tested it locally
- [ ]  I have reviewed and updated any documentation if relevant
- [ ]  I am providing new code and test(s) for it
