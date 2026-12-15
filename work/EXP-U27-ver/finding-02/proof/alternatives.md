# The two alternatives that were tested and are not proposed

Files: `reviewed` = stricter check (do not forward while the service is enabled for the qube but not active), `requires` = `Requires=qubes-firewall.service` in `qubes-network.service`, `reverted` = stock files written back after both. Stock runs are repeated here for comparison.

### `qubes-firewall` fails on every start

| Run | Files | Window (s) | Allowed flow | Forbidden: UDP .77 / UDP .78 / TCP SYN | `ip_forward` 40 s after boot | `qubes-firewall` tables | `qubes-firewall` / `qubes-network` |
|---|---|---|---|---|---|---|---|
| `f2-stock-always-1` | stock | 65.4 | 516 | 516 / 516 / 104 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-stock-always-2` | stock | 47.8 | 426 | 426 / 426 / 85 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-reviewed-always` | stricter check | 45.2 | 0 | 0 / 0 / 0 | 0 | missing | activating (auto-restart) / activating (auto-restart) |
| `f2-reviewed-always-2` | stricter check | 46.0 | 0 | 0 / 0 / 0 | 0 | missing | activating (auto-restart) / activating (auto-restart) |
| `f2-requires-always` | `Requires=` | 46.6 | 0 | 0 / 0 / 0 | 0 | missing | activating (start) / inactive (dead) |
| `f2-reverted-always` | stock again (after the two alternatives) | 47.4 | 425 | 425 / 424 / 85 | 1 | missing | activating (auto-restart) / active (exited) |

### Only the first start fails; systemd restarts `qubes-firewall` 5 s later

| Run | Files | Forbidden from the firewall qube's start to the end of the window: UDP .77 / UDP .78 / TCP SYN | Allowed flow in the window | `ip_forward` / `qubes-network` 40 s after boot |
|---|---|---|---|---|
| `f2-stock-once` | stock | 4 / 4 / 1 | 445 | 1 / active (exited) |
| `f2-reviewed-once` | stricter check | 0 / 0 / 0 | 410 | 1 / active (exited) |
| `f2-requires-once` | `Requires=` | 0 / 0 / 0 | 0 | 0 / inactive (dead) |

### No failure injected (normal boot)

| Run | Files | Window (s) | Allowed flow | Forbidden: UDP .77 / UDP .78 / TCP SYN | First allowed packet after `qvm-start` returned |
|---|---|---|---|---|---|
| `f2-stock-none` | stock | 46.3 | 405 | 0 / 0 / 0 | 2.9 s |
| `f2-reviewed-none` | stricter check | 47.4 | 423 | 0 / 0 / 0 | 3.4 s |

### Stop, start, restart, reload, crash and rule changes on a normally booted firewall qube

Each cell: allowed flow, then UDP .77 / UDP .78 / TCP SYN counted in the step, then forwarding and the `qubes-firewall` tables at the snapshot taken in the step.

| Step | stock (`f2-stock-mkw`) | stricter check (`f2-reviewed-mkw`) | `Requires=` (`f2-requires-mkw`) |
|---|---|---|---|
| 0 normal: both services up | 79 allowed, 0 / 0 / 0; forwarding on, tables present | 78 allowed, 0 / 0 / 0; forwarding on, tables present | 78 allowed, 0 / 0 / 0; forwarding on, tables present |
| 1 systemctl restart qubes-firewall | 93 allowed, 1 / 1 / 0; forwarding on, tables present | 93 allowed, 2 / 2 / 0; forwarding on, tables present | 90 allowed, 0 / 0 / 0; forwarding on, tables present |
| 2 systemctl reload qubes-firewall | 82 allowed, 0 / 0 / 0; forwarding on, tables present | 86 allowed, 0 / 0 / 0; forwarding on, tables present | 94 allowed, 0 / 0 / 0; forwarding on, tables present |
| 3 crash: kill -9 of the qubes-firewall main process | 129 allowed, 0 / 0 / 0; forwarding on, tables present | 131 allowed, 0 / 0 / 0; forwarding on, tables present | 120 allowed, 0 / 0 / 0; forwarding on, tables present |
| 3 after the automatic restart | 59 allowed, 0 / 0 / 0; forwarding on, tables present | 59 allowed, 0 / 0 / 0; forwarding on, tables present | 58 allowed, 0 / 0 / 0; forwarding on, tables present |
| 4 rule change while running: accept 198.51.100.78 added | 69 allowed, 0 / 67 / 0 | 70 allowed, 0 / 68 / 0 | 69 allowed, 0 / 67 / 0 |
| 4 rule removed again | 70 allowed, 0 / 2 / 0 | 69 allowed, 0 / 2 / 0 | 70 allowed, 0 / 2 / 0 |
| 5 systemctl stop qubes-firewall (stopped by hand) | 101 allowed, 95 / 95 / 19; forwarding on, tables missing | 108 allowed, 102 / 102 / 20; forwarding on, tables missing | 6 allowed, 0 / 0 / 0; forwarding off, tables missing, `qubes-network` inactive (dead) |
| 5 systemctl start qubes-firewall | 115 allowed, 9 / 9 / 2; forwarding on, tables present | 125 allowed, 13 / 13 / 3; forwarding on, tables present | 0 allowed, 0 / 0 / 0; forwarding off, tables present, `qubes-network` inactive (dead) |

### `systemctl restart qubes-network` while `qubes-firewall` is stopped by hand

Each cell: allowed flow, then UDP .77 / UDP .78 / TCP SYN counted in the step, then forwarding and the `qubes-firewall` tables at the snapshot taken in the step.

| Step | stock (`f2-stock-netrestart`) | stricter check (`f2-reviewed-netrestart`) |
|---|---|---|
| 0 normal: both services up | 78 allowed, 0 / 0 / 0; forwarding on, tables present | 78 allowed, 0 / 0 / 0; forwarding on, tables present |
| 1 systemctl stop qubes-firewall (stopped by hand) | 88 allowed, 84 / 83 / 17; forwarding on, tables missing | 83 allowed, 78 / 78 / 16; forwarding on, tables missing |
| 2 systemctl restart qubes-network while qubes-firewall is stopped | 101 allowed, 101 / 102 / 21; forwarding on, tables missing | 6 allowed, 6 / 6 / 1; forwarding off, tables missing, `qubes-network` activating (auto-restart) |
| 3 systemctl start qubes-firewall | 157 allowed, 6 / 6 / 1; forwarding on, tables present | 151 allowed, 0 / 0 / 0; forwarding on, tables present |

### `qubes-firewall` service turned off for the net qube (`qvm-features <qube> service.qubes-firewall ''`)

| Run | Files | Seconds observed after `qvm-start` returned | Allowed flow | UDP .77 / UDP .78 / TCP SYN | State 15 s after boot: `qubes-firewall` / `qubes-network` / `ip_forward` |
|---|---|---|---|---|---|
| `f2-stock-disabled` | stock | 23.3 | 171 | 171 / 171 / 34 | inactive (dead) / active (exited) / 1 |
| `f2-reviewed-disabled` | stricter check | 23.3 | 190 | 190 / 190 / 38 | inactive (dead) / active (exited) / 1 |
