# Adversarial Verification: UPSTREAM-DELTA-REVIEW-20261214

Independent verification of the two leads, coverage claims, and merge-conflict notes from `UPSTREAM-DELTA-REVIEW-20261214`. Both leads were confirmed live in three-arm (`baseline -> patched -> revert`) runs on a fresh private nested Qubes OS 4.3.2 lab (Xen `4.19.6`, KSM on at L0; no timing or memory-accounting figure is claimed). Neither finding demonstrates a confidentiality or integrity break across a Qubes trust boundary, so both remain non-security bugs (`bug:mid` and `bug:low`).

## Verdicts

| finding | verdict | evidence tier | kind:priority | where it should go | proof folder |
|---|---|---|---|---|---|
| `qubes-core-admin#810` guest-requested reboot hits undefined `_check_reboot_counter()` (plus `qmemman` `save_mem`/`release_unclaimed_mem`, `default_allowed_reboots` event `name="netvm"`, and `integ/misc.py:75` `event=event[0]`) (`leads/qubes-core-admin-56b3b9414f65.md`) | Confirmed (primary + 3 sibling slips; 2 bonus slips beyond source lane; corrected `qvm-kill` prediction) | Live nested Qubes OS 4.3.2 3-arm RPM run (`e4f81ba1` + libvirt `0020` patch, KSM on at L0) + 3-arm behavioural unit suite | `bug:mid` | Short factual comment on merged PR `QubesOS/qubes-core-admin#810` (6-line fix patch in tracker; no new issue or 21st PR) | `proof-for-publish/QubesOS__qubes-core-admin__810-reboot-followup/` |
| `qubes-core-vchan-xen#48` blocking-wrapper ring-index TOCTOU bypasses `@releaseDomain` death watch (`leads/qubes-core-vchan-xen-4a64dca06b52.md`) | Confirmed (reproduced on real unmodified `qrexec-daemon` `4.3.15-1` and all 4 direct blocking functions) | Live nested Qubes OS 4.3.2 3-arm RPM run (`866285a` vs `866285a.fix`, Xen `4.19.6`, KSM on at L0) + compile matrix | `bug:low` | Very short factual comment (~55 words) on merged PR `QubesOS/qubes-core-vchan-xen#48` or tracker only (judge call; author called prior review hard to read) | `proof-for-publish/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/` |

## Finding 1: `QubesOS/qubes-core-admin#810` reboot-request path (`e4f81ba169bc`)

Upstream `main` remained at `e4f81ba169bc5cd467c26ab9cf7f2970497a07af` and `release4.3` at `d092db8bd9` at 2026-12-14 11:40 UTC; no newer PR or `qubes-issues` ticket covers this regression.

