# EXP-U73-ver: adversarial verification of EXP-U73 (Whonix 18 time sync, desktop-config-dist)

No EXP-U73 finding is a confirmed security issue. All four are real defects at `bug:low`. F01 and F02 are downgraded from the finder's `[sec:low]`: their mechanisms hold, but the demonstrated effect is the documented default behaviour (F02), or a timing-dependent wait whose worst case is a denial of service (F01). So no judge-queue item was written: none is security-confirmed, and non-security submissions are stopped (user, 14 Dec). Each finding has a tracker note in `tracker-notes/`.

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| EXP-U73-01: a large forward clock step on Whonix-Gateway leaves Tor without predicted circuits, and Whonix-Workstation's sdwdate then waits for the first Tor stream | **downgraded** from sec:low. Mechanism confirmed. The wait needs a race to go one way (1 of 4 long-step runs here, 4 of 5 in the finder's local test network, which mostly used TestingTorNetwork 1). The 60-180 min stall was never observed. No security effect demonstrated | live bare metal for the workstation side (`raw/perf3bm/live.log` PHASE 5); real Tor <version> binary on the live Tor network with a faked wall clock for the gateway side (`raw/harness/out/*.jsonl`, `raw/harness/arms-table.md`); source (`raw/code/`). The full chain was not rerun as one sequence | bug:low | tracker only (`tracker-notes/01-workstation-time-sync-waits-after-gateway-clock-step.md`) | `proof-for-publish/whonix18-time-sync-checks/` |
| EXP-U73-02: sdwdate `suspend-pre` passes `firewall_mode=timesync-fail-closed` as an env var, and the default config overrides it | **downgraded** from sec:low. Reproduced live, but the default-config result is the documented full-mode default (since 2017), and users who opt in get fail-closed after the hook (shown live). Dead call with a false log line | live bare metal: real `qubes.SuspendPreAll` in the workstation, default vs opt-in; dry run on gateway and workstation (`raw/perf3bm/live.log` PHASES 2-4); source and git history (`raw/code/code-reads.md`) | bug:low | tracker only (`tracker-notes/02-suspend-pre-fail-closed-call-has-no-effect.md`) | `proof-for-publish/whonix18-time-sync-checks/` |
| EXP-U73-03: `/run/backlight-tool-dist` is 0777 without the sticky bit | **confirmed** as bug:low. Live in both Whonix 18 qubes; the root helper exits before reading the file because Qubes qubes have no backlight driver | live VM on bare metal (`raw/perf3bm/live.log` PHASE 6); source | bug:low | tracker only (`tracker-notes/03-backlight-runtime-dir-not-sticky.md`) | `proof-for-publish/desktop-config-dist-checks/` |
| EXP-U73-04: three functional bugs in desktop-config-dist | **confirmed with corrections**. The finder's livecheck line numbers (898, 1221) are wrong on HEAD (1015, 1368), and its symptom is wrong: `\0401` decodes to `ā`, not `\x01`. RichText escaping was not rechecked | source at f56c393e; standalone run of the decoding loop (`proof-for-publish/desktop-config-dist-checks/logs/`) | bug:low | tracker only (`tracker-notes/04-desktop-config-dist-functional-bugs.md`) | `proof-for-publish/desktop-config-dist-checks/` |

Judge-queue items: none (no confirmed security finding). Duplicates: none found for any of the four (section 6).
Verifier: `anthropic/claude-opus-5-5` for every step of this lane, 0 refusals and 0 fallbacks (`raw/model-mix.txt`). The finder ran 220/220 turns on `ai-gateway/gemini/gemini-4-neon`, so the review is cross-family.

## 1. EXP-U73-01: gateway clock step, Tor without circuits, workstation wait

**What holds (with evidence):**

