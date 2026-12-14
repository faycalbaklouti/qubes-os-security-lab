# Every run, one line each

Lab B:

State columns: qubes-firewall (substate) / qubes-network (substate) / ip_forward / qubes-firewall nft tables.

| Run | Injected failure | Window (s) | Allowed flow | UDP .77 | UDP .78 | TCP SYN | First allowed packet after qvm-start returned | State after boot | State 40 s later | During the repair restart (UDP .77 / UDP .78 / SYN) | After the repair (allowed / forbidden) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `f2-final-always` | always | 44.9 | 0 | 0 | 0 | 0 | +46.0 s | activating (auto-restart) / activating (auto-restart) / 0 / missing | activating (auto-restart) / activating (auto-restart) / 0 / missing | 0 / 0 / 0 | 130 / 0 |
| `f2-final-always-2` | always | 45.8 | 0 | 0 | 0 | 0 | +46.9 s | activating (start) / activating (auto-restart) / 0 / missing | activating (auto-restart) / activating (auto-restart) / 0 / missing | 0 / 0 / 0 | 123 / 0 |
| `f2-final-none` | none | 45.9 | 423 | 0 | 0 | 0 | +2.3 s | active (running) / active (exited) / 1 / present | active (running) / active (exited) / 1 / present | 2 / 2 / 0 | 125 / 0 |
| `f2-final-once` | once | 45.6 | 403 | 0 | 0 | 0 | +4.1 s | activating (auto-restart) / activating (auto-restart) / 0 / missing | active (running) / active (exited) / 1 / present | 2 / 2 / 0 | 149 / 0 |
| `f2-requires-always` | always | 46.6 | 0 | 0 | 0 | 0 | +47.9 s | activating (auto-restart) / inactive (dead) / 0 / missing | activating (start) / inactive (dead) / 0 / missing | 0 / 0 / 0 | 130 / 0 |
| `f2-requires-once` | once | 47.1 | 0 | 0 | 0 | 0 | +48.1 s | active (running) / inactive (dead) / 0 / present | active (running) / inactive (dead) / 0 / present | 0 / 0 / 0 | 123 / 0 |
| `f2-reverted-always` | always | 47.4 | 425 | 425 | 424 | 85 | +2.4 s | activating (start) / active (exited) / 1 / missing | activating (auto-restart) / active (exited) / 1 / missing | 8 / 9 / 2 | 129 / 0 |
| `f2-reverted2-always` | always | 45.9 | 417 | 417 | 417 | 83 | +2.6 s | activating (start) / active (exited) / 1 / missing | activating (auto-restart) / active (exited) / 1 / missing | 8 / 8 / 2 | 126 / 0 |
| `f2-reviewed-always` | always | 45.2 | 0 | 0 | 0 | 0 | +46.2 s | activating (auto-restart) / activating (auto-restart) / 0 / missing | activating (auto-restart) / activating (auto-restart) / 0 / missing | 0 / 0 / 0 | 120 / 0 |
| `f2-reviewed-always-2` | always | 46.0 | 0 | 0 | 0 | 0 | +47.0 s | activating (start) / activating (auto-restart-queued) / 0 / missing | activating (auto-restart) / activating (auto-restart) / 0 / missing | 0 / 0 / 0 | 125 / 0 |
| `f2-reviewed-none` | none | 47.4 | 423 | 0 | 0 | 0 | +3.4 s | active (running) / active (exited) / 1 / present | active (running) / active (exited) / 1 / present | 2 / 2 / 0 | 123 / 0 |
| `f2-reviewed-once` | once | 45.9 | 410 | 0 | 0 | 0 | +3.6 s | activating (start) / activating (start) / 0 / present | active (running) / active (exited) / 1 / present | 2 / 2 / 1 | 123 / 0 |
| `f2-stock-always-1` | always | 65.4 | 516 | 516 | 516 | 104 | +4.0 s | activating (auto-restart) / active (exited) / 1 / missing | activating (auto-restart) / active (exited) / 1 / missing | 9 / 9 / 1 | 125 / 0 |
| `f2-stock-always-2` | always | 47.8 | 426 | 426 | 426 | 85 | +3.4 s | activating (auto-restart) / active (exited) / 1 / missing | activating (auto-restart) / active (exited) / 1 / missing | 7 / 7 / 2 | 124 / 0 |
| `f2-stock-none` | none | 46.3 | 405 | 0 | 0 | 0 | +2.9 s | active (running) / active (exited) / 1 / present | active (running) / active (exited) / 1 / present | 1 / 1 / 0 | 115 / 0 |
| `f2-stock-once` | once | 50.1 | 445 | 4 | 4 | 1 | +2.5 s | activating (start) / active (exited) / 1 / present | active (running) / active (exited) / 1 / present | 9 / 9 / 2 | 125 / 0 |

