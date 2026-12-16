## dns-stock.log: package 4.3.48-1.fc44.noarch, script sha256 446823d3f5c3...
| client socket | A OLD: OLD / NEW | A2 OLD+NEW: OLD / NEW | B NEW: OLD / NEW | C none: OLD / NEW | client's own count |
|---|---|---|---|---|---|
| UDP socket to the primary Qubes DNS address | 16 / 0 | 19 / 0 | 22 / 0 | 34 / 0 | sent=100 replies=100 |
| UDP socket to the secondary Qubes DNS address | 16 / 0 | 19 / 0 | 22 / 0 | 34 / 0 | sent=100 replies=100 |
| TCP connection to the primary address, port 53 | 16 / 0 | 19 / 0 | 22 / 0 | 34 / 0 | sent=100 echoed=0 error=none |
| TCP connection to the secondary address, port 53 | 16 / 0 | 19 / 0 | 22 / 0 | 34 / 0 | sent=100 echoed=0 error=none |
| TCP connection to the primary address, opened in phase B | 0 / 0 | 0 / 0 | 0 / 17 | 0 / 32 | sent=52 echoed=0 error=none |
| UDP socket straight to OLD, port 53 (not a Qubes DNS address) | 16 / 0 | 19 / 0 | 22 / 0 | 34 / 0 | sent=100 replies=100 |
| TCP connection straight to OLD, port 8080 | 16 / 0 | 19 / 0 | 22 / 0 | 34 / 0 | sent=100 echoed=100 error=none |
other: fail-nft=1, fail-conntrack=0, journal=0

## dns-patched.log: package 4.3.48-1.rccal.pr711b.fc44.noarch, script sha256 aa458b951467...
| client socket | A OLD: OLD / NEW | A2 OLD+NEW: OLD / NEW | B NEW: OLD / NEW | C none: OLD / NEW | client's own count |
|---|---|---|---|---|---|
| UDP socket to the primary Qubes DNS address | 15 / 0 | 21 / 0 | 0 / 23 | 0 / 0 | sent=86 replies=67 |
| UDP socket to the secondary Qubes DNS address | 15 / 0 | 0 / 21 | 0 / 23 | 0 / 0 | sent=86 replies=67 |
| TCP connection to the primary address, port 53 | 15 / 0 | 21 / 0 | 0 / 0 | 0 / 0 | sent=42 echoed=0 error=[Errno 104] Connection reset by peer |
| TCP connection to the secondary address, port 53 | 15 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | sent=19 echoed=0 error=[Errno 104] Connection reset by peer |
| TCP connection to the primary address, opened in phase B | 0 / 0 | 0 / 0 | 0 / 17 | 0 / 0 | sent=52 echoed=0 error=none |
| UDP socket straight to OLD, port 53 (not a Qubes DNS address) | 15 / 0 | 21 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
| TCP connection straight to OLD, port 8080 | 15 / 0 | 21 / 0 | 23 / 0 | 33 / 0 | sent=100 echoed=100 error=none |
other: fail-nft=1, fail-conntrack=0, journal=0

## dns-control.log: package 4.3.48-1.rccal.base.fc44.noarch, script sha256 446823d3f5c3...
| client socket | A OLD: OLD / NEW | A2 OLD+NEW: OLD / NEW | B NEW: OLD / NEW | C none: OLD / NEW | client's own count |
|---|---|---|---|---|---|
| UDP socket to the primary Qubes DNS address | 17 / 0 | 18 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
| UDP socket to the secondary Qubes DNS address | 17 / 0 | 18 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
| TCP connection to the primary address, port 53 | 17 / 0 | 18 / 0 | 23 / 0 | 33 / 0 | sent=100 echoed=0 error=none |
| TCP connection to the secondary address, port 53 | 17 / 0 | 18 / 0 | 23 / 0 | 33 / 0 | sent=100 echoed=0 error=none |
| TCP connection to the primary address, opened in phase B | 0 / 0 | 0 / 0 | 0 / 17 | 0 / 32 | sent=52 echoed=0 error=none |
| UDP socket straight to OLD, port 53 (not a Qubes DNS address) | 17 / 0 | 18 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
| TCP connection straight to OLD, port 8080 | 17 / 0 | 18 / 0 | 23 / 0 | 33 / 0 | sent=100 echoed=100 error=none |
other: fail-nft=1, fail-conntrack=0, journal=0

