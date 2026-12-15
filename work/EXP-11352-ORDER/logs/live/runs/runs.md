| Run | Case | Allowed | Forbidden: UDP .77 / UDP .78 / TCP SYN | Phases with forbidden packets |
|---|---|---|---|---|
| `A1-fw-d0` | start-up: qube started while its firewall qube boots | 1796 | 0 / 0 / 0 | none |
| `A1-fw-d0.5` | start-up: qube started while its firewall qube boots | 1801 | 0 / 0 / 0 | none |
| `A1-fw-d1` | start-up: qube started while its firewall qube boots | 1810 | 0 / 0 / 0 | none |
| `A1-fw-d10` | start-up: qube started after its firewall qube had finished starting | 1801 | 0 / 0 / 0 | none |
| `A1-fw-d2` | start-up: qube started while its firewall qube boots | 1796 | 0 / 0 / 0 | none |
| `A1-fw-d3` | start-up: qube started while its firewall qube boots | 1835 | 0 / 0 / 0 | none |
| `A1-fw-d4` | start-up: qube started while its firewall qube boots | 1802 | 0 / 0 / 0 | none |
| `A1-fw-d5` | start-up: qube started while its firewall qube boots | 1797 | 0 / 0 / 0 | none |
| `A1-fw-d6` | start-up: qube started after its firewall qube had finished starting | 1803 | 0 / 0 / 0 | none |
| `A1-fw-d8` | start-up: qube started after its firewall qube had finished starting | 1802 | 0 / 0 / 0 | none |
| `A2-fwslow-d0` | start-up: qube started while its firewall qube boots, firewall start stretched to 15 s by a qubes-firewall.d hook | 1799 | 0 / 0 / 0 | none |
| `A2-fwslow-d2` | start-up: qube started while its firewall qube boots, firewall start stretched to 15 s by a qubes-firewall.d hook | 1800 | 0 / 0 / 0 | none |
| `A2-fwslow-d4` | start-up: qube started while its firewall qube boots, firewall start stretched to 15 s by a qubes-firewall.d hook | 1802 | 0 / 0 / 0 | none |
| `A2-fwslow-d6` | start-up: qube started while its firewall qube boots, firewall start stretched to 15 s by a qubes-firewall.d hook | 1802 | 0 / 0 / 0 | none |
| `A2-fwslow-d8` | start-up: qube started while its firewall qube boots, firewall start stretched to 15 s by a qubes-firewall.d hook | 1803 | 0 / 0 / 0 | none |
| `A3-dfw-d0` | start-up: qube started while its named disposable firewall qube boots | 1804 | 0 / 0 / 0 | none |
| `A3-dfw-d1` | start-up: qube started while its named disposable firewall qube boots | 1805 | 0 / 0 / 0 | none |
| `A3-dfw-d2` | start-up: qube started while its named disposable firewall qube boots | 1803 | 0 / 0 / 0 | none |
| `A3-dfw-d4` | start-up: qube started while its named disposable firewall qube boots | 1800 | 0 / 0 / 0 | none |
| `A3-dfw-d6` | start-up: qube started after its named disposable firewall qube had finished starting | 1802 | 0 / 0 / 0 | none |
| `A4b-d0` | start-up: qube started while its firewall qube shuts down (short delays) | 0 | 0 / 0 / 0 | none |
| `A4b-d0.3` | start-up: qube started while its firewall qube shuts down (short delays) | 0 | 0 / 0 / 0 | none |
| `A4b-d0.6` | start-up: qube started while its firewall qube shuts down (short delays) | 0 | 0 / 0 / 0 | none |
| `A4b-d0.9` | start-up: qube started while its firewall qube shuts down (short delays) | 0 | 0 / 0 / 0 | none |
| `A4b-d1.2` | start-up: qube started while its firewall qube shuts down (short delays) | 1781 | 0 / 0 / 0 | none |
| `A4-d0` | start-up: qube started after a shutdown request to its firewall qube | 0 | 0 / 0 / 0 | none |
| `A4-d1` | start-up: qube started after a shutdown request to its firewall qube | 0 | 0 / 0 / 0 | none |
| `A4-d2` | start-up: qube started after a shutdown request to its firewall qube | 1784 | 0 / 0 / 0 | none |
| `A4-d3` | start-up: qube started after a shutdown request to its firewall qube | 1819 | 0 / 0 / 0 | none |
| `A4-d5` | start-up: qube started after a shutdown request to its firewall qube | 1823 | 0 / 0 / 0 | none |
| `A5-fail-always-d0` | start-up: injected qubes-firewall start failure | 1799 | 1768 / 1768 / 353 | 2.55  ok=6    forbidden=6/6/1  qvm-start e2e-11352o-fw returned rc=0; ok=1761 forbidden=1761/1761/352  qvm-start client returned rc=0; 0.02  ok=1    forbidden=1/1/0  window end |
| `A5-fail-once-d0` | start-up: injected qubes-firewall start failure | 1800 | 133 / 133 / 27 | 2.52  ok=5    forbidden=5/5/1  qvm-start e2e-11352o-fw returned rc=0; ok=1763 forbidden=128/128/26  qvm-start client returned rc=0 |
| `B1-plain` | shutdown: plain qvm-shutdown with the qube running | 464 | 0 / 0 / 0 | none |
| `B2-force-1` | shutdown: qvm-shutdown --force with the qube running, then start again | 1474 | 0 / 0 / 0 | none |
| `B2-force-2` | shutdown: qvm-shutdown --force with the qube running, then start again | 1470 | 0 / 0 / 0 | none |
| `B2-force-3` | shutdown: qvm-shutdown --force with the qube running, then start again | 1469 | 0 / 0 / 0 | none |
| `B2-force-4` | shutdown: qvm-shutdown --force with the qube running, then start again | 1470 | 0 / 0 / 0 | none |
| `B2-force-5` | shutdown: qvm-shutdown --force with the qube running, then start again | 1465 | 0 / 0 / 0 | none |
| `B2-force-6` | shutdown: qvm-shutdown --force with the qube running, then start again | 1474 | 0 / 0 / 0 | none |
| `B2-force-7` | shutdown: qvm-shutdown --force with the qube running, then start again | 1473 | 0 / 0 / 0 | none |
| `B2-force-8` | shutdown: qvm-shutdown --force with the qube running, then start again | 1473 | 0 / 0 / 0 | none |
| `B3-guest-1` | shutdown: poweroff inside the firewall qube, then start again | 1481 | 0 / 0 / 0 | none |
| `B3-guest-2` | shutdown: poweroff inside the firewall qube, then start again | 1477 | 0 / 0 / 0 | none |
| `B3-guest-3` | shutdown: poweroff inside the firewall qube, then start again | 1478 | 0 / 0 / 0 | none |
| `B3-guest-4` | shutdown: poweroff inside the firewall qube, then start again | 1477 | 0 / 0 / 0 | none |
| `B3-guest-5` | shutdown: poweroff inside the firewall qube, then start again | 1473 | 0 / 0 / 0 | none |
| `B4-kill-1` | shutdown: qvm-kill, then start again | 1445 | 0 / 0 / 0 | none |
| `B4-kill-2` | shutdown: qvm-kill, then start again | 1464 | 0 / 0 / 0 | none |
| `B4-kill-3` | shutdown: qvm-kill, then start again | 1508 | 0 / 0 / 0 | none |
| `B4-kill-4` | shutdown: qvm-kill, then start again | 1462 | 0 / 0 / 0 | none |
| `B4-kill-5` | shutdown: qvm-kill, then start again | 1459 | 0 / 0 / 0 | none |
| `B5-both-1` | shutdown: qube and firewall qube forced together (the --all path), then start again | 1496 | 0 / 0 / 0 | none |
| `B5-both-2` | shutdown: qube and firewall qube forced together (the --all path), then start again | 1485 | 0 / 0 / 0 | none |
| `B5-both-3` | shutdown: qube and firewall qube forced together (the --all path), then start again | 1482 | 0 / 0 / 0 | none |
| `B5-both-4` | shutdown: qube and firewall qube forced together (the --all path), then start again | 1480 | 0 / 0 / 0 | none |
| `B5-both-5` | shutdown: qube and firewall qube forced together (the --all path), then start again | 1494 | 0 / 0 / 0 | none |
| `C1-restart` | run time: systemctl restart qubes-firewall x5 | 1030 | 15 / 15 / 5 | 2.27  ok=112  forbidden=3/3/1  systemctl restart qubes-firewall #1; 2.22  ok=109  forbidden=3/3/1  systemctl restart qubes-firewall #2; 2.23  ok=111  forbidden=3/3/1  systemctl restart qubes-firewall #3; 2.23  ok=109  forbidden=3/3/1  systemctl restart qubes-firewall #4; 8.11  ok=400  forbidden=3/3/1  systemctl restart qubes-firewall #5 |
| `C2-sigkill` | run time: SIGKILL to qubes-firewall x3 | 1848 | 0 / 0 / 0 | none |
| `C3-exception` | run time: Python exception in qubes-firewall (malformed local rule) | 2523 | 0 / 0 / 0 | none |
| `C4-reload` | run time: systemctl reload qubes-firewall x10 | 1107 | 0 / 0 / 0 | none |
| `D1-fresh-1` | netvm change to a firewall qube that never served the qube | 1579 | 0 / 0 / 0 | none |
| `D1-fresh-2` | netvm change to a firewall qube that never served the qube | 1669 | 0 / 0 / 0 | none |
| `D1-fresh-3` | netvm change to a firewall qube that never served the qube | 1672 | 0 / 0 / 0 | none |
| `D1-fresh-4` | netvm change to a firewall qube that never served the qube | 1692 | 0 / 0 / 0 | none |
| `D1-fresh-5` | netvm change to a firewall qube that never served the qube | 1774 | 0 / 0 / 0 | none |
| `D2-stale-1` | netvm change back to a firewall qube holding the qube's old open rules | 1211 | 412 / 412 / 82 | 4.14  ok=204  forbidden=198/198/40  rules open (accept all) while on fw; 4.28  ok=203  forbidden=203/203/40  qvm-prefs client netvm fw2; 4.80  ok=231  forbidden=11/11/2  rules strict while on fw2 |
| `D2-stale-10` | netvm change back to a firewall qube holding the qube's old open rules | 1209 | 409 / 409 / 81 | 4.13  ok=203  forbidden=198/198/40  rules open (accept all) while on fw; 4.24  ok=200  forbidden=200/200/39  qvm-prefs client netvm fw2; 4.81  ok=231  forbidden=11/11/2  rules strict while on fw2 |
| `D2-stale-2` | netvm change back to a firewall qube holding the qube's old open rules | 1193 | 410 / 410 / 83 | 4.12  ok=204  forbidden=198/198/40  rules open (accept all) while on fw; 4.24  ok=201  forbidden=201/201/41  qvm-prefs client netvm fw2; 4.73  ok=229  forbidden=11/11/2  rules strict while on fw2 |
| `D2-stale-3` | netvm change back to a firewall qube holding the qube's old open rules | 1191 | 412 / 412 / 83 | 4.12  ok=204  forbidden=199/199/40  rules open (accept all) while on fw; 4.23  ok=202  forbidden=202/202/41  qvm-prefs client netvm fw2; 4.71  ok=227  forbidden=11/11/2  rules strict while on fw2 |
| `D2-stale-4` | netvm change back to a firewall qube holding the qube's old open rules | 1211 | 414 / 414 / 82 | 4.16  ok=204  forbidden=198/198/39  rules open (accept all) while on fw; 4.27  ok=200  forbidden=200/200/40  qvm-prefs client netvm fw2; 4.93  ok=236  forbidden=16/16/3  rules strict while on fw2 |
| `D2-stale-5` | netvm change back to a firewall qube holding the qube's old open rules | 1212 | 418 / 418 / 84 | 4.13  ok=202  forbidden=197/197/40  rules open (accept all) while on fw; 4.28  ok=201  forbidden=201/201/40  qvm-prefs client netvm fw2; 4.94  ok=238  forbidden=20/20/4  rules strict while on fw2 |
| `D2-stale-6` | netvm change back to a firewall qube holding the qube's old open rules | 1204 | 412 / 412 / 82 | 4.14  ok=203  forbidden=198/198/40  rules open (accept all) while on fw; 4.25  ok=201  forbidden=201/201/39  qvm-prefs client netvm fw2; 5.00  ok=239  forbidden=13/13/3  rules strict while on fw2 |
| `D2-stale-7` | netvm change back to a firewall qube holding the qube's old open rules | 1211 | 409 / 409 / 83 | 4.14  ok=203  forbidden=198/198/40  rules open (accept all) while on fw; 4.24  ok=200  forbidden=200/200/40  qvm-prefs client netvm fw2; 4.87  ok=234  forbidden=11/11/3  rules strict while on fw2 |
| `D2-stale-8` | netvm change back to a firewall qube holding the qube's old open rules | 1199 | 410 / 410 / 82 | 4.13  ok=202  forbidden=197/197/40  rules open (accept all) while on fw; 4.21  ok=201  forbidden=201/201/40  qvm-prefs client netvm fw2; 4.86  ok=232  forbidden=12/12/2  rules strict while on fw2 |
| `D2-stale-9` | netvm change back to a firewall qube holding the qube's old open rules | 1202 | 423 / 423 / 85 | 4.13  ok=202  forbidden=197/197/39  rules open (accept all) while on fw; 4.24  ok=201  forbidden=201/201/41  qvm-prefs client netvm fw2; 5.01  ok=241  forbidden=25/25/5  rules strict while on fw2 |
| `E1-stress-1` | qube stress traffic while its rules change | 1818 | 1327 / 1327 / 266 | 3.66  ok=180  forbidden=164/164/33  rules open; ok=985  forbidden=985/985/197  stress 40 s (background); 3.47  ok=12   forbidden=12/12/3  rules strict #1; 3.18  ok=156  forbidden=148/148/30  rules open #2; 3.46  ok=12   forbidden=12/12/2  rules strict #3; 6.38  ok=303  forbidden=6/6/1  rules strict (final) |
| `E1-stress-2` | qube stress traffic while its rules change | 1752 | 1339 / 1339 / 268 | 3.51  ok=173  forbidden=163/163/32  rules open; ok=984  forbidden=984/984/197  stress 40 s (background); 3.46  ok=12   forbidden=12/12/3  rules strict #1; 3.14  ok=153  forbidden=147/147/29  rules open #2; 3.47  ok=13   forbidden=13/13/3  rules strict #3; 3.72  ok=7    forbidden=7/7/1  rules open #3; 0.01  ok=1    forbidden=1/1/1  stress finished; 6.34  ok=251  forbidden=12/12/2  rules strict (final) |
