VERDICT: confirmed [sec:low]

Independent second-model-family adversarial review (2026-12-14) of the prepared PR to `QubesOS/qubes-core-admin` (`api/internal: drop expired firewall rules on resume [sec:low]`, commit `d66a54e6d4635a99bb9c6569f887b6e09ff10a4b` on `main` `e4f81ba169bc5cd467c26ab9cf7f2970497a07af`).

## 1. Security grounds, threat model, and priority

Kind `sec` and priority `low` both hold up under skeptical review.

- Attacker and control: software running inside a firewalled qube that currently holds a temporary rule ("Allow full access for N min" in Qube Settings, default 5 minutes in `qubes-manager/ui/settingsdlg.ui`, or `qvm-firewall <qube> add --before 0 accept expire=+N`). That software controls only its own outbound network traffic; it cannot trigger host suspend.
- Boundary crossed: restricted AppVM -> firewall qube (`sys-firewall`) -> upstream network. In Qubes OS, `dom0` manages firewall policy and `sys-firewall` enforces it in a separate trust domain.
- Precondition and setup: default Qubes OS 4.3.2 configuration (stock Qube Settings temporary full access plus normal laptop lid-close suspend). Suspending a laptop while a 5-minute or 30-minute temporary exception is active is realistic in normal laptop use and is arguably more common than an administrator running `systemctl restart qubesd` (`#11319` / `#999`).
- Why this is `sec` and not a reliability bug with a stale `qvm-firewall list` display: the display is not stale; enforcement is. `Expire.expired` (`qubes/firewall.py:244`) checks `datetime.datetime.now()`, so `qvm-firewall list` and Qube Settings stop showing the rule immediately after wake-up and report the qube as locked down. Meanwhile, `sys-firewall` still enforces `0000 = action=accept` in QubesDB and `nftables` because `Firewall.save()` scheduled expiration with `loop.call_later()`, whose `CLOCK_MONOTONIC` clock does not advance during sleep. Qubes's own documentation (`user/security-in-qubes/data-leaks.html`) states that while firewalling does not stop intentional covert-channel leaks (types 1 and 2), it "can fully protect against leaks of type 3" (unintentional leaks by non-malicious software), and `qvm-firewall(1)` states that an `expire=` rule is automatically removed at the specified time. A user who opens a laptop after sleep, sees the qube listed as blocked in dom0, and resumes work with sensitive data has no indication that the qube still has full outbound access for minutes afterward. Both unintentional leaks (type 3) and ordinary non-covert-channel malware in the qube can reach forbidden destinations across the firewall boundary during that window.
- Why `low` (not `mid` or `high`, and not QSB): unlike `#11319` / `#999` (where the rule stays enforced indefinitely after a `qubesd` restart -> `[sec:mid]`), this fail-open window is self-limiting and bounded by the time the rule had left at suspend (at most the sleep duration, default <= 5 minutes in Qube Settings). It requires the coincidence of a host suspend while an opt-in temporary rule is active, and the qube receives no more total awake open time than the user granted, only delayed past the wall-clock deadline. Per `data-leaks.html`, firewalling is not a QSB-grade covert-channel barrier.

## 2. Correctness against current main and other lifecycle paths

Line-by-line review of `d66a54e6` against `origin/main` (`e4f81ba1`), `origin/release4.3` (`d092db8b`), and `v4.3.53` (`16d5a733`):

