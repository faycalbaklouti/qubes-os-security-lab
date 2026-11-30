# Qubes Firewall: Stopping or Restarting `qubes-firewall` Leaks Traffic From Blocked Qubes

- **Severity:** MEDIUM (Official Qubes Threat Model — `qvm-firewall` enforcement bypass on stop/restart)
- **Affected package:** `qubes-core-agent-linux` (verified live on fully updated Qubes OS 4.3.2 + `security-testing`: `qubes-core-agent-networking-4.3.48-1.fc44.noarch`)
- **Adversarial verification:** Confirmed by `anthropic/claude-fable-5-2` (calibrated from HIGH to MEDIUM; package upgrades use `--no-restart-on-upgrade`, so triggering requires stopping/restarting `qubes-firewall`).
- **Live `tcpdump` trace & replay:** [`.txt`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt) · [`.cast`](../../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast)
- **Verified patch:** [`patches/qubes-core-agent-linux-firewall-leaks.patch`](../../patches/qubes-core-agent-linux-firewall-leaks.patch) (verified in real Linux kernel `nftables` network namespace + 7/7 pytest pass)

## What Goes Wrong in Plain English
When `qubes-firewall` stops or restarts inside `sys-firewall` (or a VPN NetVM), `NftablesWorker.cleanup()` runs `delete table ip qubes-firewall` and `delete table ip6 qubes-firewall`. The base `table ip qubes` `forward` chain has `policy accept`, so every per-qube firewall rule configured in `dom0` (`qvm-firewall`) vanishes immediately.

In our live Qubes OS 4.3.2 (`4.3.48`) test with `personal` locked to `action=drop` in `dom0`:
- Before stopping: `tcpdump` on `sys-net eth0` captured **0 packets**.
- After `systemctl stop qubes-firewall`: `personal` immediately leaked real `ICMP`, `UDP`, `DNS`, and full `HTTP/1.1 200 OK` traffic onto `sys-net eth0` while `dom0` still reported `0 drop`.
- Even during a normal `systemctl restart qubes-firewall`: **9 UDP packets** from the `drop`-locked qube escaped onto `sys-net eth0` through the restart window.
- After applying our fail-closed `.nft` drop-in workaround and stopping `qubes-firewall` again: `tcpdump` captured **0 packets**.

## How It Was Fixed & Verified
- Changed `NftablesWorker.cleanup()` to flush only per-qube allow jumps (`flush chain ip/ip6 qubes-firewall qubes-forward`) while keeping the default-drop `forward` chains in place.
- Updated `init()` to atomically replace existing tables (`table ... {} ; delete table ... ; table ... { ... }`), and added an independent `table inet qubes-firewall-script-failed` drop rule when custom user firewall scripts exit non-zero (tested with real kernel `nft` on IPv6-disabled qubes).
- Step-by-step 3-terminal `tcpdump` PoC and immediate workaround: [`advisories/WORKAROUNDS.md`](../WORKAROUNDS.md).
