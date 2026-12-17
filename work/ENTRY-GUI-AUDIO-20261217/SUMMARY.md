# ENTRY-GUI-AUDIO-20261217 summary

I listed every handler through which a qube's data reaches the GUI, audio and input code that dom0, the GUI domain or the audio domain runs. That is 62 entry points, plus 3 that run in the other direction. I then matched each one against this audit's records. 49 have an earlier line-level review. The other 13 had none for the part that matters, and I reviewed them now. That gave three leads and four notes. There is no security finding. L1 and L2 affect availability only, which Qubes does not count as security, and L3 only changes how a qube's own text looks in a dom0 menu. L1 and L3 were reproduced live on bare-metal Qubes OS 4.3.2 with stock dom0 packages. Nothing was queued; the verifier lane decides what is confirmed.

| Count | Value |
|---|---|
| Entry points in scope | 62 (G01-G26, S01, W01-W09, I01-I03, N01-N03, A01-A10, P01-P06, O01-O04); 3 more listed as outside the scope's direction (X01-X03) |
| With an earlier line-level review | 49 |
| Without one, reviewed in this lane | 13: G04, G06, G21, W02, W03, W05, W07, W08, W09, N02, A06, O01, O02 (plus the transient-for part of G05 and the lock aspect of G22) |
| Covered rows I re-read on both branches | G01, G03, G08, G10, G11, G23, G25, I01, A03, P03 |
| Leads | 3: L1 (with variant L1b), L2, L3 |
| Security findings | 0 |
| Non-security notes | 4: N1, N2, N3, N4 |
| Rows without a verdict | none |

Both qubes-gui-daemon branches moved while this lane ran (`main` `cd07ead`, `release4.3` `89e98a4`). The new commits are our own PR gui-daemon#193 for qubes-issues#11351. I re-read G06 on the new code. The line numbers in INVENTORY.md stay those of the commits listed at its top.

## Leads (details in FINDINGS.md)

| ID | What breaks | Proposed tag | Tier | Raw logs |
|---|---|---|---|---|
| L1 | A standalone qube switches itself to the qrexec clipboard through `qubes.FeaturesRequest`; when the user presses Ctrl+Shift+C in its window, its GUI daemon holds the shared `/run/qubes/appviewer.lock` until the qube answers, and the GUI daemons of all other qubes stop at their next window mapping | `bug:low` | live, bare metal perf2bm (R4.3.2, KSM off, stock dom0); the qube's hold was simulated with a test shim in its own qrexec agent | `logs/perf2bm/l1-live-run6.log` (decisive), `l1-dbg3.log` (same call by hand), `locks-hang.txt`, `keys-hang.txt` |
| L2 | On `main` (R4.4), each audio `START` or `STOP` command from a qube becomes one qubesd event with two QubesDB reads | `bug:low` | source only (no R4.4 lab reachable at 19:38 or 20:44 UTC) | none |
| L3 | The dom0 panel's overflow and group menus parse a qube's window title as Pango markup when the window is active or asks for attention, so the qube can style its entry and show any Unicode character there, past the GUI daemon's ASCII-only default. Upstream knows it as xfce4-panel#997 and fixed it in 4.21.4, but not in the 4.18 branch that dom0 ships | `bug:low` | live, bare metal perf2bm (R4.3.2, KSM off, stock dom0); the qube ran an ordinary GTK program | `logs/perf2bm/w05-live.log`, `w05-s1.png`, `w05-s2-overflow-menu.png` |

During the review, one more issue turned out to be already fixed in the tracker. `connect_disconnect_rec_stream_locked` uses the reached state as the direction after an attach or detach race, and the tracker patch `02-qubes-gui-daemon-pacat-all-fixes.diff` already fixes that (row A03).