- Patch application: `git apply --check` is clean on `origin/main`, `origin/release4.3` (offset -29), and `v4.3.53` (offset -39).
- Right hook and placement: `qubes-core-admin-linux`'s `pm-utils/qubes-suspend.service` (`Before=sleep.target`, `WantedBy=sleep.target`) invokes `52qubes-pause-vms resume suspend` -> `internal.SuspendPost` on wake-up from S3 suspend, `s2idle`, `hibernate`, `hybrid-sleep`, and `suspend-then-hibernate`. Running the loop synchronously before `coros = []` / `vm.resume()` is critical: all VMs are still `Paused` or `Suspended`, while `vm.is_running()` and `netvm.is_running()` both stay `True` (`qubes/vm/qubesvm.py:1876-1900, 3065-3084`), so `Firewall.save()` -> `firewall-changed` -> `netvm.reload_firewall_for_vm(vm)` updates the firewall qube's QubesDB in dom0 before any client qube runs again. An asynchronous `CLOCK_REALTIME` `timerfd` callback would not guarantee ordering before `vm.resume()`.
- Domain filtering and exception handling: the two `isinstance` checks (`AdminVM` skip, `LocalVM` require) match the neighbouring loops in `suspend_pre` and `suspend_post`. Checked `setup.py` VM entry points and class hierarchy: every non-`AdminVM` `LocalVM` (`AppVM`, `DispVM`, `StandaloneVM`, `TemplateVM`) inherits `QubesVM(NetVMMixin, LocalVM)` and has `vm.firewall`; `RemoteVM` inherits `BaseVM` and is skipped. Intentionally does not skip `previously_paused` VMs (their dom0 timers also stopped during host sleep) and intentionally checks `any(rule.expire for rule in vm.firewall.rules)` rather than only already-expired rules, because still-valid temporary rules (rule B in the proof) also had their monotonic timers shifted by the sleep duration and must be re-armed by `save()`. Wrapping each VM in `try ... except Exception` matches `suspend_pre` and ensures one unparsable `firewall.xml` logs a warning without leaving all qubes paused.
- Side effects checked (no regressions):
  - VMs without `firewall.xml` load default `[Rule(action="accept")]` (`expire=None`), so `save()` is not called and no `firewall.xml` is created on disk. Loading all VMs' firewalls on first resume aligns with `marmarek`'s review remark on `#999` ("It's okay to simply always load firewall on domain load").
  - `git grep firewall-changed` on `origin/main` confirms `NetVMMixin.on_firewall_changed` is the sole handler (`if self.is_running() and self.netvm: self.netvm.reload_firewall_for_vm(self)`), so calling `save()` for halted or netvm-less VMs updates `firewall.xml` and timers without touching QubesDB.
  - Pre-existing `main`-only quirks (both resolved once `#999` merges, not regressions of this PR): (a) on `main`, `Firewall.save()` omits expired rules from `firewall.xml` and `qdb_entries()` without removing them from `self.rules` in memory, so dropping rule `0` writes `0001, 0002, ...` with no `0000`. Stock `main` already does this on every normal expiry (`plain-stock-labB/qdbwatch.log`); `qubes-core-agent-linux` (`qubesagent/firewall.py:126`) iterates `sorted(entries.items())` and handles it fine, whereas `qubes-mirage-firewall` (`dao.ml:39-57`) stops at the first missing index (`0000`) and fails closed to `drop` until rules renumber. (b) On `main` without `#999`, a VM whose expired rule had no pending timer keeps the expired `Rule` in `vm.firewall.rules` in memory, causing subsequent resumes to call `save()` again (idempotent), and a still-valid rule across repeated suspends adds another `call_later` without cancelling the old one. Both disappear automatically when `#999` merges.
  - Residual window: the short window while the just-resumed firewall qube reads the queued QubesDB update and applies it to `nftables` cannot be closed without reordering VM resume across Qubes and waiting for an acknowledgement from `qubes-firewall`. The PR body states this honestly.