## dns-debian-stock.log: package 4.3.47-1+deb13u1, script sha256 446823d3f5c3...
| client socket | A OLD: OLD / NEW | A2 OLD+NEW: OLD / NEW | B NEW: OLD / NEW | C none: OLD / NEW | client's own count |
|---|---|---|---|---|---|
| UDP socket to the primary Qubes DNS address | 17 / 0 | 19 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
| UDP socket to the secondary Qubes DNS address | 17 / 0 | 19 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
| TCP connection to the primary address, port 53 | 17 / 0 | 19 / 0 | 23 / 0 | 33 / 0 | sent=100 echoed=0 error=none |
| TCP connection to the secondary address, port 53 | 17 / 0 | 19 / 0 | 23 / 0 | 33 / 0 | sent=100 echoed=0 error=none |
| TCP connection to the primary address, opened in phase B | 0 / 0 | 0 / 0 | 0 / 17 | 0 / 32 | sent=52 echoed=0 error=none |
| UDP socket straight to OLD, port 53 (not a Qubes DNS address) | 17 / 0 | 19 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
| TCP connection straight to OLD, port 8080 | 17 / 0 | 19 / 0 | 23 / 0 | 33 / 0 | sent=100 echoed=100 error=none |
other: fail-nft=1, fail-conntrack=0, journal=0

## dns-debian-patched.log: package 4.3.48-1+deb13u1+rccal.pr711b, script sha256 aa458b951467...
| client socket | A OLD: OLD / NEW | A2 OLD+NEW: OLD / NEW | B NEW: OLD / NEW | C none: OLD / NEW | client's own count |
|---|---|---|---|---|---|
| UDP socket to the primary Qubes DNS address | 17 / 0 | 19 / 0 | 0 / 23 | 0 / 0 | sent=85 replies=66 |
| UDP socket to the secondary Qubes DNS address | 17 / 0 | 0 / 19 | 0 / 23 | 0 / 0 | sent=85 replies=66 |
| TCP connection to the primary address, port 53 | 17 / 0 | 19 / 0 | 0 / 0 | 0 / 0 | sent=42 echoed=0 error=[Errno 104] Connection reset by peer |
| TCP connection to the secondary address, port 53 | 17 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | sent=20 echoed=0 error=[Errno 104] Connection reset by peer |
| TCP connection to the primary address, opened in phase B | 0 / 0 | 0 / 0 | 0 / 17 | 0 / 0 | sent=52 echoed=0 error=none |
| UDP socket straight to OLD, port 53 (not a Qubes DNS address) | 17 / 0 | 19 / 0 | 23 / 0 | 33 / 0 | sent=100 replies=100 |
| TCP connection straight to OLD, port 8080 | 17 / 0 | 19 / 0 | 23 / 0 | 33 / 0 | sent=100 echoed=100 error=none |
other: fail-nft=1, fail-conntrack=0, journal=0

## nm-stock.log: package 4.3.48-1.fc44.noarch, script sha256 446823d3f5c3...
| client socket | A OLD: OLD / NEW | B NEW: OLD / NEW | client's own count |
|---|---|---|---|
| UDP socket to the primary Qubes DNS address | 17 / 0 | 24 / 0 | sent=48 replies=48 |
| TCP connection to the primary address, port 53 | 17 / 0 | 24 / 0 | sent=48 echoed=0 error=none |
other: avc=0, journal=0

## nm-patched.log: package 4.3.48-1.rccal.pr711b.fc44.noarch, script sha256 aa458b951467...
| client socket | A OLD: OLD / NEW | B NEW: OLD / NEW | client's own count |
|---|---|---|---|
| UDP socket to the primary Qubes DNS address | 17 / 0 | 0 / 24 | sent=48 replies=48 |
| TCP connection to the primary address, port 53 | 17 / 0 | 0 / 0 | sent=19 echoed=0 error=[Errno 104] Connection reset by peer |
other: avc=0, journal=0

## nm-control.log: package 4.3.48-1.rccal.base.fc44.noarch, script sha256 446823d3f5c3...
| client socket | A OLD: OLD / NEW | B NEW: OLD / NEW | client's own count |
|---|---|---|---|
| UDP socket to the primary Qubes DNS address | 17 / 0 | 24 / 0 | sent=48 replies=48 |
| TCP connection to the primary address, port 53 | 17 / 0 | 24 / 0 | sent=48 echoed=0 error=none |
other: avc=0, journal=0