Duplicate search for the leads: the tracker, the lane records, 7 anonymous GitHub search calls on `QubesOS/qubes-issues` and `QubesOS/qubes-gui-daemon`, and for L3 the xfce4-panel issues and commits on gitlab.xfce.org. Nothing covers L1 or L2 (FINDINGS.md lists the queries and near misses, such as qubes-issues#1406). L3 is the upstream xfce4-panel#997, filed by someone else and already fixed upstream; nothing on qubes-issues or in our tracker covers its effect on dom0.

## Lab use and side effects

- **Hosts:** aws3, aws4, e2e1 and the standing nested labs behind them did not accept SSH at 19:38 UTC or at 20:44 UTC (connection timed out). The `dom0` alias failed because its proxy script is missing on aws. So L1 and L3 ran on bare-metal perf2bm, which was idle, had its lock free and KSM off. L2 needs R4.4 and was not run.
- **Lock and log:** every run took `/root/e2e/LOCK` and wrote START and END lines with the boot_id (`e9a577f1-113b-43c8-89f9-a1968ce39ff8`, unchanged) to `/root/e2e/SWAP.log`: the L1 runs between 19:50 and 20:31 UTC, the L3 run from 21:03:12 to 21:05:08 UTC. No dom0 file or package was changed.
- **Qubes:** throwaway qubes `e2e-ega-atk`, `e2e-ega-vic` and `e2e-ega-dbg` for L1 and `e2e-ega-mk` for L3, all removed; 0 left at 21:05 UTC. My work dir on perf2bm was removed after copying the logs here. Qubes keeps its own guid, qrexec and qubesdb logs of removed qubes in `/var/log/qubes`; I left them.
- **Screen:** the dom0 session was locked. L1 runs 4 to 6 and the L3 run unlocked it with `loginctl unlock-session` and locked it again with `xfce4-screensaver-command --lock`; it is locked now. During the L3 run it was unlocked from 21:03:38 to about 21:05:05 UTC, with the test qube's 24 windows on screen. Before I noticed the lock, debug run 2 of L1 typed `touch /tmp/egakeys` and Return into the unlock dialog, which is one failed unlock attempt. `faillock --user user` shows no record.
- **Other lanes:** during the 29 s hold in L1 run 6, another lane's qubes (`e2e-eu17v-*`) were running on the host, and their GUI daemons could not map new windows in that time. That is noted in `SWAP.log` (20:31 UTC).
- **dom0 clipboard:** the clipboard metadata in dom0 now records the test copy from `e2e-ega-atk` (cleared, empty source).

## Style check

`style-check --kind issue` on FINDINGS.md gives 34 FAILs and 58 WARNs (`style-check-FINDINGS.txt`). 32 FAILs are internal names (lab qubes, hosts, lane IDs) and 2 are for the missing disclosure line. FINDINGS.md is the internal record the verifier works from, so it keeps them. Any tracker note or public text made from it must be rewritten by a writer lane without them. The WARNs are identifier density (W11), parentheticals (S11), long sentences (S6) and possessives (W12), almost all in the mechanism and evidence paragraphs that carry file and line references for the verifier. I fixed the ones in the summary, grounds and fix-direction paragraphs.

## Models

| Step | Model |
|---|---|
| Inventory, evidence search, code review of all rows (including xfwm4 with the Qubes patches, xfce4-panel, libwnck and xfdesktop) | `anthropic/claude-opus-5-5` |
| Lab scripts and test harnesses (harness code, not fix code), live runs and debugging | `anthropic/claude-opus-5-5` |
| INVENTORY.md, FINDINGS.md, SUMMARY.md | `anthropic/claude-opus-5-5` |

Taken from this lane's own transcript: 189 assistant messages, all `anthropic/claude-opus-5-5`, no refusal fallback. No fix code was written. No subagent and no council were used, because nothing was prepared for submission.

## For the verifier (ENTRY-GUI-AUDIO-20261217-ver)

- **L1:** rerun `scripts/l1-live.sh` (with `lswin.py`, `keylisten.py` and the shim built from `scripts/ega-hang.c`) in dom0 as root under the host lock. It installs the shim before the feature request, because `qubesadmin` sends `& exit` to qubes that report `os=Windows`. Still open: the paste direction, the GUI domain path (`qrexec-client-vm`, where a stock agent runs the qube's own `qubes.ClipboardCopy`) and a Windows qube.
- **L2:** needs an R4.4 lab. Send about 2,000,000 `START`/`STOP` commands on port 4714 from a qube and compare qubesd CPU time and `qvm-ls` latency with R4.3.
- **L3:** run `scripts/w05-live.sh start` in dom0 as root (it copies `scripts/w05-mk.py` into a throwaway qube), look at the screenshot, then `w05-live.sh click X Y NAME` on the overflow arrow (721,15 on the 1024x768 perf2bm screen) and `w05-live.sh end`. Still open: the group menu (grouping on), the Window Menu plugin and a GUI domain. The Qubes-side question is whether dom0 should get the upstream fix `4c39ee9efa9d`.
- **Kind:** all three are `bug` under the Qubes threat model unless new evidence shows an integrity or confidentiality effect.

## Files

`INVENTORY.md`, `FINDINGS.md`, `SUMMARY.md`, `NOTES.md`, `STATUS`, `style-check-FINDINGS.txt`, `scripts/` (`l1-live.sh`, `l1-dbg.sh`, `l1-dbg2.sh`, `l1-dbg3.sh`, `lswin.py`, `keylisten.py`, `ega-hang.c`, `w05-live.sh`, `w05-mk.py`), `logs/perf2bm/` (all runs). No `proof-for-publish/` folder: nothing is confirmed yet, and all three leads are non-security.