- Unit test (`qubes/tests/api_internal.py`): adding `firewall=mock.Mock(rules=[])` to `create_mockvm()` avoids a `getattr` workaround in production code; `test_002_suspend_post_expire_firewall_rules` verifies `save()` runs once for `expiring_vm`, zero times for `plain_vm`, and strictly before `resume()`. Order-independent, `black` and `pylint` (10.00/10) clean.
- Other paths checked:
  - Individual VM `pause`/`unpause` (`qvm-pause`/`qvm-unpause`) and `suspend`/`resume` (`qvm-suspend`/`qvm-resume`): not affected. Dom0 stays awake, `CLOCK_MONOTONIC` advances normally, and `is_running()` stays `True` while a VM is paused or suspended, so the timer fires on time and updates QubesDB.
  - Backup restore (`qvm-backup-restore`): not affected. `qubesadmin/backup/core3.py:41-55` assigns `vm.firewall.rules = rules` via `admin.vm.firewall.Set` -> `Firewall.save()`, which drops already-expired rules and schedules timers for future ones.
  - `qvm-clone`: not affected. `qubesadmin/app.py:616` calls `dst_vm.firewall.save_rules(src_vm.firewall.rules)` -> `admin.vm.firewall.Set` -> `Firewall.save()`.
  - `qubesd` restart, dom0 reboot with future `expire=` rules, and `DispVM` `Firewall.clone()`: missed on `main`, not covered by this PR, already covered by our open PR `#999`.
  - Host `hibernate`, `hybrid-sleep`, `suspend-then-hibernate`, and `s2idle`: covered by this PR through `qubes-suspend.service` (`sleep.target` -> `internal.SuspendPost`).
  - Wall-clock steps (`qvm-sync-clock`, `date -s`, NTP/RTC jumps): missed by both this PR and `#999`, because `Firewall.save()` still relies on `loop.call_later()`. Explicitly disclosed in the PR body.

## 3. Overlap with QubesOS/qubes-core-admin#999

Not a duplicate. `#999` (`cbb0d313`) does not cover host suspend/resume.

- Checked `#999`'s diff via the GitHub API: it touches `qubes/app.py`, `qubes/firewall.py`, `qubes/vm/mix/net.py`, and `qubes/tests/firewall.py` to load firewalls on `domain-load` (`qubesd` restart), schedule timers on `Firewall.load()` and `Firewall.clone()`, cancel timers on deletion/close, and prune `self.rules` inside `_expire_rules()` / `save()`.
- `#999`'s `_schedule_expire()` still schedules expiry with `loop.call_later(delay, self._on_expire_timer)` using a wall-clock difference on `CLOCK_MONOTONIC`, and `#999` has no suspend or resume hook. The new unit test fails on `#999`'s head (`checks/build.log`, arm 4).
- Zero file overlap and safe in either merge order: because `d66a54e6` calls only the public `vm.firewall.save()` (unlike the original `EXP-U27` patch `eda02065`, which called `_expire_rules()` and would have silently broken after `#999`), it works cleanly on `main`, `v4.3.53`, and `#999`'s head (`checks/build.log` arm 5, `checks/real-save-check.log` `f1-on-999`).
- Keeping this as a separate PR is the right choice: `#999` is already mid-review with `marmarek`, and folding a `qubes/api/internal.py` hook into it would widen its scope unnecessarily.
- No other open or closed PR/issue duplicates this (checked `docs/submissions.md`, `JUDGE-QUEUE/`, and GitHub search across `qubes-core-admin` and `qubes-issues`).

## 4. Verification of three-arm evidence against raw logs

All claims in `EXP-U27-ver/SUMMARY.md`, the published proof `README.md` (`a66993cb`), and `JQ-EXP-U27-ver/st_01a27402/final/pr-body.md` match the cited raw logs. Nothing needs re-running.

