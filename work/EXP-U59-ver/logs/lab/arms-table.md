| arm | gateway root UDP/DNS/TCP | gateway user UDP/DNS/TCP | workstation UDP/DNS/TCP/ICMP/UDP6 | workstation source address seen | proxy direct GET/CONNECT | Tor TCP (sampled peers) | heartbeat pings seen | other: Tor relay/non-relay | workstation Tor check |
|---|---|---|---|---|---|---|---|---|---|
| A0-normal-boot | 0/0/0 | 0/0/0 | 0/0/0/0/0 | 0 | 0/0 | 3859 | 6 | 150/0 | {"IsTor":true,"IP":"109.70.100.6"} |
| A1-wfw-and-lockdown-fail | 3/3/3 | 3/3/3 | 0/0/0/0/0 | 0 | 0/0 | 1890 | 6 | 0/0 | TIMEOUT after 70s |
| A2-wfw-config-typo-lockdown | 0/0/0 | 0/0/0 | 0/0/0/0/0 | 0 | 0/0 | 0 | 6 | 0/0 | - |
| A3-nft-broken-for-all | 3/3/3 | 3/3/3 | 0/0/0/0/0 | 0 | 0/0 | 1704 | 6 | 0/0 | TIMEOUT after 70s |
| A4-fault-removed | 0/0/0 | 0/0/0 | 0/0/0/0/0 | 0 | 0/0 | 405 | 6 | 0/0 | - |
| B0-dropin-normal-boot | 0/0/0 | 0/0/0 | 0/0/0/0/0 | 0 | 0/0 | 613 | 6 | 0/0 | {"IsTor":true,"IP":"204.8.96.114"} |
| B1-dropin-wfw-and-lockdown-fail | 0/0/0 | 0/0/0 | 0/0/0/0/0 | 0 | 0/0 | 0 | 6 | 0/0 | TIMEOUT after 70s |
| C1-upgraded-wfw-and-lockdown-fail | 3/3/3 | 3/3/3 | 0/0/0/0/0 | 0 | 0/0 | 352 | 6 | 0/0 | TIMEOUT after 70s |