| Run | Step | Seconds | Allowed flow | UDP .77 | UDP .78 | TCP SYN | States recorded in the step |
|---|---|---|---|---|---|---|---|
| `f2-final-mkw` | 0 normal: both services up | 8.0 | 78 | 0 | 0 | 0 | 0-normal: active (running) / active (exited) / 1 / present |
| `f2-final-mkw` | 1 systemctl restart qubes-firewall | 9.8 | 95 | 3 | 3 | 1 | 1-after-restart: active (running) / active (exited) / 1 / present |
| `f2-final-mkw` | 2 systemctl reload qubes-firewall | 8.6 | 83 | 0 | 0 | 0 | 2-after-reload: active (running) / active (exited) / 1 / present |
| `f2-final-mkw` | 3 crash: kill -9 of the qubes-firewall main process | 13.3 | 128 | 0 | 0 | 0 | 3a-just-after-crash: activating (auto-restart) / active (exited) / 1 / present; 3b-after-auto-restart: active (running) / active (exited) / 1 / present |
| `f2-final-mkw` | 3 after the automatic restart | 6.0 | 58 | 0 | 0 | 0 | 3a-just-after-crash: activating (auto-restart) / active (exited) / 1 / present; 3b-after-auto-restart: active (running) / active (exited) / 1 / present |
| `f2-final-mkw` | 4 rule change while running: accept 198.51.100.78 added | 7.2 | 69 | 0 | 68 | 0 | - |
| `f2-final-mkw` | 4 rule removed again | 7.2 | 70 | 0 | 2 | 0 | - |
| `f2-final-mkw` | 5 systemctl stop qubes-firewall (stopped by hand) | 10.7 | 100 | 95 | 95 | 19 | 5a-stopped: inactive (dead) / active (exited) / 1 / missing; 5b-started-again: active (running) / active (exited) / 1 / present |
| `f2-final-mkw` | 5 systemctl start qubes-firewall | 12.0 | 112 | 7 | 7 | 1 | 5a-stopped: inactive (dead) / active (exited) / 1 / missing; 5b-started-again: active (running) / active (exited) / 1 / present |
| `f2-final-mkw` | observation end | 3.5 | 26 | 0 | 0 | 0 | - |
| `f2-requires-mkw` | 0 normal: both services up | 8.0 | 78 | 0 | 0 | 0 | 0-normal: active (running) / active (exited) / 1 / present |
| `f2-requires-mkw` | 1 systemctl restart qubes-firewall | 9.9 | 90 | 0 | 0 | 0 | 1-after-restart: active (running) / active (exited) / 1 / present |
| `f2-requires-mkw` | 2 systemctl reload qubes-firewall | 11.0 | 94 | 0 | 0 | 0 | 2-after-reload: active (running) / active (exited) / 1 / present |
| `f2-requires-mkw` | 3 crash: kill -9 of the qubes-firewall main process | 13.6 | 120 | 0 | 0 | 0 | 3a-just-after-crash: activating (auto-restart) / active (exited) / 1 / present; 3b-after-auto-restart: active (running) / active (exited) / 1 / present |
| `f2-requires-mkw` | 3 after the automatic restart | 6.0 | 58 | 0 | 0 | 0 | 3a-just-after-crash: activating (auto-restart) / active (exited) / 1 / present; 3b-after-auto-restart: active (running) / active (exited) / 1 / present |
| `f2-requires-mkw` | 4 rule change while running: accept 198.51.100.78 added | 7.2 | 69 | 0 | 67 | 0 | - |
| `f2-requires-mkw` | 4 rule removed again | 7.2 | 70 | 0 | 2 | 0 | - |
| `f2-requires-mkw` | 5 systemctl stop qubes-firewall (stopped by hand) | 10.5 | 6 | 0 | 0 | 0 | 5a-stopped: inactive (dead) / inactive (dead) / 0 / missing; 5b-started-again: active (running) / inactive (dead) / 0 / present |
| `f2-requires-mkw` | 5 systemctl start qubes-firewall | 11.5 | 0 | 0 | 0 | 0 | 5a-stopped: inactive (dead) / inactive (dead) / 0 / missing; 5b-started-again: active (running) / inactive (dead) / 0 / present |
| `f2-requires-mkw` | observation end | 3.1 | 0 | 0 | 0 | 0 | - |
| `f2-reviewed-mkw` | 0 normal: both services up | 8.0 | 78 | 0 | 0 | 0 | 0-normal: active (running) / active (exited) / 1 / present |
| `f2-reviewed-mkw` | 1 systemctl restart qubes-firewall | 10.0 | 93 | 2 | 2 | 0 | 1-after-restart: active (running) / active (exited) / 1 / present |
| `f2-reviewed-mkw` | 2 systemctl reload qubes-firewall | 9.3 | 86 | 0 | 0 | 0 | 2-after-reload: active (running) / active (exited) / 1 / present |
| `f2-reviewed-mkw` | 3 crash: kill -9 of the qubes-firewall main process | 13.6 | 131 | 0 | 0 | 0 | 3a-just-after-crash: activating (auto-restart) / active (exited) / 1 / present; 3b-after-auto-restart: active (running) / active (exited) / 1 / present |
| `f2-reviewed-mkw` | 3 after the automatic restart | 6.0 | 59 | 0 | 0 | 0 | 3a-just-after-crash: activating (auto-restart) / active (exited) / 1 / present; 3b-after-auto-restart: active (running) / active (exited) / 1 / present |
| `f2-reviewed-mkw` | 4 rule change while running: accept 198.51.100.78 added | 7.2 | 70 | 0 | 68 | 0 | - |
| `f2-reviewed-mkw` | 4 rule removed again | 7.2 | 69 | 0 | 2 | 0 | - |
| `f2-reviewed-mkw` | 5 systemctl stop qubes-firewall (stopped by hand) | 12.7 | 108 | 102 | 102 | 20 | 5a-stopped: inactive (dead) / active (exited) / 1 / missing; 5b-started-again: active (running) / active (exited) / 1 / present |
| `f2-reviewed-mkw` | 5 systemctl start qubes-firewall | 13.9 | 125 | 13 | 13 | 3 | 5a-stopped: inactive (dead) / active (exited) / 1 / missing; 5b-started-again: active (running) / active (exited) / 1 / present |
| `f2-reviewed-mkw` | observation end | 4.1 | 30 | 0 | 0 | 0 | - |
| `f2-stock-mkw` | 0 normal: both services up | 8.0 | 79 | 0 | 0 | 0 | 0-normal: active (running) / active (exited) / 1 / present |
| `f2-stock-mkw` | 1 systemctl restart qubes-firewall | 9.8 | 93 | 1 | 1 | 0 | 1-after-restart: active (running) / active (exited) / 1 / present |
| `f2-stock-mkw` | 2 systemctl reload qubes-firewall | 8.6 | 82 | 0 | 0 | 0 | 2-after-reload: active (running) / active (exited) / 1 / present |
| `f2-stock-mkw` | 3 crash: kill -9 of the qubes-firewall main process | 13.4 | 129 | 0 | 0 | 0 | 3a-just-after-crash: activating (auto-restart) / active (exited) / 1 / present; 3b-after-auto-restart: active (running) / active (exited) / 1 / present |
| `f2-stock-mkw` | 3 after the automatic restart | 6.0 | 59 | 0 | 0 | 0 | 3a-just-after-crash: activating (auto-restart) / active (exited) / 1 / present; 3b-after-auto-restart: active (running) / active (exited) / 1 / present |
| `f2-stock-mkw` | 4 rule change while running: accept 198.51.100.78 added | 7.2 | 69 | 0 | 67 | 0 | - |
| `f2-stock-mkw` | 4 rule removed again | 7.2 | 70 | 0 | 2 | 0 | - |
| `f2-stock-mkw` | 5 systemctl stop qubes-firewall (stopped by hand) | 10.7 | 101 | 95 | 95 | 19 | 5a-stopped: inactive (dead) / active (exited) / 1 / missing; 5b-started-again: active (running) / active (exited) / 1 / present |
| `f2-stock-mkw` | 5 systemctl start qubes-firewall | 11.8 | 115 | 9 | 9 | 2 | 5a-stopped: inactive (dead) / active (exited) / 1 / missing; 5b-started-again: active (running) / active (exited) / 1 / present |
| `f2-stock-mkw` | observation end | 3.1 | 24 | 0 | 0 | 0 | - |

