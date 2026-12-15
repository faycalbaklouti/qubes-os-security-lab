- Stock files, `qubes-firewall` failing on every start: every forbidden packet passes for the whole window, in two
  runs in lab B (516 / 516 / 104 in 65.4 s and 426 / 426 / 85 in 47.8 s; UDP .77 / UDP .78 / TCP SYN) and two in a
  second lab (419 / 419 / 84 and 421 / 421 / 84); `ip_forward` is 1 and the `qubes-firewall` tables are missing
  (`README.md` tables, `runs/f2-stock-always-*/fw-state-plus40.txt`).
- Changed files (final commit `ad4c56c4`): no packet, forbidden or allowed, in two runs (44.9 s and 45.8 s);
  `ip_forward` 0; the journal says `qubes-firewall has failed, not enabling IP forwarding` (`runs/f2-final-always*/`).
- Stock files written back after it: 417 / 417 / 83 in 45.9 s (`runs/f2-reverted2-always/`).
- One-off failure: stock lets 4 / 4 / 1 packets through before systemd's restart; with the change none pass and
  forwarding comes up by itself (`runs/f2-stock-once/`, `runs/f2-final-once/`, journal excerpt in `README.md`).
- Must keep working, changed files next to the same steps on stock files: normal boot, restart, reload, `kill -9`,
  rule change, stop and start by hand, restart of `qubes-network` after a manual stop, service turned off
  (`README.md`, section "Must keep working"; runs `f2-final-*` and `f2-stock-*`).
- Every run's capture file agrees with its packet log (`logs/pcap-checks.txt`, 29 runs).
- No qube can cause the failed start: before READY the daemon only creates its tables and runs local scripts
  (`logs/firewall-start-order.txt`).
- Nothing forbidden passed while the firewall qube shut down or booted normally, in any run
  (`logs/shutdown-and-boot-phases.txt`).
- Current `main`: the two files and `qubesagent/firewall.py` are byte-identical between v4.3.48 (the tested package)
  and `main` 573c5c05 (`logs/source-identity.log`, `logs/firewall-start-order.txt`).