1. A compromised clock qube can set dom0's clock to any well-formed UTC time after 2022-07-10. Every qube then boots from that clock. Source: `/usr/bin/qvm-sync-clock` from qubes-core-dom0-4.3.53 checks only format, UTC and that floor before `date -s` and `hwclock --systohc` (`raw/code/code-reads.md`, last sections). That is by design.
2. A forward wall-clock step of 100 s or more that the monotonic clock doesn't see makes Tor run `circuit_note_clock_jumped()`. That clears `status/circuit-established` and marks all circuits unusable (Tor <version> source, `raw/code/tor-<version>.md`). All six harness runs logged `CLOCK_JUMPED` and `CIRCUIT_NOT_ESTABLISHED REASON=CLOCK_JUMPED`.
3. After a 2 h or 12 h step, `GETINFO dormant` returned 1 in 4 of 4 runs, and 0 in both 10-minute controls. That value comes from `rep_hist_circbuilding_dormant()`: no predicted ports or internal circuits left after a step longer than the prediction window. That window is `channelpadding_get_circuits_available_timeout()`, 30-60 min by default (`nf_conntimeout_clients` 1800 s plus a random part).
4. The workstation can't detect or end that state. Its onion-grater profile (`30_whonix-default.yml`) allows `SIGNAL NEWNYM` and `GETINFO status/circuit-established`. It filters `GETINFO dormant`, `SIGNAL ACTIVE` and `EXTENDCIRCUIT` (live: "Command filtered" and the gateway's onion-grater journal lines, `raw/perf3bm/live.log` PHASE 5). The workstation's pre-script printed "Tor Dormant Result: Unknown" and "Circuit confirmation (workstation): status/circuit-established = '0'", then exited 2. sdwdate's preparation loop retries every 3-10 s with no upper bound (`sdwdate.py:190-271`).
5. In the quiescent case the stall is real. In run B12h (12 h step, circuit-build learning off, like a gateway with a persisted `/var/lib/tor` state), `circuit-established` stayed 0 with zero circuits for 543 s. `SIGNAL NEWNYM` and then `SIGNAL ACTIVE` changed nothing. One SOCKS request built a circuit at once (`raw/harness/out/B12h.jsonl`). Qubes-Whonix persists `/var/lib/tor` through bind-dirs (`30_anon-gw-anonymizer-config.conf`).

**What does not hold or was overstated:**

1. The wait is timing-dependent, not the normal outcome. `circuit-established` came back to 1 within a second in 3 of my 4 long-step runs (A12h, A2h with learning on; B2h with learning off), because a circuit still being built completed after the step. The finder's own `probe_bwd_7200s_notest` (TestingTorNetwork 0, -2 h) also kept `circ=1`. In a real sys-whonix, any circuit in flight at the moment sdwdate steps the clock ends the condition.
2. "Tor enters dormant mode even though the dormant timeout is disabled" mixes two things. `GETINFO dormant` reports idle circuit prediction (`rep_hist_circbuilding_dormant`), not the DormantClientTimeout mode that `DormantTimeoutEnabled 0` turns off. The threshold is the 30-60 min prediction window, not a fixed 1 h.
3. The finder's PATCH-SPEC option A, `SIGNAL ACTIVE` then a circuit check, would not help on its own. `SIGNAL ACTIVE` only calls `note_user_activity()` (Tor `main.c`), and it left B12h unchanged. Building a circuit does work, whether through `EXTENDCIRCUIT 0` (the existing `tor-circuit-built-check` privleap action) or any stream.
4. Neither lane observed the 60-180 min wait. The finder watched at most 75 s before its curl, and I watched 543 s on the bare Tor client. The duration follows from the gateway's sdwdate sleeping 60-180 min after a success (`sdwdate.py:819-832`).

**Kind (why `bug`, not `sec`)** follows the four grounds and qubes-description-quality D4.1, D4.2 and D4.5. The attacker (a compromised clock qube) and the precondition (a slow dom0 clock at gateway boot) are real. But the demonstrated effect, workstation Tor traffic leaving while its clock is unsynced, is what default full mode does at every boot. The firewall config says `"full" (default): Full network access. timesync-fail-closed is not used.`, and the finder itself classed its M1 and M9 arms as "Design (default full mode)". The attack only stretches that window until the user's first stream, when sdwdate syncs 10-25 s later. No linkage or deanonymization was shown. Using a clock offset would need a colluding destination, and with sys-net already watching entry traffic that is end-to-end correlation, which Tor doesn't claim to resist. In the opt-in fail-closed mode the effect is a denial of service only. Priority low: it is race-dependent, ends at the first stream, and needs no fix for the default mode's security.

## 2. EXP-U73-02: suspend-pre's fail-closed call

**What holds.** `suspend-pre:77` runs `firewall_mode="timesync-fail-closed" whonix_firewall`. `whonix-gateway-firewall` (and the workstation script) parse options, then source `/etc/whonix_firewall.d/*.conf`, which sets `firewall_mode=full`, before `firewall_mode_detection()`. Only `--mode` survives, as `firewall_mode_cli` (`raw/code/code-reads.md`). Live on bare metal, the real `qubes.SuspendPreAll` ran in the workstation with sdwdate marked synced:

| Config | Firewall output | nft ruleset |
|---|---|---|
| default | `Running in full mode.` | sha 4274ab45 before and after, 92 lines, 9 reject rules |
| opt-in `firewall_mode=timesync-fail-closed` | `Running in timesync-fail-closed mode.` | 0e2637a2, 143 lines, 51 reject rules |