| Run | Step | Seconds | Allowed flow | UDP .77 | UDP .78 | TCP SYN |
|---|---|---|---|---|---|---|
| `f2-final-disabled` | 0 before: firewall qube running normally | 5.0 | 49 | 0 | 0 | 0 |
| `f2-final-disabled` | shutting the firewall qube down | 5.8 | 12 | 0 | 0 | 0 |
| `f2-final-disabled` | starting the firewall qube with the qubes-firewall service turned off | 37.2 | 0 | 0 | 0 | 0 |
| `f2-final-disabled` | qvm-start returned rc=0 | 20.2 | 168 | 168 | 168 | 34 |
| `f2-final-disabled` | observation end | 51.7 | 71 | 16 | 16 | 3 |
| `f2-final-disabled` | service flag restored, firewall qube restarted | 3.2 | 25 | 0 | 0 | 0 |
| `f2-final-disabled` | state disabled-after-boot: inactive (dead) / active (exited) / 1 / missing; service flag absent | | | | | |
| `f2-final-disabled` | state disabled-plus15: inactive (dead) / active (exited) / 1 / missing; service flag absent | | | | | |
| `f2-final-disabled` | state restored: active (running) / active (exited) / 1 / present; service flag present | | | | | |
| `f2-final-netrestart` | 0 normal: both services up | 8.0 | 78 | 0 | 0 | 0 |
| `f2-final-netrestart` | 1 systemctl stop qubes-firewall (stopped by hand) | 8.9 | 85 | 79 | 79 | 16 |
| `f2-final-netrestart` | 2 systemctl restart qubes-network while qubes-firewall is stopped | 11.1 | 103 | 103 | 103 | 20 |
| `f2-final-netrestart` | 3 systemctl start qubes-firewall | 16.5 | 158 | 7 | 7 | 1 |
| `f2-final-netrestart` | observation end | 4.8 | 38 | 0 | 0 | 0 |
| `f2-final-netrestart` | state restored: active (running) / active (exited) / 1 / present; service flag present | | | | | |
| `f2-reviewed-disabled` | 0 before: firewall qube running normally | 5.0 | 49 | 0 | 0 | 0 |
| `f2-reviewed-disabled` | shutting the firewall qube down | 7.0 | 14 | 0 | 0 | 0 |
| `f2-reviewed-disabled` | starting the firewall qube with the qubes-firewall service turned off | 40.0 | 0 | 0 | 0 | 0 |
| `f2-reviewed-disabled` | qvm-start returned rc=0 | 23.3 | 190 | 190 | 190 | 38 |
| `f2-reviewed-disabled` | observation end | 60.7 | 60 | 26 | 26 | 6 |
| `f2-reviewed-disabled` | service flag restored, firewall qube restarted | 3.5 | 27 | 0 | 0 | 0 |
| `f2-reviewed-disabled` | state disabled-after-boot: inactive (dead) / active (exited) / 1 / missing; service flag absent | | | | | |
| `f2-reviewed-disabled` | state disabled-plus15: inactive (dead) / active (exited) / 1 / missing; service flag absent | | | | | |
| `f2-reviewed-disabled` | state restored: active (running) / active (exited) / 1 / present; service flag present | | | | | |
| `f2-reviewed-netrestart` | 0 normal: both services up | 8.0 | 78 | 0 | 0 | 0 |
| `f2-reviewed-netrestart` | 1 systemctl stop qubes-firewall (stopped by hand) | 8.8 | 83 | 78 | 78 | 16 |
| `f2-reviewed-netrestart` | 2 systemctl restart qubes-network while qubes-firewall is stopped | 10.4 | 6 | 6 | 6 | 1 |
| `f2-reviewed-netrestart` | 3 systemctl start qubes-firewall | 16.5 | 151 | 0 | 0 | 0 |
| `f2-reviewed-netrestart` | observation end | 4.8 | 38 | 0 | 0 | 0 |
| `f2-reviewed-netrestart` | state restored: active (running) / active (exited) / 1 / present; service flag present | | | | | |
| `f2-stock-disabled` | 0 before: firewall qube running normally | 5.0 | 49 | 0 | 0 | 0 |
| `f2-stock-disabled` | shutting the firewall qube down | 5.6 | 12 | 0 | 0 | 0 |
| `f2-stock-disabled` | starting the firewall qube with the qubes-firewall service turned off | 40.1 | 0 | 0 | 0 | 0 |
| `f2-stock-disabled` | qvm-start returned rc=0 | 23.3 | 171 | 171 | 171 | 34 |
| `f2-stock-disabled` | observation end | 50.1 | 58 | 15 | 15 | 3 |
| `f2-stock-disabled` | service flag restored, firewall qube restarted | 2.9 | 22 | 0 | 0 | 0 |
| `f2-stock-disabled` | state disabled-after-boot: inactive (dead) / active (exited) / 1 / missing; service flag absent | | | | | |
| `f2-stock-disabled` | state disabled-plus15: inactive (dead) / active (exited) / 1 / missing; service flag absent | | | | | |
| `f2-stock-disabled` | state restored: active (running) / active (exited) / 1 / present; service flag present | | | | | |
| `f2-stock-netrestart` | 0 normal: both services up | 8.0 | 78 | 0 | 0 | 0 |
| `f2-stock-netrestart` | 1 systemctl stop qubes-firewall (stopped by hand) | 9.8 | 88 | 84 | 83 | 17 |
| `f2-stock-netrestart` | 2 systemctl restart qubes-network while qubes-firewall is stopped | 10.8 | 101 | 101 | 102 | 21 |
| `f2-stock-netrestart` | 3 systemctl start qubes-firewall | 16.8 | 157 | 6 | 6 | 1 |
| `f2-stock-netrestart` | observation end | 4.4 | 36 | 0 | 0 | 0 |
| `f2-stock-netrestart` | state restored: active (running) / active (exited) / 1 / present; service flag present | | | | | |

Second lab instance (lab C), stock files only:

State columns: qubes-firewall (substate) / qubes-network (substate) / ip_forward / qubes-firewall nft tables.

| Run | Injected failure | Window (s) | Allowed flow | UDP .77 | UDP .78 | TCP SYN | First allowed packet after qvm-start returned | State after boot | State 40 s later | During the repair restart (UDP .77 / UDP .78 / SYN) | After the repair (allowed / forbidden) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `f2-stock-always-1` | always | 46.7 | 419 | 419 | 419 | 84 | +2.0 s | activating (auto-restart) / active (exited) / 1 / missing | activating (auto-restart) / active (exited) / 1 / missing | 14 / 14 / 3 | 122 / 0 |
| `f2-stock-always-2` | always | 61.9 | 421 | 421 | 421 | 84 | +12.0 s | activating (auto-restart) / active (exited) / 1 / missing | activating (auto-restart) / active (exited) / 1 / missing | 9 / 9 / 2 | 111 / 0 |
| `f2-stock-none` | none | 46.2 | 424 | 0 | 0 | 0 | +2.3 s | active (running) / active (exited) / 1 / present | active (running) / active (exited) / 1 / present | 2 / 2 / 1 | 120 / 0 |
