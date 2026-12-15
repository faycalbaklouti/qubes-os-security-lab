# finding-02 proof runs

Each folder is one run of `t3_boot_case` or a regression test from `../../raw/tools/tests5.sh` (driver `../../raw/tools/batchF.sh`; the first stock run, `t3-nftfail-boot`, comes from `batchC.sh` and `tests3.sh`). Every folder has `events.log` (dom0 events), `timeline.txt` (arrivals at the upstream qube per kind and interval), `summary.txt`, `sniff.log` and `upstream-vif.pcap` (raw arrivals), `probe-e2e-u27-c1.log`, plus the unit and service state captured in the firewall qube:

- `fwa-state-after-boot.txt`: `systemctl is-active qubes-firewall qubes-network`, `ip_forward`, `nft list tables`, the unit file in use and its sha256, right after `qvm-start` returned.
- `fwa-state-plus20.txt`: the same 20 s later, with the boot journal of both units.
- `fwa-recover.txt`: state after the test removed the failure and started the services.

Failure injection: `../../raw/tools/nft-wrapper.sh`, installed as `/usr/local/sbin/nft` and `/usr/local/bin/nft` in the firewall qube; it fails only when its parent process is `qubes-firewall` and a flag file exists (`/rw/config/u27-nft-fail-boot`: every call; `/rw/config/u27-nft-fail-once`: the first call after boot only).

| Folder | Unit file | Failure |
|---|---|---|
| `t3-nftfail-boot` | stock | every call |
| `t3-boot-stock-2`, `t3-boot-stock-3` | stock | every call |
| `t3-boot-stock-once` | stock | first call only |
| `t3-fwrestart-stock` | stock | none; 5 x `systemctl restart qubes-firewall` with c1 set to drop everything |
| `fix-install` | patched installed in the template (`template-patched-unit.txt`: sha256, `rpm -V`, `diff -u`) | |
| `t3-boot-patched-1` | patched | every call |
| `t3-boot-patched-once` | patched | first call only |
| `t3-boot-patched-ok` | patched | none (normal boot) |
| `t3-fwrestart-patched` | patched | none; 5 restarts as above |
| `t2fix-kill-e2e-u27-vpn` | patched | none; the WireGuard qube killed and started, client `vc` sending |
| `t5-fwdisabled-e2e-u27-fwb` | patched | none; `qvm-service e2e-u27-fwb qubes-firewall off`, boot |
| `fix-revert` | stock restored in the template (`template-reverted-unit.txt`) | |
| `t3-boot-reverted-1` | stock again | every call |

Nested lab, KSM on at L0; no timing claim beyond the order of events.
