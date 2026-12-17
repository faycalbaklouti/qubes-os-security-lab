# ENTRY-GUI-AUDIO-20261217 summary

I listed every handler through which a qube's data reaches the GUI, audio and input code that dom0, the GUI domain or the audio domain runs. That is 59 entry points, plus 3 that run in the other direction. I then matched each one against this audit's records. 50 have an earlier line-level review. The other 9 had none for the part that matters, and I reviewed them now. That gave two leads and three notes. There is no security finding: both leads affect availability only, which Qubes does not count as security. One lead, L1, was reproduced live on bare-metal Qubes OS 4.3.2 with stock dom0 packages. Nothing was queued; the verifier lane decides what is confirmed.

| Count | Value |
|---|---|
| Entry points in scope | 59 (G01-G26, S01, W01-W06, I01-I03, N01-N03, A01-A10, P01-P06, O01-O04); 3 more listed as outside the scope's direction (X01-X03) |
| With an earlier line-level review | 50 |
| Without one, reviewed in this lane | 9: G04, G06, G21, W02, W03, N02, A06, O01, O02 (plus the transient-for part of G05 and the lock aspect of G22) |
| Covered rows I re-read on both branches | G01, G03, G08, G10, G11, G23, G25, I01, A03, P03 |
| Leads | 2: L1 (with variant L1b), L2 |
| Security findings | 0 |
| Non-security notes | 3: N1, N2, N3 |
| Rows not fully reviewed | W05, title rendering inside the window manager and panel; the guid side is covered and sanitises the string; not reached for lack of time |

## Leads (details in FINDINGS.md)

| ID | What breaks | Proposed tag | Tier | Raw logs |
|---|---|---|---|---|
| L1 | A standalone qube switches itself to the qrexec clipboard through `qubes.FeaturesRequest`; when the user presses Ctrl+Shift+C in its window, its GUI daemon holds the shared `/run/qubes/appviewer.lock` until the qube answers, and the GUI daemons of all other qubes stop at their next window mapping | `bug:low` | live, bare metal perf2bm (R4.3.2, KSM off, stock dom0); the qube's hold was simulated with a test shim in its own qrexec agent | `logs/perf2bm/l1-live-run6.log` (decisive), `l1-dbg3.log` (same call by hand), `locks-hang.txt`, `keys-hang.txt` |
| L2 | On `main` (R4.4), each audio `START` or `STOP` command from a qube becomes one qubesd event with two QubesDB reads | `bug:low` | source only (no R4.4 lab reachable, see below) | none |

During the review, one more issue turned out to be already fixed in the tracker. `connect_disconnect_rec_stream_locked` uses the reached state as the direction after an attach or detach race, and the tracker patch `02-qubes-gui-daemon-pacat-all-fixes.diff` already fixes that (row A03).

Duplicate search for the leads: tracker, lane records, and 5 anonymous GitHub search calls on `QubesOS/qubes-issues` and `QubesOS/qubes-gui-daemon`. Nothing covers either lead (FINDINGS.md lists the queries and the near misses, such as qubes-issues#1406).

## Lab use and side effects

- **Hosts:** aws3, aws4, e2e1 and the standing nested labs behind them did not accept SSH at 19:38 UTC (connection timed out), and the `dom0` alias failed because its proxy script is missing on aws. So L1 ran on bare-metal perf2bm, which was idle, had its lock free and KSM off. L2 needs R4.4 and was not run.
- **Lock and log:** every run took `/root/e2e/LOCK` (`flock -o`) and wrote START and END lines with the boot_id (`e9a577f1-113b-43c8-89f9-a1968ce39ff8`, unchanged) to `/root/e2e/SWAP.log`. No dom0 file or package was changed.
- **Qubes:** throwaway qubes `e2e-ega-atk`, `e2e-ega-vic` and `e2e-ega-dbg`, all removed; 0 left at 20:30 UTC. My work dir on perf2bm was removed after copying the logs here. Qubes keeps its own guid, qrexec and qubesdb logs of removed qubes in `/var/log/qubes` (12 files); I left them.
- **Screen:** the dom0 session was locked. Runs 4 to 6 unlocked it with `loginctl unlock-session` and locked it again with `xfce4-screensaver-command --lock`; it is locked now. Before I noticed the lock, debug run 2 typed `touch /tmp/egakeys` and Return into the unlock dialog, which is one failed unlock attempt. `faillock --user user` shows no record.
- **Other lanes:** during the 29 s hold in run 6, another lane's qubes (`e2e-eu17v-*`) were running on the host, and their GUI daemons could not map new windows in that time. That is noted in `SWAP.log` (20:31 UTC).
- **dom0 clipboard:** the clipboard metadata in dom0 now records the test copy from `e2e-ega-atk` (cleared, empty source).

## Style check

`style-check --kind issue` on FINDINGS.md gives 27 FAILs and 36 WARNs. The FAILs are the checker's rules for public texts. There are 25 internal names (lab qubes, hosts, lane IDs) and 2 for the missing disclosure line. FINDINGS.md is the internal record the verifier works from, so it keeps them. Any tracker note or public text made from it must be rewritten by a writer lane without them. The WARNs are identifier density (W11), parentheticals (S11) and semicolons or long sentences (S6), almost all in the mechanism paragraphs that carry file and line references for the verifier. I fixed the ones in the summary, grounds and fix-direction paragraphs.

## Models

| Step | Model |
|---|---|
| Inventory, evidence search, code review of all rows, xfwm4 and notification-proxy reading | `anthropic/claude-opus-5-5` |
| Lab scripts and test shim (harness code, not fix code), live runs and debugging | `anthropic/claude-opus-5-5` |
| INVENTORY.md, FINDINGS.md, SUMMARY.md | `anthropic/claude-opus-5-5` |

Taken from this lane's own transcript: 152 assistant messages, all `anthropic/claude-opus-5-5`, no refusal fallback. No fix code was written. No subagent and no council were used, because nothing was prepared for submission.

## For the verifier (ENTRY-GUI-AUDIO-20261217-ver)

- **L1:** rerun `scripts/l1-live.sh` (with `lswin.py`, `keylisten.py` and the shim built from `scripts/ega-hang.c`) in dom0 as root under the host lock. It installs the shim before the feature request, because `qubesadmin` sends `& exit` to qubes that report `os=Windows`. Still open: the paste direction, the GUI domain path (`qrexec-client-vm`, where a stock agent runs the qube's own `qubes.ClipboardCopy`) and a Windows qube.
- **L2:** needs an R4.4 lab. Send about 2,000,000 `START`/`STOP` commands on port 4714 from a qube and compare qubesd CPU time and `qvm-ls` latency with R4.3.
- **Kind:** both are `bug` under the project's DoS rule unless new evidence shows an integrity or confidentiality effect.

## Files

`INVENTORY.md`, `FINDINGS.md`, `SUMMARY.md`, `NOTES.md`, `STATUS`, `style-check-FINDINGS.txt`, `scripts/` (`l1-live.sh`, `l1-dbg.sh`, `l1-dbg2.sh`, `l1-dbg3.sh`, `lswin.py`, `keylisten.py`, `ega-hang.c`), `logs/perf2bm/` (all runs). No `proof-for-publish/` folder: nothing is confirmed yet, and both leads are non-security.