- **What was reproduced live (`raw/logs/04a_admin_arm1_baseline.log`, `04b_admin_arm2_patched.log`, `04c_admin_arm3_revert.log`, `04d_admin_behav_unit_3arms.log`, `boot_id=9415bff7-b808-4c16-9921-cc60d98c363d`):**
  - **Arm 1 (baseline `qubes-core-dom0-4.4.1.e4f81ba1-1.fc41.noarch` + `libvirt-10.5.0-3.reboot` with upstream `0020-libxl-Propagate-reboot-stopped-reason.patch`):**
    - Default AppVM (`allowed_reboots=0`), opted-in AppVM (`allowed_reboots=1`), and DispVM (`auto_cleanup=True`) all crashed `_domain_stopped_coro()` at `qubes/vm/qubesvm.py:1952` with `AttributeError: 'AppVM'/'DispVM' object has no attribute '_check_reboot_counter'`.
    - All three domains stayed preserved in `xl list` (`---sr-`, 784 MiB RAM) while `qvm-ls` reported `Halted` and `qvm-prefs xid` stayed stale (`5`). The DispVM remained in `qvm-ls` (not auto-cleaned).
    - **Correction to source lane prediction:** `qvm-kill` did NOT fail with "not started"; it exited `0` as a no-op because the qube was cached as `Halted`, leaving the Xen domain alive. `qvm-start` then failed (`rc=1`) with `Error: Logical Volume "vm-e2e-udrver-v1-volatile" already exists in volume group "qubes_dom0"`. Recovery required `xl destroy` + `systemctl restart qubesd`.
    - Direct `QMemmanClient().save_mem(5)` returned `False` (`WARNING: domain was removed before saving memory`) because `systemstate.py:99` compares int `info[0]["domid"]` against string `domid`.
    - Behavioural unit suite (`raw/logs/04d_admin_behav_unit_3arms.log`) failed 5/5 on baseline, additionally proving two slips beyond the primary crash: `qubes/app.py:2087` fired `property-reset:allowed_reboots` with `name="netvm"`, and `qubes/tests/integ/misc.py:75` waited on `'d'` (`event[0]`) instead of `'domain-pre-start'` (`start_events[0]`).
  - **Arm 2 (patched `qubes-core-dom0-4.4.1.e4f81ba1.fix-1.fc41.noarch`, 6-line `patches/0001-Fix-reboot-stop-handler-qmemman-save_mem-and-misc-test.patch`):**
    - Default AppVM `reboot` destroyed the Xen domain cleanly (`Halted`, `xid=-1`).
    - Opted-in AppVM (`allowed_reboots=1`): reboot #1 ran `save_mem(domid='9')` (`domain '9' holds 839,909,376)`), skipped premature `del_domain`, ran `claim_mem(old_domid='9', mem_size=643,039,232)`, restarted as `domid=10` (`REBOOT1_ALIVE_OK`, `counter=1`); reboot #2 logged `Skipping reboot as 'allowed_reboots_counter' (2) exceeded 'allowed_reboots' (1)`, destroyed the domain, and reset `counter=0`.
    - DispVM (`auto_cleanup=True`) `reboot` destroyed the domain and deleted the disposable (`disp2 exists after reboot: NO`).
    - Live `qmemman` `save_mem(12)` + 16 s expiry cleanly logged `releasing reserved domain 12` at DEBUG level (`%s` fix at `systemstate.py:138`, a second bonus bug caught during verification).
    - Must-keep-working checks all passed: `qvm-shutdown --wait`, start-after-stop + guest `poweroff`, `qvm-kill`, disposable `auto_cleanup` after normal `poweroff`, `python3 -m unittest qubes.tests.qmemman` (7/7 OK), and `test_lead1_admin_reboot_behav` (5/5 OK).
  - **Arm 3 (revert to `4.4.1.e4f81ba1-1`):** Reproduced the `AttributeError`, preserved `---sr-` domid 17 in `xl list`, stale `xid=17`, `qvm-kill` no-op (`rc=0`), and 5/5 behavioural unit failures.
- **Threat-model placement and channel:** Any qube can trigger `reboot`, but impact stays confined to that qube's own domain/storage bookkeeping (no cross-qube confidentiality or integrity break). Rated `bug:mid` because it breaks every guest reboot on unreleased R4.4 `main` with updated libvirt and blocks `#810`'s own integration tests (`R4.3` is unaffected). Recommend a short factual comment on merged PR `#810` rather than a new issue or a 21st open PR on `qubes-core-admin`.

## Finding 2: `QubesOS/qubes-core-vchan-xen#48` blocking-wrapper TOCTOU (`866285adb878`)

Upstream `main` remained at `866285adb87896e3e25d97c5865e3fef1ec73689` at 2026-12-14 11:40 UTC; `qubes-issues#9884` is closed as fixed by `#48`, and no newer PR or issue exists.

