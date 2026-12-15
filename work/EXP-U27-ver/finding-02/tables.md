### `qubes-firewall` fails on every start

| Run | Files | Window (s) | Allowed flow | Forbidden: UDP .77 / UDP .78 / TCP SYN | `ip_forward` 40 s after boot | `qubes-firewall` tables | `qubes-firewall` / `qubes-network` |
|---|---|---|---|---|---|---|---|
| `f2-stock-always-1` | stock | 65.4 | 516 | 516 / 516 / 104 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-stock-always-2` | stock | 47.8 | 426 | 426 / 426 / 85 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-final-always` | this change | 44.9 | 0 | 0 / 0 / 0 | 0 | missing | activating (auto-restart) / activating (auto-restart) |
| `f2-final-always-2` | this change | 45.8 | 0 | 0 / 0 / 0 | 0 | missing | activating (auto-restart) / activating (auto-restart) |
| `f2-reverted2-always` | stock again | 45.9 | 417 | 417 / 417 / 83 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-stock-always-1` (lab C) | stock | 46.7 | 419 | 419 / 419 / 84 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-stock-always-2` (lab C) | stock | 61.9 | 421 | 421 / 421 / 84 | 1 | missing | activating (auto-restart) / active (exited) |

### Only the first start fails; systemd restarts `qubes-firewall` 5 s later

| Run | Files | Forbidden from the firewall qube's start to the end of the window: UDP .77 / UDP .78 / TCP SYN | Allowed flow in the window | `ip_forward` / `qubes-network` 40 s after boot |
|---|---|---|---|---|
| `f2-stock-once` | stock | 4 / 4 / 1 | 445 | 1 / active (exited) |
| `f2-final-once` | this change | 0 / 0 / 0 | 403 | 1 / active (exited) |

### No failure injected (normal boot)

| Run | Files | Window (s) | Allowed flow | Forbidden: UDP .77 / UDP .78 / TCP SYN | First allowed packet after `qvm-start` returned |
|---|---|---|---|---|---|
| `f2-stock-none` | stock | 46.3 | 405 | 0 / 0 / 0 | 2.9 s |
| `f2-final-none` | this change | 45.9 | 423 | 0 / 0 / 0 | 2.3 s |
| `f2-stock-none` (lab C) | stock | 46.2 | 424 | 0 / 0 / 0 | 2.3 s |

### Stop, start, restart, reload, crash and rule changes on a normally booted firewall qube

Each cell: allowed flow, then UDP .77 / UDP .78 / TCP SYN counted in the step, then forwarding and the `qubes-firewall` tables at the snapshot taken in the step.

| Step | stock (`f2-stock-mkw`) | this change (`f2-final-mkw`) |
|---|---|---|
| 0 normal: both services up | 79 allowed, 0 / 0 / 0; forwarding on, tables present | 78 allowed, 0 / 0 / 0; forwarding on, tables present |
| 1 systemctl restart qubes-firewall | 93 allowed, 1 / 1 / 0; forwarding on, tables present | 95 allowed, 3 / 3 / 1; forwarding on, tables present |
| 2 systemctl reload qubes-firewall | 82 allowed, 0 / 0 / 0; forwarding on, tables present | 83 allowed, 0 / 0 / 0; forwarding on, tables present |
| 3 crash: kill -9 of the qubes-firewall main process | 129 allowed, 0 / 0 / 0; forwarding on, tables present | 128 allowed, 0 / 0 / 0; forwarding on, tables present |
| 3 after the automatic restart | 59 allowed, 0 / 0 / 0; forwarding on, tables present | 58 allowed, 0 / 0 / 0; forwarding on, tables present |
| 4 rule change while running: accept 198.51.100.78 added | 69 allowed, 0 / 67 / 0 | 69 allowed, 0 / 68 / 0 |
| 4 rule removed again | 70 allowed, 0 / 2 / 0 | 70 allowed, 0 / 2 / 0 |
| 5 systemctl stop qubes-firewall (stopped by hand) | 101 allowed, 95 / 95 / 19; forwarding on, tables missing | 100 allowed, 95 / 95 / 19; forwarding on, tables missing |
| 5 systemctl start qubes-firewall | 115 allowed, 9 / 9 / 2; forwarding on, tables present | 112 allowed, 7 / 7 / 1; forwarding on, tables present |

### `systemctl restart qubes-network` while `qubes-firewall` is stopped by hand

Each cell: allowed flow, then UDP .77 / UDP .78 / TCP SYN counted in the step, then forwarding and the `qubes-firewall` tables at the snapshot taken in the step.

| Step | stock (`f2-stock-netrestart`) | this change (`f2-final-netrestart`) |
|---|---|---|
| 0 normal: both services up | 78 allowed, 0 / 0 / 0; forwarding on, tables present | 78 allowed, 0 / 0 / 0; forwarding on, tables present |
| 1 systemctl stop qubes-firewall (stopped by hand) | 88 allowed, 84 / 83 / 17; forwarding on, tables missing | 85 allowed, 79 / 79 / 16; forwarding on, tables missing |
| 2 systemctl restart qubes-network while qubes-firewall is stopped | 101 allowed, 101 / 102 / 21; forwarding on, tables missing | 103 allowed, 103 / 103 / 20; forwarding on, tables missing |
| 3 systemctl start qubes-firewall | 157 allowed, 6 / 6 / 1; forwarding on, tables present | 158 allowed, 7 / 7 / 1; forwarding on, tables present |

### `qubes-firewall` service turned off for the net qube (`qvm-features <qube> service.qubes-firewall ''`)

| Run | Files | Seconds observed after `qvm-start` returned | Allowed flow | UDP .77 / UDP .78 / TCP SYN | State 15 s after boot: `qubes-firewall` / `qubes-network` / `ip_forward` |
|---|---|---|---|---|---|
| `f2-stock-disabled` | stock | 23.3 | 171 | 171 / 171 / 34 | inactive (dead) / active (exited) / 1 |
| `f2-final-disabled` | this change | 20.2 | 168 | 168 / 168 / 34 | inactive (dead) / active (exited) / 1 |
