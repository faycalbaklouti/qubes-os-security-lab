# finding-01 proof of concept

## Steps for a real Qubes OS 4.3 machine

Not run on real hardware. The lab runs below used the same `qvm-firewall` and `qubesdb-multiread` commands, with a packet probe in the qube instead of `curl`.

```
# dom0; <qube> is a qube whose firewall ends with a drop rule, <netvm> is its net qube (sys-firewall by default)
qvm-firewall <qube> add --before 0 accept expire=+600
systemctl suspend                      # stay suspended for more than 10 minutes
qvm-firewall <qube> list               # after resume: the temporary rule is gone
qvm-run -p -u root <netvm> "qubesdb-multiread /qubes-firewall/$(qvm-prefs <qube> ip)/"
                                       # still shows 0000 = action=accept
qvm-run -p <qube> 'curl -sS -m 5 -o /dev/null -w "%{http_code}\n" https://www.qubes-os.org'
                                       # blocked host still reachable (until the timer catches up)
qvm-firewall --reload <qube>           # workaround: the net qube drops the rule at once
```

## How the lab runs were made

Nested Qubes OS 4.3.2 lab (KVM on the L0 host, KSM on at L0; no timing claim beyond the order of events). Topology and probes: `SUMMARY.md` in the lane dir, section "How the tests were run".

- `scripts/l0/t4-suspend3.sh NAME EXPIRE PRE SLEEP POST [WA]` runs on the L0 host. It calls `t4b_prep` in dom0 (adds `accept expire=+EXPIRE` to `e2e-u27-c1`, starts the probes, the sniffer in `e2e-u27-up`, the QubesDB watchers and the `qvm-firewall list` loop), waits PRE seconds, runs `systemctl suspend` in dom0, waits until QEMU reports the VM `suspended`, keeps it there SLEEP seconds, sends QMP `system_wakeup`, waits for dom0, then calls `t4b_post` (optional workaround WA seconds after dom0 answers, then POST more seconds of observation). Per-run overrides: `t4/override-NAME` on L0 (run 5: `WA=200`, `POST=150`).
- `scripts/l0/chain4.sh` is the sequence that made runs 3c, 4 and 5: dom0 reboot before each suspend run (`reboot-and-bringup.sh`), package swaps (`swap-core-dom0.sh patched|stock`, with `rpm -K` before and `rpm -V` after), and the patched plain-expiry check.
- `scripts/dom0/`: `lib.sh` (helpers: `fwlist`, `qdbfw`, `ev`, `clocks`, probe and sniffer control), `tests4.sh` (`t4b_prep`, `t4b_post`, `t4_plain_expire`), `probe.py` (runs in the client qubes), `sniff.py` (raw-socket sniffer in `e2e-u27-up`), `timeline.py` and `analyze.py` (per-run `timeline.txt` and `summary.txt`).
- The scripts are the versions after the last run. Run 3c used the driver before the automatic restart of the L0 ssh control master was added; run 1 used the first driver (`raw/l0/scripts/` keeps every version).

## Analyzers

- `window3.py <run>`: rule end (whole-second value `qvm-firewall` stores), resume time (QMP wake-up on L0), when dom0 stopped listing the rule, when the firewall qube's QubesDB entry 0000 changed, and every forbidden packet from `c1` that reached the upstream qube after the rule end. Output: `<run>/window3.txt`.
- `seqwindow.py <run>`: the same window counted by the probe's sequence numbers, independent of the qubes' clocks. Output: `<run>/seqwindow.txt`.
- `window.py`: the first analyzer, used for run 1 before `window3.py` existed (`run1-stock/window.txt`).

## Run folders

| Folder | What it is |
|---|---|
| `run1-stock/` | stock, rule end inside the sleep (counted) |
| `run2-stock/` | not counted, see `INVALID-RUN.md` |
| `run3c-stock/` | stock, rule end 49 s after resume (counted) |
| `run4-patched/` | qubes-core-dom0 with the fix (counted) |
| `run5-stock/` | stock again (reverted arm), workaround at resume +242 s (counted) |
| `regression-plain-expire-patched/` | fix installed, `expire=+45`, no suspend |

Files in each run folder: `events.log` (dom0 events with times), `clocks.txt` (dom0 realtime, monotonic and boottime at each step), `core-dom0-version.txt` (`rpm -q` and the sha256 of `qubes/api/internal.py`), `qvm-firewall-*.txt` and `qvm-firewall-view.log` (what dom0 shows), `qdb-e2e-u27-fwa-*.txt`, `qdbwatch-e2e-u27-fwa.log` and `d0watch-fwa-qdb.log` (what the firewall qube has in QubesDB), `sniff.log` and `upstream-vif.pcap` (what reached the upstream qube), `timeline.txt` and `summary.txt` (arrivals per client, kind and path between the events), `dom0-journal-suspend.txt`, and `t4-*-L0.log` (the L0 driver log with QEMU's state and the wake-up time).