- **What was reproduced live (`raw/logs/03e_qrexec_daemon_recv_toctou.log`, `03a_vchan_arm1_baseline.log`, `03b_vchan_arm2_patched.log`, `03c_vchan_arm3_revert.log`, `vchan-compile-matrix.log`):**
  - **Real unmodified `qrexec-daemon` (`qubes-core-qrexec-dom0-4.3.15-1.fc41`, `raw/logs/03e_qrexec_daemon_recv_toctou.log`, `boot_id=9415bff7-b808-4c16-9921-cc60d98c363d`):**
    - Sending valid `MSG_CONNECTION_TERMINATED` headers (`len=8`, `sizeof(struct exec_params)`) and toggling `wr_prod` between `c1+8` and `c1` hits the TOCTOU window in `libvchan_recv()` (`vchan/io.c:310-317`).
    - **Arm 1 (baseline `4.2.8.866285a-1`):** `qrexec-daemon` (pid 4072) parked in `evtchn_read` within 0.6 s (`hit_step=6`). 10 s after `qvm-kill`, `qrexec-daemon` remained STUCK in `evtchn_read` and `xl list` showed `(null)` domid 1 (`--p--d`) until `kill -9 4072`.
    - **Arm 2 (patched `4.2.8.866285a.fix-1`, `patches/0001-vchan-keep-blocking-waits-inside-death-watch-loop.patch`):** `qrexec-daemon` (pid 4806) never entered `evtchn_read` (stayed in `poll_schedule_timeout`). After `qvm-kill`, it logged `Error while vchan recv params, exiting` and exited cleanly with zero `(null)` domain in `xl list`.
    - **Arm 3 (revert to `4.2.8.866285a-1`):** `qrexec-daemon` (pid 6030) parked in `evtchn_read` within 3.1 s (`hit_step=31`), stayed STUCK 10 s after `qvm-kill`, and left `(null)` domid 3 (`--p--d`) until `kill -9`.
  - **Direct `libvchan_{send,write,recv,read}` (`raw/logs/03a`-`03c`, `boot_id=039013d7-8a1f-4f70-bfbb-e33a24cfdde8`):**
    - Control arm (honest blocked peer on baseline `866285a`): exited in 2.381 s after `qvm-kill`, zero `(null)` domain.
    - Arm 1 (baseline): all 4 functions (`send`, `write`, `recv`, `read`) hit `evtchn_read`; `send` and `read` stayed STUCK 10 s after `qvm-kill`, leaving `(null)` domid 12 until `kill -9`.
    - Arm 2 (patched): `saw_evtchn_read=NO` for all 4, `STUCK_COUNT=0`, zero `(null)` domain. Must-keep-working checks all passed: `qvm-run`, `qubes.WaitForSession`, 50 MiB bidirectional roundtrip (SHA-256 `ea40d994...` exact match), `qvm-pause`/`qvm-unpause` mid-call, `qrexec-client -w 5` against SIGSTOP'd `qubes-qrexec-agent` (`rc=125`, `elapsed_s=5`, `vchan connection timeout`), and `qvm-shutdown --wait`.
    - Arm 3 (revert): `send` and `recv` hit `evtchn_read` again; `recv` stayed STUCK 10 s after `qvm-kill`, leaving `(null)` domid 18.
  - **Secondary checks requested by the lead:**
    - Marmarek's Xen 4.19 `@releaseDomain` checks (`03a`): shutting down `e2e-udrver-v2` produced `cpu_ticks_delta=0` on `v1`'s `qrexec-daemon` (no `ppoll()` spin); `qvm-pause`/`qvm-unpause` left `qrexec-daemon` healthy (`AFTER_UNPAUSE_OK`).
    - Resource count measured live on `qrexec-daemon` (`03e`): `Threads: 2` (+1 libxenstore watch reader thread) and +4 FDs (`eventpoll`, watch pipe pair, second xenstore socket) per dom0 vchan.
    - Source audit of `libvchan_fd_for_select()` callers (`qubes-core-qrexec`, `qubes-core-qubesdb`, `qubes-gui-daemon` including `pulse/pacat-simple-vchan.c`): all poll and call `libvchan_wait()` on revents; `gui-daemon/xside.c` post-init `fork()`s immediately `exec*()`/`_exit()`.
    - Compile matrix (`raw/logs/vchan-compile-matrix.log`): clean under `-Wall -Wextra -Werror`, `-DHAVE_RELEASE_DOMAIN_DOMID_WATCH`, and `-DCONFIG_STUBDOM`.
