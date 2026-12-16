# FACTS for the Whonix/whonix-firewall#23 body (prose step input; not the body)

## Title
`enable-firewall: apply the lockdown in one transaction [bug:low]` (the commit subject plus the tag; the open PR's
title ends in "when possible", which no longer fits: the transaction is the normal path, the commands only a fallback).

## Symptom (visible, first, plain words)
If a restart of the Whonix firewall service fails on a running Whonix-Gateway (for example after a typo in a file under
`/usr/local/etc/whonix_firewall.d/`), packets that processes on the gateway itself send leave unfiltered for a moment,
before the lockdown's drop policies are in place.

## Who and when (visible)
- A gateway whose firewall restart fails while the network is up: an admin restarting the service after a config
  change, or the restarter after sdwdate if the config broke in between. Workstation traffic is not affected: IP
  forwarding is off on the gateway.
- Reported by viajred on the Whonix forum: https://forums.whonix.org/t/23583 . arraybolt3 there (post 4): with a working
  firewall loaded, "applying atomically would be the better option"; (post 2) the lockdown must still be applied as
  much as possible if something goes wrong.

## Cause (visible, one sentence)
`firewall_lockdown()` runs nine separate `nft` commands: the delete commands remove the loaded tables, and only the
last three add the chains with policy drop.

## The change (visible)
- `on_failure()` runs `firewall_lockdown()` with `nftables_cmd="echo"`, so it prints its nine statements, and pipes them
  to `nft --file -`, which applies them as one transaction. The loaded ruleset stays until the drop policies replace it.
- If `nft` rejects the transaction, the nine commands run one by one as before. On that path the short gap can still
  occur, but the lockdown applies as much as it can (post 2).
- `firewall_lockdown()` itself is unchanged, so the statements exist in one place. Diff: 4 added lines (3 of them a
  comment) and 1 changed line in `on_failure()`.

## Why this design (visible, one sentence)
It reuses the `${nftables_cmd}` hook the firewall scripts already use to build a ruleset and load it with one
`nft --file`, instead of writing the statements a second time (the previous version of this PR had them twice).

## Not changed (visible, one sentence)
Whether a failed restart should lock down at all, or keep the working ruleset (post 4), is left to the developers.

## Verification (for the bold Testing and verification fold: 3-5 sentences; decisive lines in plain folds; logs on PROOF_URL)
Live, Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, Xen 4.19.6), a throwaway Whonix-Gateway 18 connected to Tor with a
Whonix-Workstation 18 behind it. A `user` process on the gateway sent test packets to 192.0.2.0/24, which the firewall
never lets out, while a typo in `50_user.conf` (`INTERNAL_OPEN_PORTS+=" 91800 "`) made each restart fail. Captures ran
on the gateway's link in sys-firewall and on the uplink in sys-net. All on PROOF_URL.
| run | package | failed restarts | nft transactions in the lockdown | time with no output filter | test packets from the gateway on the uplink |
|---|---|---|---|---|---|
| stock (template) | 3:18.9-1 | 2 | 7, 7 | 339, 744 ms | 95, 73 |
| this change | 3:19.6-1 + this commit | 3 | 1, 1, 1 | none | 0, 0, 0 |
| master build | 3:19.6-1 | 2 | 7, 7 | 253, 346 ms | 55, 56 |
The master build and this build differ only in `enable-firewall`. Regression: after every failed restart, the restart
with the typo removed loaded the firewall and a page loaded over Tor from the gateway and from the workstation; no
workstation packet left the gateway. A failed restart on the workstation: 7 transactions stock, 1 with the change,
the same three drop chains, Tor works after the fix.

Decisive lines (verbatim, for the plain trace folds):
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
Regression (this change, trial 1, after removing the typo):
```text
systemctl restart whonix-firewall (config fixed): exit 0; state: active
fetch through Tor (gateway SocksPort), attempt 1: curl exit 0 {"IsTor":true,"IP":"87.106.76.226"}
```


Function level, from `function-arms.log` and `timing.log` on the proof page (Ubuntu 24.04 host, nftables 1.0.9, in a
network namespace, a small two-table ruleset loaded first unless noted):
| tree | nft transactions | ruleset afterwards |
|---|---|---|
| master | 7 | 3 chains with policy drop |
| this change | 1 | the same 3 chains |
| this change reverted | 7 | the same 3 chains |
| this change, `nft` stand-in that rejects `--file` | 7 | the same 3 chains |
| this change, nothing loaded first (as at boot) | 1 | the same 3 chains |
Lockdown duration, five runs each: master 52-64 ms, this change 19-33 ms, fallback (stand-in rejects the
transaction) 70-86 ms; with and without a ruleset loaded first. Shared host, so only the comparison matters.

Repository checks: `tests/test_firewall_dry_run.sh` 95 passed, 0 failed on master and on this commit, with
byte-identical generated rulesets; `tests/test_reloadfirewall_errexit.sh` passes on both; shellcheck 0.9.0 clean on
the changed file, as on master; `dpkg-buildpackage -b` on Debian 13: the package differs from the master build only in
`/usr/libexec/whonix-firewall/enable-firewall`.

## Limits
- The fallback ran only with the `nft` stand-in; a real `nft` accepts this transaction.
- Not run: Non-Qubes-Whonix, the host firewall, a gateway with IPv6 enabled, a live boot with the typo in place (the
  function run with nothing loaded covers that path).
- The lab is a nested, loaded KVM setup, so the gap lengths will differ on real hardware; whether packets leave doesn't.

## Kind
`[bug:low]`: only traffic that starts on the gateway itself, only during a failed restart; no security claim.

## Ending
`Related to` nothing on GitHub (the report is on the forum, linked above). Then the disclosure sentence, added by the
lane, not by the writer.
