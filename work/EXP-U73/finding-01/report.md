# Forward clock jump on Whonix-Gateway leaves Tor dormant and stalls workstation time sync

A compromised clock qube can stall time sync in a Whonix Workstation and cause initial Tor traffic to leave on an attacker-chosen clock. The attacker controls the timestamp returned by the clock qube to dom0. By setting dom0 more than one hour behind real time inside the Tor consensus window, the attacker crosses from the net qube through the hypervisor wallclock into the anonymity isolation of the Whonix Workstation. Live bare-metal tests on Qubes OS 4.3.2 with default Whonix 18 templates showed the gateway jumping its own clock forward and putting Tor into an idle state while the workstation stayed at the skewed clock and sent live Tor traffic.

## Security grounds and priority

- Attacker and control: a compromised net qube acting as the default clock qube. It chooses the timestamp sent to dom0 because `qvm-sync-clock` enforces no jump limit.
- Boundary crossed: untrusted net qube through dom0 and Xen wallclock to the time-sync and anonymity isolation of a Whonix Workstation.
- Precondition: default Qubes OS 4.3.2 with Whonix 18 (`sdwdate` 3:28.5-1 and current upstream heads). The clock qube shifts dom0 backward by more than one hour before the Whonix qubes boot.
- Shown live: after the gateway fixes its clock and sleeps 60 to 180 minutes, Tor reports zero established circuits and dormant mode. The workstation daemon keeps waiting at the skewed `-2h` or `-12h` clock while a workstation Tor request succeeds with HTTP 200.

Priority is `low` (`sec:low`). Once a workstation application sends its first Tor stream, that traffic wakes Tor on the gateway and the workstation finishes syncing 10 to 25 seconds later. The exposure covers up to 60 to 180 minutes of idle time before the first stream plus initial application startup and first requests. If a user enables opt-in `timesync-fail-closed` mode on the workstation, user traffic stays blocked and the workstation deadlocks for 60 to 180 minutes until the gateway daemon wakes.

## Root cause

When the gateway starts more than one hour slow inside Tor consensus tolerance, Tor bootstraps at the skewed time. `sdwdate` then fetches real UTC and calls `set_time_using_date`, stepping the gateway clock forward by more than 3600 seconds.

Tor catches the forward jump in `circuit_note_clock_jumped`, drops established circuits, and resets the established-circuit flag to zero. Because the jump exceeds the one-hour `PredictedPortsRelevanceTime` window, Tor stops building preemptive circuits and enters dormant mode even though the gateway Tor config disables the dormant timeout.

On the gateway, `sdwdate` has already written its first-success marker and sleeps 60 to 180 minutes without waking Tor. On the workstation, `onion-time-pre-script` cannot query dormant status or activate Tor because the default `onion-grater` profile omits both commands. The workstation therefore loops waiting for an established circuit. Meanwhile the default workstation firewall stays in full mode, so user Tor traffic leaves on the skewed clock.

## Live bare-metal verification

We ran these checks on bare-metal Qubes OS 4.3.2 with throwaway Whonix 18 gateway and workstation templates. Package versions were `qubes-core-dom0` 4.3.53-1, `xen-hypervisor` 4.19.6-7, `sdwdate` 3:28.5-1, `helper-scripts` 3:52.6-1, and `tor` 0.4.9.11. Because bare-metal qubes have no internet, the test net qube hosted a local three-authority, three-relay, three-onion Tor network with three-hour consensus windows.

| Arm | Gateway Tor mode | Skew | Gateway after sync | Workstation before curl | Workstation curl | After curl |
|---|---|---|---|---|---|---|
| `probe_bwd_160s` | `TestingTorNetwork 1` | `-160s` | `circ=1`, `dormant=0` | `-0.2s`, synced | `rc=0` | synced |
| `probe_bwd_600s` | `TestingTorNetwork 1` | `-600s` | `circ=1`, `dormant=0` | `-0.5s`, synced | `rc=0` | synced |
| `M5_bwd_2h` | `TestingTorNetwork 1` | `-2h` | `circ=0`, `+0.4s`, synced | `-7240.2s`, stalled | `rc=0` (`200 OK`) | stalled 75s before curl |
| `M6_bwd_12h` | `TestingTorNetwork 1` | `-12h` | `circ=0`, `+0.6s`, synced | `-43096.8s`, stalled | `rc=0` (`200 OK`) | stalled 75s before curl |
| `probe_bwd_7200s` | `TestingTorNetwork 1` | `-2h` (late ws boot) | `circ=0`, `dormant=1` | `-7138.5s`, stalled | `rc=0` (`200 OK`) | `circ=1`, `dormant=0`, ws synced (`+0.5s`) |
| `probe_bwd_7200s_notest` | `TestingTorNetwork 0` | `-2h` (late ws boot) | `circ=1`, `dormant=1` | `-0.1s`, synced | `rc=0` (`200 OK`) | `circ=1`, `dormant=0` |
| `probe_bwd_43200s_notest` | `TestingTorNetwork 0` | `-12h` (late ws boot) | `circ=0`, `dormant=1` | `-43159.2s`, stalled | `rc=0` (`200 OK`) | `circ=1`, `dormant=0`, ws synced (`+0.1s`) |

Caveat: with `TestingTorNetwork 0` on the gateway, one `-2h` run entered dormant mode while keeping an established circuit. The `-12h` run with `TestingTorNetwork 0` reproduced zero established circuits, dormant mode, and the `-43159.2s` workstation stall until the curl request woke Tor.

Written with AI assistance: an AI model audited the code, ran the bare-metal tests, and drafted this internal note with no manual checks yet.