- Independently recounted `arrivals.log` on `aws` and cross-checked `tick.log`, `events.log`, `fwlistwatch.log`, `qdbwatch.log`, `nftwatch.log`, `L0.log`, `pcap-check.txt`, `states-after-resume.txt`, `journal-qubesd-firewall.txt`, `package-swaps.txt`, `checks/build.log`, `checks/real-save-check.log`, `checks/cmp-rpm.txt`, and `checks/lint.log`:
  - Baseline (`baseline-stock-labA`, stock `4.3.53-1`, `internal.py` sha256 `397d6103...`): slept `237.6 s`, rule A had `192.1 s` left, `qvm-firewall list` dropped rule A at `resume +0.7 s`, QubesDB kept rule A until `resume +191.4 s` (PR table: `191 s`), `nftables` `resume +191.5 s`, rule B left QubesDB `132.8 s` after its end; recounted `1829` UDP / `366` TCP SYN after rule A's end (matches PR table).
  - Patched (`final-patched-labB`, `4.3.53-3.u27v` built from `v4.3.53` + `d66a54e6`, `internal.py` sha256 `841116f6...`, `checks/cmp-rpm.txt` confirms only `internal.py`, its test, man page, and `.pyc` differ): slept `247.9 s`, rule A had `201.3 s` left, QubesDB dropped rule A at `resume +0.9 s` (PR table: `0.9 s`), `nftables` `resume +29.6 s` (PR text: `30 s`), rule B stayed valid (`107` packets passed) and left QubesDB at `end +0.0 s`; recounted `17` UDP / `4` TCP SYN (`21` total, matches PR table and text); truncated `firewall.xml` on halted `e2e-u27v-bad` produced one warning and all running qubes resumed; `pcap-check.txt` `RECORDS AGREE`.
  - Reverted (`final-reverted-stock-labB`, signed stock `4.3.53-1` reinstalled, `rpm -K` `digests signatures OK`, `rpm -V` clean, `internal.py` sha256 `397d6103...`): slept `234.0 s`, rule A had `187.4 s` left, `qvm-firewall list` dropped rule A at `resume +0.6 s`, QubesDB kept rule A until `resume +187.1 s` (PR table: `187 s`), `nftables` `resume +217.0 s`, rule B left QubesDB `129.1 s` after its end; recounted `417` UDP / `83` TCP SYN (matches PR table; lower count than lab A matches the slower post-suspend send rate in `logs/send-rate.txt`); `pcap-check.txt` `RECORDS AGREE`.
- Minor log quirks observed (non-blocking, already disclosed in the proof README where relevant):
  - `runs/baseline-stock-labA/summary.txt` prints `(tcpdump there: 8199 packets in upstream.pcap)` from `analyze-f1.py`'s template even though `upstream.pcap` could not be copied out of lab A before removal (`README.md` and `pcap-check.txt` disclose this explicitly; `arrivals.log` has 8199 decoded packets matching `pcap-packets.txt`).
  - In `final-patched-labB` and `final-reverted-stock-labB`, `summary.txt` prints `tcpdump`'s final stderr count (`3499`, `4544`) while the copied `upstream.pcap` holds `3481` / `4453` packets (`pcap-check.txt` confirms `only in the pcap: 0; RECORDS AGREE`, and all extra `arrivals.log` packets are at the tail after the pcap was copied, long after the rules were removed).

## 5. PR text changes needed

No blocking change is required; `JQ-EXP-U27-ver/st_01a27402/final/pr-title.txt` (`api/internal: drop expired firewall rules on resume [sec:low]`) needs no change, and `JQ-EXP-U27-ver/st_01a27402/final/pr-body.md` is ready to post. Two small optional polish edits to `JQ-EXP-U27-ver/st_01a27402/final/pr-body.md` would improve precision (handling shorter sleeps where expiry passes after wake-up, and removing the internal `u27v` build suffix from the visible fold header):

1. Line 1 (precision for sleeps shorter than the remaining rule lifetime):

OLD:
```markdown
After a suspend, the firewall qube keeps a temporary rule ("Allow full access for N min" in Qube Settings) for the time it had left before sleeping, while `qvm-firewall list` already shows it as ended. Software in that qube, which controls only its own traffic, then reaches destinations the shown rules forbid, with default settings, although the [docs](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) say the firewall fully stops unintentional leaks. Low priority: the qube gets no extra open time, only later.
```

NEW:
```markdown
After a suspend, the firewall qube keeps a temporary rule ("Allow full access for N min" in Qube Settings) past its end for up to the time it had left before sleeping, while `qvm-firewall list` already shows it as ended. Software in that qube, which controls only its own traffic, then reaches destinations the shown rules forbid, with default settings, although the [docs](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) say the firewall fully stops unintentional leaks. Low priority: the qube gets no extra open time, only later.
```

2. Line 146 (drop internal lane build suffix `u27v` from the visible `<summary>` header; verbatim log lines inside the folds can stay untouched):

OLD:
```markdown
<details><summary>v4.3.53 plus this commit (4.3.53-3.u27v), lab B</summary>
```

NEW:
```markdown
<details><summary>v4.3.53 plus this commit, lab B</summary>
```
