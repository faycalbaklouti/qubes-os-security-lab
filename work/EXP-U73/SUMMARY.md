# EXP-U73 Summary: Whonix 18 Leftover Packages & Clock-Steered Time Sync

- **Lane:** `EXP-U73` (Coverage rows 51, 48)
- **Completed (UTC):** `2026-12-17T03:35:16Z`
- **Finder model:** `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- **Designated verifier:** `EXP-U73-ver` (`anthropic/claude-opus-5-5`, 100% opposite model family — 0 Claude turns in finder transcript)
- **Pending maintainer reviews:** 0 in Whonix/Kicksecure area (`GITHUB-SNAPSHOT/INDEX.json` `taken_at 2026-12-17T01:39:45Z`, 219 items checked)
- **Judge queue items / patches / proof-for-publish written:** None (per 14/16 Dec rules, Gemini writes analysis, test harnesses, internal reports, and `PATCH-SPEC.md`/`PROSE-SPEC.md` only; no fix code or user-facing proof READMEs)

## 1. Key Findings

| ID | Tag | Repo & Head / Shipped | Summary | Evidence Tier | Next Step |
|---|---|---|---|---|---|
| `EXP-U73-01` | `[sec:low]` | `Kicksecure/sdwdate` (`8bc75a5` / `3:28.5-1`) + `Whonix/onion-grater` (`347c8f0`) | Compromised `sys-net` (`clockvm`) shifting `dom0` backward `> 1h` inside Tor consensus tolerance (`-2h`, `-12h`) causes `sys-whonix` `sdwdate` to jump forward and sleep 60-180m while Tor enters `circuit-established=0`, `dormant=1`. `onion-grater` blocks `anon-whonix` from waking Tor, stalling `anon-whonix` `sdwdate` at the attacker clock (`-43159.2s` with `TestingTorNetwork 0`) while workstation Tor `curl` succeeds (`HTTP 200`). First user Tor stream wakes Tor (~10-25s recovery); opt-in `timesync-fail-closed` deadlocks 60-180m. | Live bare metal (`perf2bm`, KSM=0) | Verify in `EXP-U73-ver`, then Claude writer patch + 3-arm proof (`finding-01/PATCH-SPEC.md`, `PROSE-SPEC.md`) |
| `EXP-U73-02` | `[sec:low]` | `Kicksecure/sdwdate` (`8bc75a5` / `3:28.5-1`) + `Whonix/whonix-firewall` (`919cbd6` / `3:18.9-1`) | `/usr/libexec/sdwdate/suspend-pre:77` runs `firewall_mode="timesync-fail-closed" whonix_firewall` (env var) instead of `--mode timesync-fail-closed`. Default `30_whonix_*_default.conf` unconditionally sets `firewall_mode=full`, keeping both qubes in `full` mode (`5300/9040/9150` open) across every Qubes suspend/resume while Xen resume snaps both clocks forward (`+7196.3s` / `+259196.3s`). | Live bare metal (`perf2bm`, KSM=0, real Xen `dompmsuspend`/`dompmwakeup`) | Verify in `EXP-U73-ver` (also adjudicate `[sec:low]` vs `[bug:low]` relative to boot default `firewall_mode=full`), then Claude writer 1-line fix + 3-arm proof (`finding-02/PATCH-SPEC.md`, `PROSE-SPEC.md`) |
| `EXP-U73-03` | `[bug:low]` | `Kicksecure/desktop-config-dist` (`f56c393e` / `3:17.9-1`..`3:19.2-1`) | Non-sticky `0777` `/run/backlight-tool-dist` bypasses Linux `fs.protected_symlinks=1`; `backlight-tool-dist-agent` and root `privleap` helper `backlight-tool-dist-handler` (`stcat`) follow symlinks at `/run/backlight-tool-dist/bl_pct`. Intra-VM only (`/sys/class/backlight` empty in Qubes VMs). | Live VM mode check + Linux kernel symlink repro | Tracker note only (non-security, 14 Dec decision) |
| `EXP-U73-04` | `[bug:low]` | `Kicksecure/desktop-config-dist` (`f56c393e` / `3:19.2-1`) | Three functional bugs on upstream HEAD: `start-lxqt-session:92,102` dead `grep -F "^...$"`; `backlight_tool_dist.py:18` `PyQt5` import vs `python3-pyqt6` dep; `livecheck.py:898,976-980,1221` greedy octal regex, unescaped RichText HTML, and wrong `sys.argv[1]` error message. | Source + bash/python repro | Tracker note only (non-security, 14 Dec decision) |

## 2. Coverage Completed

1. **67-Repository Whonix/Kicksecure Delta Check (`2026-12-17T02:01:55Z`):** All 67 cloned repos in `/srv/qubes-lab/repos/` on `aws` (`boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) match live GitHub `HEAD` (`0` diffs) and audited commits (`raw/delta-67-repos.txt`).
2. **Two Never-Cloned Whonix 18 Packages (`covered-clean.md`):**
   - `Kicksecure/icon-pack-dist` (`bf066ffb617b0334705d3ee03318ad7697cca60f`, `3:5.4-1`, 57 files): **57/57 CLEAN** (static icons/packaging; 9 valid XML SVGs with 0 scripts, entities, or external URLs).
   - `Kicksecure/desktop-config-dist` (`f56c393e97f952ad47b3ed4414dec19073fec047`, `3:19.2-1`, 98 files): **0 cross-qube security findings**; 2 intra-VM/functional non-security findings (`EXP-U73-03`, `EXP-U73-04`); all remaining 93 files CLEAN.
