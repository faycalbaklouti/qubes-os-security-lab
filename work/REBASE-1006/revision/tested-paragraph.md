Built as qubes-core-dom0 RPMs from main `e4f81ba1` and this branch, on bare-metal Qubes OS 4.3.2 ([record](<PROOF_URL>)):

| Per 4 minutes, 4 test qubes, 22-26 GiB free | main | this PR |
|---|---|---|
| Rebalances | 762, 770 | 0 |
| `memory/target` writes | 3,812, 3,860 | 0 |

Starting a qube with 85% of the available memory, memory pressure and a qube rebooting itself work as on main. The reboot test needed the same 3-line test-only fix in both builds: main's reboot handler calls `_check_reboot_counter()`, which doesn't exist.