The dry run on the gateway and the workstation gave: env-var form full, `--mode` form fail-closed, plain form full (`raw/perf3bm/live.log` PHASE 4).

**What doesn't hold.** The finder's "post-resume timesync-fail-closed boundary" doesn't exist for default users by design. The env-var line dates from 2016-09-15 (`5262c9d`, design task T551). On 2017-12-02, `50fc4ac` ("Setting firewall_mode always to full by default because the following usability issues are not yet resolved") made full mode the default everywhere, which silently disabled the resume case too. The 2026 `--mode` work (`39edca4`, `67396ed`) was for users switching modes by hand, not for this hook. Users who opt in to fail-closed get it after the hook, because their config value wins. A public 2020 log in QubesOS/qubes-issues#5568 already shows the firewall in full mode right after `suspend-pre`. The resume clock part (Xen resume moves both qubes to dom0's clock) was not rerun. qubesd's `suspend()` does use `pMSuspendForDuration` for qrexec qubes, matching the finder's `dompmsuspend` arms. It doesn't change the verdict, because full mode after resume equals full mode after boot.

**Kind.** `bug`: no promised boundary breaks (D4.5). The defect is dead code and a false log line, and the fix direction is a maintainer design choice. Priority low.

## 3. EXP-U73-03: backlight runtime directory

The tmpfiles line is `d /run/backlight-tool-dist 0777 root root -`. Live in both qubes: `drwxrwxrwx 777 root:root`, `/sys/class/backlight` empty. `leaprun backlight-tool-dist-handler-get` printed "ERROR: No backlight driver found!", because the handler resolves a driver at line 187 before any mode reads `bl_pct`. `read_integer_file` echoes file contents only when they are an integer. user-sysmaint-split 3:12.5-1 is installed in both templates, and `user` has no sudo, so user and root are separate there. But the root path isn't reachable in Qubes qubes. The user-side write through a planted link can only write 1-100 into a file `user` can already write. In-VM hardening only (D4.2): `bug:low`. Not rerun: the finder's kernel check that `fs.protected_symlinks` ignores non-sticky directories. That is documented kernel behaviour.

## 4. EXP-U73-04: functional bugs

- `start-lxqt-session:92,102`: `grep --quiet --ignore-case --fixed-strings -- "^${line}\$"` never matches, so the broken-profile self-repair never runs. The only caller is greetd (`etc/greetd/wlgreet.toml.d/30_desktop-config-dist.conf`).
- `backlight_tool_dist.py:18-25` imports PyQt5, while `debian/control:17` depends only on `python3-pyqt6` (added in `5311f43` for livecheck).
- `livecheck.py:1015`: `re.compile(r"\\\d+")` decodes `/mnt/usb\0401` to `/mnt/usbā` (expected `/mnt/usb 1`) and leaves `\0409` undecoded. `livecheck.py:1368` prints `sys.argv[1]`. The user service has `ConditionPathExists=!/usr/share/qubes/marker-vm`.

Confirmed in source; the finder's line numbers and decoding symptom are corrected above. `bug:low`, not reachable in Qubes qubes.

## 5. Coverage spot-check of EXP-U73's clean claims

- The repo-freshness claim holds. I cloned 17 repos fresh from GitHub on 17 Dec, and each HEAD equals `git ls-remote` HEAD. 14 of them are in the Whonix/Kicksecure set. 13 match the audited commit in EXP-U73's `raw/delta-67-repos.txt` (for example sdwdate 8bc75a5, whonix-firewall 919cbd6, onion-grater 347c8f0, helper-scripts 12ff216, anon-gw-anonymizer-config d498a4a, systemcheck 53be64f, privleap f78dcfd). desktop-config-dist f56c393e isn't in that file because it was newly cloned, and it matches EXP-U73's SUMMARY. The other three clones are QubesOS repos plus Tor, used only for code reads.
- Installed versions on my bare-metal run match the finder's list: sdwdate 3:28.5-1, whonix-firewall 3:18.9-1, helper-scripts 3:52.6-1, onion-grater 3:14.1-1, tor <version>-1~d13.trixie+1, privleap 3:5.9-1, desktop-config-dist 3:17.9-1 (`raw/perf3bm/live.log` PHASE 1).
- desktop-config-dist's privileged entry points are the privleap actions (four backlight handler modes, `user` only), two root system units (`greetd-config-build`, `livecheck-lsblk`) and no sudoers or polkit files. That agrees with `covered-clean.md` having F03 as the only privilege-boundary item. I didn't re-read all 98 files or the 57 icon-pack files.

## 6. Duplicate checks