3. **Live Bare-Metal Time-Sync Matrix (`perf2bm`, KSM=0, dom0 `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`):**
   - Host versions: `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-addon-whonix-4.3.7-1.fc41`, `whonix-gateway-18` `4.3.0-202607021547`, `whonix-workstation-18` `4.3.0-202607021744`, `sdwdate 3:28.5-1`, `whonix-firewall 3:18.9-1`, `helper-scripts 3:52.6-1`, `timesanitycheck 3:9.9-1`, `bootclockrandomization 3:8.1-1`, `tor <version>-1~d13.trixie+1`, `privleap 3:5.9-1`.
   - Local 3-authority, 3-relay, 3-onion Tor network on throwaway `sys-net` (`198.51.100.10`) with 3h production consensus windows (`valid-until = valid-after + 3h`). Note: bare-metal qubes have no internet; `TestingTorNetwork 0` confirmed on gateway in `probe_bwd_43200s_notest`.

| Arm | Scenario | Gateway State | Workstation State | Curl over Tor | Classification |
|---|---|---|---|---|---|
| `C0_baseline` | Normal UTC boot | Synced `+0.4s` (9s), `circ=1` | Synced `-0.5s`, `fs=YES` | `rc=0` | Clean |
| `C1_running_step` | Live `dom0` `+2h` step while VMs running | Unchanged (`+0.3s`) | Unchanged (`+0.2s`) | `rc=0` | Clean |
| `M1_fwd_2h` | `dom0 +2h` before boot | Synced in 6.1s | Converges; early curl at `+7123.5s` | `rc=0` | Design (default `full` mode) |
| `M2_fwd_12h` | `dom0 +12h` before boot | Synced in 12.1s (`circuit_confirmed_backward_proceed`) | Converges | `rc=0` | Clean |
| `M3_fwd_3d` / `M4_fwd_2034` | `dom0 +3d` / `2034` before boot | Tor fails Ed25519 link handshake (14%); `anondate-set` refuses backward jump | Stalled, no Tor | `rc=7` | Design (DoS-only) |
| `probe_bwd_160s` / `600s` | `dom0 -160s` / `-600s` before boot | `circ=1`, `dormant=0`, synced | Synced (`-0.2s`/`-0.5s`) | `rc=0` | Clean |
| `M5_bwd_2h` / `M6_bwd_12h` | `dom0 -2h` / `-12h` (`TestingTorNetwork 1`) | Synced (`+0.4s`/`+0.6s`), `circ=0` | Stalled `-7240.2s` / `-43096.8s`, `fs=NO` | `rc=0` (`200 OK`) | **`EXP-U73-01`** |
| `probe_bwd_7200s` | `dom0 -2h`, late `ws` boot (`TestingTorNetwork 1`) | Synced 11.3s, `circ=0`, `dormant=1` | Stalled `-7138.5s`, `fs=NO`; recovers after curl (`+0.5s`) | `rc=0` (`200 OK`) | **`EXP-U73-01`** |
| `probe_bwd_7200s_notest` | `dom0 -2h`, late `ws` boot (`TestingTorNetwork 0`) | Synced 11.4s, `circ=1`, `dormant=1` | Synced `-0.1s`, `fs=YES` | `rc=0` (`200 OK`) | Caveat (dormant=1, circ=1) |
| `probe_bwd_43200s_notest` | `dom0 -12h`, late `ws` boot (`TestingTorNetwork 0`) | Synced 11.3s, `circ=0`, `dormant=1` | Stalled `-43159.2s`, `fs=NO`; recovers after curl (`+0.1s`) | `rc=0` (`200 OK`) | **`EXP-U73-01` (decisive)** |
| `M7_bwd_3d` / `M8_bwd_6mo` | `dom0 -3d` / `-6mo` before boot | `anondate-set` fixes pre-bootstrap; synced 16.9s | Synced | `rc=0` | Clean |
| `M9a..c` | Synced `gw`, steered `ws` (`+3d`/`-3d`/`2034`) | Synced | `sdwdate` fixes in 0.6s; immediate early curl on attacker clock | `rc=0` | Design (default `full` mode) |
| `M10_sysnet_restart` | Detach/stop/start/reattach `sys-net` | Kept `boot_id` + UTC (`+0.2s`) | Kept `boot_id` + UTC (`-0.1s`) | `rc=0` | Clean |
| `M11a..d` | Real Xen suspend/resume (`+2h`/`+3d`/`-3d`/`-2h`) | `suspend-pre` runs `full` mode (`5300/9040/9150` open); fwd snaps `+7196s`/`+259196s`; bwd ignored by Linux | Same (`full` mode; fwd snaps `+7196s`/`+259196s`) | Open (`full`) | **`EXP-U73-02`** |

