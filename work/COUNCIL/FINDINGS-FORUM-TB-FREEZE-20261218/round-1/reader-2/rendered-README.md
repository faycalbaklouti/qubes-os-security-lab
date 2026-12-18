# Tor Browser in preloaded Whonix disposables on an AMD Zen 5 machine: no freeze in 20 starts

Tor Browser 16.0.4 started normally in all 20 preloaded Whonix-Workstation 18 disposables. This batch repeats the [main proof folder](../whonix__tor-browser__preloaded-disposable-freeze/README.md) test of a reported startup freeze on different hardware. A second model family ran this batch while it checked the first records.

## The test machine

| Item | Version |
|---|---|
| Hardware | AMD Ryzen 7 9700X (Zen 5, 8 cores, SMT off), 64 GB RAM, bare metal |
| Qubes OS | 4.3.2, Xen 4.19.6-9, dom0 kernel 6.18.66-2, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-gui-daemon 4.3.21, qubes-core-admin-addon-whonix 4.3.7 |
| Timing | KSM off |
| Templates | whonix-workstation-18 4.3.0-202611111934, whonix-gateway-18 4.3.0-202611100908 (community repository, signatures checked) |
| Qube kernel | 6.18.66-2.fc41 (the reporter's 6.18.64-1 was unavailable) |
| In the workstation | qubes-gui-agent and dummyqbs 4.3.21-1+deb13u1, Xorg 21.1.16, tb-updater 48.5-1, privleap 7.1-1 |
| Tor Browser | 16.0.4, Firefox 153.9.0, build ID 20261207140000 (signature checked) |
| dom0 screen | 1920x1200 (the management controller's VGA output rejected 1920x1080; `logs/screen-batch.log`) |
| Network | a throwaway Whonix-Gateway without Tor, so sdwdate never set the clock |

## How it ran

The batch used the same runner and detector as the main test, with `--mode preload --runs 20 --pause 30 --settle 15 --wait-window 90`. After each 30 s pause, the runner used the app menu's service call:

```sh
qvm-run -a --service --dispvm=ws-dvm -- qubes.StartApp+janondisttorbrowser
```

The detector used the [same criteria for each start](../whonix__tor-browser__preloaded-disposable-freeze/README.md#how-a-start-is-judged). `ws-dvm` is a throwaway disposable template made from a copy of whonix-workstation-18, with `preload-dispvm-max` set to 1.

Because the host name wasn't `dom0`, qvm-start-daemon didn't recognize the GUI domain. A wrapper ran the stock daemon with its local name set to `dom0` without editing dom0 files.

## Result

| Starts | Frozen | Ping answered | Colours in the newly exposed area | Main thread CPU | Time from start to check |
|---|---|---|---|---|---|
| 20 | 0 | 20 | 204 in every start | 0.0 to 0.2 % | 16.4 to 16.5 s |

At unpause, systemd killed privleapd by its 10-second watchdog in 5 of the 20 starts (runs 10, 11, 15, 18 and 19). [QubesOS/qubes-issues#11264](https://github.com/QubesOS/qubes-issues/issues/11264) tracks that kill. 

## What was not tested

- Tor and an sdwdate clock step back after browser startup.
- The qube kernel and the 1920x1080 screen of the reporter.
- Other pause lengths, the main test's other conditions and freezes after the single check per start.

## Files

- `logs/amd-preload-p30-1200.jsonl` has one record per start, with the detector output, clock events and window size.
- `logs/amd-preload-p30-1200.out` has one result line per start.
- `logs/screen-batch.log` shows the dom0 screen during the batch.

Only two names differ from the raw files: `ws-dvm` replaces the disposable template name, and `amd` replaces the host name in the batch label and file names.

Written with AI assistance: Gemini 4 Neon ran this batch and checked its numbers, Claude Opus 5.5 wrote this page and recounted the numbers from the logs, and no person re-ran the test.