- Our submissions (`/srv/qubes-lab/tracker/docs/submissions.md`, 17 Dec 03:00) have nothing on these mechanisms. The nearest items are Kicksecure/sdwdate#60 (replay floor) and Whonix/whonix-firewall#21, #22 and #23 (different rules). The JUDGE-QUEUE items, claimed, done and held dirs have no item on suspend-pre, firewall_mode, dormant Tor or the backlight dir. The tracker has no advisory or proof on these (the whonix-firewall#22 rework uses fail-closed by config only). Lane EXP-U27 lists "Whonix time sync (sdwdate) against a clock jump" as not tested.
- On GitHub (anonymous), every open PR on Kicksecure/sdwdate, Whonix/whonix-firewall, Kicksecure/helper-scripts, Kicksecure/desktop-config-dist and Whonix/onion-grater is unrelated. helper-scripts#47 changes only how a failed circuit check is reported. Searches for suspend-pre, firewall_mode, timesync-fail-closed, backlight-tool-dist and livecheck octal found nothing relevant (`raw/github-dup-search.txt`).
- On the Whonix forum, T551 (the 2016 design task, open at migration) and T533 discuss the design, not this override. "sys-whonix (sdwdate) not properly resuming from suspend" (2022) is a clocksource issue. "Unable to synchronize time" (2026-11) was caused by Tor consensus gaps, and "Backlight tool stopped working" (2026-10) by a lockfile bug.

## 7. Lab work, cleanup and hygiene

- perf3bm was the bare-metal host (KSM off, Xen 4.19.6-7, dom0 boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd). Throwaway templates `e2e-exp-u73-ver-{gw,ws}-tpl` came from the cached RPMs: `rpm -K` reported "digests signatures OK", while qvm-template's own keyring check failed, so the install used `--nogpgcheck`. The qubes were `e2e-exp-u73-ver-gw` (no uplink) and `e2e-exp-u73-ver-ws`. All four qubes and `/root/e2e/exp-u73-ver` were removed at the end (section 9). No dom0 package or global pref was changed, so no LOCK was needed there.
- aws2 ran the Tor client harness in podman (`raw/harness/`). A first attempt failed because libfaketime broke Tor's worker pool. That is fixed with `FAKETIME_FORCE_MONOTONIC_FIX=0`, and every run records that only the wall clock moved (`mono_offset_s` 0). Containers, image and clones were removed at the end.
- **perf2bm clock (EXP-U73 leftover), fixed.** perf2bm's dom0 was 247.56 s slow (5 samples against aws2, which matches Google's `Date` header). Its dom0 runs no NTP and has no clockvm. EXP-U73's cleanup had set it to a slow "reference UTC" and written that to the RTC with `hwclock --systohc` (its SWAP.log line 03:26:42Z). The slow time survived the 03:50Z reboot by LAB-HOST-UPDATE-20261217. I stepped it +247.557 s under `flock /root/e2e/LOCK` with no qubes running, ran `hwclock --systohc` and logged START and END in `/root/e2e/SWAP.log`. The offset afterwards was -0.006 s (boot_id e9a577f1-113b-43c8-89f9-a1968ce39ff8). Lanes that used perf2bm between about 03:27Z and 04:17Z saw dom0 time 3.5 to 4 minutes slow.

## 8. Style check of the texts meant for publication

`style-check --kind issue` passes with 0 failures on the four tracker notes (0 warnings) and the two proof READMEs. Each README has one WARN, `models-line: the per-step model list belongs on the proof page, not in the body`. The proof README is that proof page, so the `Models used:` line stays. Lab qube names, host names and internal addresses were replaced in `proof-for-publish/` (a grep for lab identifiers there finds none).

## 9. Model record

| Step | Model |
|---|---|
| Finding, first live runs, PATCH-SPEC/PROSE-SPEC (EXP-U73) | ai-gateway/gemini/gemini-4-neon, 220/220 turns |
| Code review, duplicate search, harness, bare-metal runs, verdicts, tracker notes, proof READMEs, this summary (EXP-U73-ver) | anthropic/claude-opus-5-5, all turns, 0 refusals, 0 fallbacks |

## 10. Not done

- I didn't rerun the full live chain (clock qube steering dom0, gateway boot, workstation wait) as one sequence, or the finder's local Tor test network. The gateway side ran against the live Tor network instead.
- No Qubes host suspend (not allowed on a shared host). I didn't rerun the finder's per-VM `dompmsuspend` arms, because the hook's firewall effect doesn't depend on them.
- On my offline gateway sdwdate wasn't running, so the gateway's `suspend-pre` skipped its firewall step. The gateway dry run covers the mode selection.
- No fix code: none of the findings is a security fix, and non-security submissions are stopped.