## 3. Style-Check Verification & WARN Responses

Ran `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue` on all four internal `finding-NN/report.md` reports: **all 4 exited `0` (0 FAIL)**. Answers to every remaining WARN:

- `finding-01/report.md` (3 WARNs):
  - `S6 long_sentence` (line 3): single lead sentence carries all four security grounds required by the `security-grounds` rule; the Claude prose writer can split into two crisp sentences for any public issue.
  - `W11 identifier_density` (line 24): enumerates the five exact shipped package versions tested on bare metal; belongs in the Testing fold when converted to a public submission.
  - `W11 identifier_density` (line 36): names the exact Tor option (`TestingTorNetwork 0`) and measured skew (`-12h`, `-43159.2s`) needed to qualify the `-2h` vs `-12h` caveat accurately.
- `finding-02/report.md` (5 WARNs):
  - `S6 long_sentence` (line 3): single sentence ties bare-metal Qubes 4.3.2/Whonix 18 environment to both measured forward jumps; the Claude prose writer will condense for any public submission.
  - `W11 identifier_density` (lines 26, 28, 29) & `S11 parenthetical` (line 29): list the exact Xen commands (`virsh dompmsuspend`, `qvm-sync-clock`, `virsh dompmwakeup`), all four tested skew arms, exact firewall log string/ports (`5300/9040/9150`), and measured `+7196.3s` / `+259196.3s` resume deltas so `EXP-U73-ver` can re-run verbatim.
- `finding-03/report.md` (2 WARNs):
  - `W11 identifier_density` (lines 10, 15): cite exact `privleap` subject/binary path and Linux sysctl/exception (`fs.protected_symlinks=1`, `PermissionError`) for precision in an internal tracker note.
- `finding-04/report.md` (3 WARNs):
  - `lead` (line 3): names commit `f56c393e` in an internal tracker note to distinguish upstream HEAD `3:19.2-1` from shipped Whonix 18 `3:17.9-1`.
  - `W11 identifier_density` (lines 8, 9): enumerate the exact files and escaping bug inputs/outputs (`backlight_tool_dist.py`, `debian/control`, `livecheck.py`, `/mnt/usb\0401`) for three grouped minor defects in one tracker note.

## 4. Cleanup & Host Hygiene

- `perf2bm`: all 5 throwaway qubes/templates (`e2e-exp-u73-ws`, `-gw`, `-net`, `-ws-tpl`, `-gw-tpl`) and `/root/e2e/exp-u73` deleted (`0` leftover qubes, `0` leftover LVs, `0` suspended dm devices); `clockvm` restored to default; dom0 UTC clock restored (`<= 1s` drift); `rpm -V` clean; `SWAP.log` END logged; `/root/e2e/LOCK` released.
- `aws2`: `/srv/lanes/EXP-U73/scratch/` (shallow clones + temporary scripts/copies) deleted after verifying all artifacts on `aws`.

## 5. Model Record (Measured From Transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-EXP-U73--/2026-12-17T01-56-28-702Z_01a281b7-139e-7c46-893a-aac2782a0e55.jsonl`

| Step | Model Used | Assistant Turns / Notes |
|---|---|---|
| Setup, duplicate checks, 67-repo delta check | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | 0 refusals, 0 fallbacks |
| Line-by-line audit of `desktop-config-dist` (98 files) & `icon-pack-dist` (57 files) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | 0 refusals, 0 fallbacks |
| Local Tor testbed harness, bare-metal clock-skew & suspend/resume matrix (`perf2bm`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | 0 refusals, 0 fallbacks |
| Internal reports, `covered-clean.md`, `PATCH-SPEC.md`, `PROSE-SPEC.md`, `SUMMARY.md` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | Total: `218/218` (`100%`) on Gemini 4 Neon (0 Claude/GPT turns; `EXP-U73-ver` on Claude Opus 5.5 is 100% independent) |
| Submitted fix code & user-facing proof READMEs / upstream prose | Not performed (delegated to Claude writer after `EXP-U73-ver`) | Per 14/16 Dec standing rules |
