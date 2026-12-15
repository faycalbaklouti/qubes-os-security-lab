# Context for the PR 23 plan

## Forum thread https://forums.whonix.org/t/23583 (Whonix forum, Sep 2026), developer posts verbatim
arraybolt3, post 2: "The lockdown only gets called if something goes wrong while trying to apply the firewall. ... The
lockdown function's goal is to fix this as quickly and thoroughly as possible. Changing it to be atomic would a) slow it
down, increasing the amount of time the system is (kind of, but not really) wide open, and b) refuse to partially apply
the lockdown if anything goes wrong during the lockdown process, introducing the potential for the lockdown to fail
catastrophically. Non-atomic application is safer than atomic here and is done by design. The usual firewall application
is done atomically, since that firewall configuration needs to be entirely applied to be safe. If it can't be entirely
applied, the lockdown has to be applied as much as possible."
arraybolt3, post 4 (latest): "If there's a working firewall in place, the lockdown mechanism will strip that away
momentarily before applying lockdown in the event of a firewall restart failure. In that instance applying atomically
would be the better option. There wouldn't be a risk of catastrophic failure because a working firewall would already be
loaded. That raises the question of whether it even makes sense to call firewall_lockdown if firewall application fails
during a firewall restart. It makes sense during initial bootup, but during a restart, it will take a working network
connection with a working firewall and turn it into a broken network connection. Arguably it would be better to just keep
the existing firewall if the new one can't be loaded."

## How the firewall scripts load their ruleset (firewall-common at master 919cbd69)
  [ -n "${nftables_cmd:-}" ] || nftables_cmd="write_nft_script"
  write_nft_script() { printf '%s\n' "$*" | tee -a "${firewall_script}" >/dev/null; }
  nft_load() { ...; nft --file "${firewall_script}"; }
enable-firewall does not source firewall-common; it sets nftables_cmd="${nftables_cmd:-nft}" itself (line 40).
on_failure() is called as "/usr/bin/whonix_firewall || on_failure", and calls "firewall_lockdown || true", so errexit is
not in effect inside firewall_lockdown (each command runs whatever the previous one returned).

## Option D checked in a network namespace on Ubuntu (nft 1.0.9, bash 5.2.21), with a ruleset loaded first
"nftables_cmd=echo firewall_lockdown" printed exactly the nine statements, and nftables_cmd was still "nft" afterwards.
Real nft: nft monitor showed the old tables deleted and the three drop chains added in 1 generation.
Stand-in that refuses --file: "transaction refused", then 7 generations, the same three chains with policy drop.

## Live results of the current head (13 Dec, Qubes-Whonix 18 gateway, 3 failed restarts each)
3:19.5-1: 59, 95, 62 probe packets from the gateway on the sys-net uplink; with the fix: 0, 0, 0; workstation traffic
never left the gateway (ip_forward 0).
