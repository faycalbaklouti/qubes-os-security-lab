| Batch | Condition | Disposable | Network | Pause (s) | Launches | Frozen | sdwdate set the clock back after the browser started |
|---|---|---|---|---|---|---|---|
| A-preload-p60 | baseline, dom0 screen 1024x768 | preloaded | gateway without Tor | 60 | 9 | 0 | - |
| A2-mislabeled-actually-1024x768 | baseline, dom0 screen 1024x768 | preloaded | gateway without Tor | 60 | 1 | 0 | - |
| A3-preload-p60-1200 | baseline, dom0 screen 1920x1200 | preloaded | gateway without Tor | 60 | 10 | 0 | - |
| N1-net-preload-p60-1200 | baseline with Tor | preloaded | Tor | 60 | 4 | 0 | none |
| E2back-1 | clock set back 120 s, 1 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-2 | clock set back 120 s, 2 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-3 | clock set back 120 s, 3 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-5 | clock set back 120 s, 5 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-8 | clock set back 120 s, 8 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E2back-12 | clock set back 120 s, 12 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| L1dbg-net-p720 | long pause (12-14 min), debug template | preloaded | Tor | 728-828 | 4 | 0 | 4 of 4 (15.4-171.6 s back, 1.2-2.1 s after start) |
| M2-net-nomm | monitor layout without physical size (Qubes default here) | preloaded | Tor | 30 | 4 | 0 | 4 of 4 (61.7-138.3 s back, 1.1-6.4 s after start) |
| M7b-onecall-mm | monitor layout with physical size, 0.5 s after unpause | preloaded | gateway without Tor | 30 | 4 | 0 | - |
| E3-cap25-net | CPU capped to 25 % of one core from unpause | preloaded | Tor | 30-112 | 6 | 0 | 3 of 6 (19-170.3 s back, 4.1-49 s after start) |
| E1guid-1 | GUI daemon restarted 1 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E1guid-2 | GUI daemon restarted 2 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E1guid-3 | GUI daemon restarted 3 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E1guid-5 | GUI daemon restarted 5 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| E1guid-8 | GUI daemon restarted 8 s after launch | normal | gateway without Tor | - | 3 | 0 | - |
| M9b-onecall-0.0 | monitor layout with physical size, 0.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| M9b-onecall-1.0 | monitor layout with physical size, 1.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| M9b-onecall-2.0 | monitor layout with physical size, 2.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| M9b-onecall-3.0 | monitor layout with physical size, 3.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| M9b-onecall-5.0 | monitor layout with physical size, 5.0 s after unpause | preloaded | gateway without Tor | 30 | 3 | 0 | - |
| C1-firefox-esr | Firefox ESR 153 instead of Tor Browser | preloaded | Tor | 30-33 | 4 | 0 | 2 of 4 (29.8-61.6 s back, 2-5 s after start) |
| C2-debian-tb | Tor Browser in a Debian 13 disposable (no Whonix) | preloaded | none | 30 | 4 | 0 | - |
| C3-noletterbox | letterboxing off | preloaded | Tor | 30 | 4 | 0 | 3 of 4 (17.3-167.6 s back, 2-3.9 s after start) |
| C4-no-swrender | software rendering off | preloaded | Tor | 30 | 4 | 0 | 1 of 4 (45.6 s back, 3.8 s after start) |
| L2dbg-net-p4500 | long pause (75 min), debug template | preloaded | Tor | 4510-4611 | 4 | 0 | 2 of 4 (45.4-75.8 s back, 1.5-3.6 s after start) |
| E2fwd-0 | clock set forward 120 s, 0 s after launch | normal | gateway without Tor | - | 2 | 0 | - |
| E2fwd-2 | clock set forward 120 s, 2 s after launch | normal | gateway without Tor | - | 2 | 0 | - |
| E2fwd-5 | clock set forward 120 s, 5 s after launch | normal | gateway without Tor | - | 2 | 0 | - |

TOTAL preloaded Tor Browser in Whonix 18: launches=69 frozen=0
TOTAL preloaded Tor Browser in Debian 13: launches=4 frozen=0
TOTAL preloaded Firefox ESR in Whonix 18: launches=4 frozen=0
TOTAL normal Tor Browser in Whonix 18: launches=39 frozen=0