- **Threat-model placement and channel:** Requires a compromised guest deliberately flipping its own shared ring indices; only sticks that guest's own dom0 helper and leaves its own `(null)` domain until `kill -9`, and is not a regression vs pre-`#48`. Rated `bug:low`. Recommend an ultra-short (~55 words) factual note on `#48` (respecting the author's feedback that our 4 Dec review was hard to read) or tracker-only at the judge's discretion.

## Coverage Spot-Check and Open PR Conflicts

- **Delta completeness:** Verified `raw/delta.txt` (204 repos, `stale_vs_upstream 0`) and re-ran `git ls-remote` at 2026-12-14 11:40 UTC on all four moved default branches plus `qubes-core-libvirt`: none moved since 05:58 UTC.
- **Non-lead commits spot-checked clean:** `qubes-core-admin` `d51ff4a3` (1 log line), `a51e30c2` (underscore rename), `12745f48`/`085fd868`/`0f4b0adb` (#919 deferred template update for halted disposables, admin-only), `0958ccbc`/`e4f81ba1` (#1028 moves `VIR_DOMAIN_EVENT_STOPPED_REBOOT` inside `try:`); `qubes-desktop-linux-manager` `d667b3d2`/`364dc8a9` (#367 1-line `clear_cache()`); `qubes-mirage-firewall` `80bdb884` (our #241 RNG fix); `qubes-core-vchan-xen` `866285ad` (Xen 4.22 `#ifdef` watch path).
- **Merge-conflict claims verified (no impact on either verdict):**
  - `QubesOS/qubes-core-admin#1006`: confirmed conflict in `qubes/qmemman/systemstate.py` around `is_balance_req_significant` / `is_balance_req_urgent` (handled by separate lane `REBASE-1006`). Our Lead 1 patch touches `systemstate.py:99,102,138`, disjoint from `#1006`'s conflict hunk.
  - `QubesOS/qubes-core-vchan-xen#49`: confirmed conflict in `vchan/io.c` and `vchan/libvchan_private.h` plus the silent `vchan/init.c` auto-merge NULL-`xc_handle` trap (handled by separate lane `VCHAN-49-REV`). Our Lead 2 patch touches `vchan/io.c:233-318`, disjoint from `#49`'s hunks.

## Model Attribution

- All verification analysis, source/coverage/duplicate audits, live three-arm experiments (`03a`-`03e`, `04a`-`04d`), patches, proof folders, and verdicts were executed by `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`) with zero safety/policy refusals.
- During the initial setup attempt (`attempt-1`, 06:02-07:07 UTC, before live arms), a transient provider hard-error triggered one single-turn fallback (`gemini-4-neon -> gemini-4-carbon -> claude-opus-5-5`); all subsequent attempts (`attempt-2`, `attempt-3`, and the completing run) ran solely on `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`).

## Proof Folders for Publication and Judge Queue Items

- Proof folders ready under `proof-for-publish/` (scrubbed, role-mapped, zero lab/host/lane names):
  - `proof-for-publish/QubesOS__qubes-core-admin__810-reboot-followup/`
  - `proof-for-publish/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/`
- Judge-queue manifests staged in `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/`:
  - `UPSTREAM-DELTA-REVIEW-20261214-ver-core-admin-810-comment.json` (`kind: comment`, `bug:mid`, target `QubesOS/qubes-core-admin#810`)
  - `UPSTREAM-DELTA-REVIEW-20261214-ver-vchan-xen-48-comment.json` (`kind: comment`, `bug:low`, target `QubesOS/qubes-core-vchan-xen#48`)

## Cleanup

- Temporary nested Qubes OS VM `qubes-udrver` on `aws4` was powered off and `/srv/e2e/udrver` deleted (`ps -ef | grep udrver` empty; `/srv/e2e/udrver` absent). No VMs, qubes, or locks were created on `aws3`, `perf2bm`, `perf3bm`, or shared labs.
