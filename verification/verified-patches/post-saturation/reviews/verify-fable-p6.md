# Hostile review of Lane P6 — 8 findings, 13 patches

| | |
|---|---|
| Reviewer | `anthropic/claude-fable-5-2`, adversarial verifier (run `verify-fable-p6`) |
| Date | 2026-12-05 |
| Reviewed | `/srv/qubes-lab/runs/post-sat-20261204/p6-qubesd-net-stack/` — `report.md`, the 13 patches in `patches/` (all 13 match `patches/SHA256SUMS.txt`), the 3 test files in `tests/` |
| My files | Everything I wrote is under `/srv/qubes-lab/runs/post-sat-20261204/verify-fable-p6/` (called `$W` below) |
| Not touched | `/srv/qubes-lab/tracker` and the P6 directory were only read. `/srv/qubes-lab/repos`, the live dom0 and every other run directory were not used at all. |

## 1. Result in six lines

1. **None of the 8 findings meets the QSB bar.** Nothing from this lane belongs in `advisories/01-in-qubes-threat-model-qsb/`.
2. **Two findings are wrong and their patches must be dropped.** P6-1 is intended behaviour that the upstream maintainer already rejected. P6-8 "fixes" units that work and breaks them.
3. **Three findings are not new.** P6-2 is the tracker's already-published "preloaded disposables keep the old firewall" item. P6-4 is the tracker's already-patched "IPv6-disabled rules are never loaded" item. Half of the P6-5 patch is a change the tracker withdrew earlier because it can leak DNS.
4. **No patch can be taken as it is.** 3 of the 13 patches should be dropped (`p6-01` main and r4.3, `p6-08`). The other 10 need changes.
5. **Two P6 patches add a leak or a break that upstream does not have** (shown in network namespaces, not on live Qubes): `p6-05` sends DNS to the ISP resolver when a NetworkManager WireGuard tunnel drops; `p6-04` breaks IPv6 inside a qube's own VPN tunnel and makes the IPv6 kill-switch line of 5 forum guides fail.
6. I wrote and tested fixups for `p6-02`, `p6-03` (main), `p6-04`, `p6-05` and `p6-07`. They are in `$W/fixes/` and are proposals, not lane patches.

## 2. Evidence tiers used in this review

These are different kinds of observation. I keep them apart everywhere below.

| Tier | What it means here |
|---|---|
| **Live Qubes** | **Not used.** No command was run in the lab's dom0 or in any Qubes VM for this review. |
| **Netns** | Real kernel packet tests in network namespaces on the AWS host: kernel `7.0.0-1018-aws`, `nftables v1.0.9`, `conntrack v1.4.8`, with the real scripts and rule files from the tree under test. This is not a Qubes kernel (6.12 / 6.18) and not a Qubes VM. NetworkManager and WireGuard were not run; interfaces are veth pairs. |
| **Real binary** | The real `systemd-socket-proxyd` (systemd 255) started with the exact `ExecStart=` line of a unit. |
| **Simulation** | The real `QubesVM.start()`, `kill()`, `shutdown()`, `cancel_start()` and libvirt event handlers, driven with a fake libvirt domain and fake storage. |
| **Unit** | Admin API handlers and `DispVM` methods called in-process with the upstream test fixtures; onion-grater sessions against a fake Tor. |
| **Source** | Reading code. Never presented as a test. |

## 3. Verdict table

| ID | Finding | Patch | Folder and severity | One-sentence reason |
|---|---|---|---|---|
| **P6-1** `devices_denied` "bypass" | **REFUTED** | **Drop** `p6-01` (main and r4.3) | None. Do not publish as a vulnerability. | The upstream maintainer answered the same report with "This is very much intentional"; the patch breaks `qvm-device attach --persistent` and still lets the same caller use `Assign`. |
| **P6-2** preloaded disposables keep old firewall or tags | **CONFIRMED**, but a duplicate | **NEEDS_PATCH_FIX** | `02-outside-threat-model-worth-fixing`, MEDIUM (where it already is). **Not QSB.** | Real (already shown live in the tracker), but it needs a dom0 change, hits at most 1 or 2 disposables and then heals; the patch discards healthy preloads in one tag setup and adds a pylint warning. |
| **P6-3** `start()` cancellation, double `Remove`, `ImportEnd` | main: **CONFIRMED** as a reliability bug (simulation). r4.3 `start()` part: **REFUTED** (unreachable). | **NEEDS_PATCH_FIX** | `02`, LOW, "no security impact demonstrated". **Not QSB.** | On the development branch a qube killed early in its start stays "Transient"; on 4.3 nothing can cancel a start; the patch leaves a hang and adds a new bad state in one window. |
| **P6-4** IPv6-disabled rules never loaded | **CONFIRMED** fact, impact **DOWNGRADED**, duplicate | **NEEDS_PATCH_FIX** | `02`, LOW hardening (already there). **Not QSB.** | The check is dead, but IPv6 forwarding is off anyway; the one-line patch drops the two hunks the tracker patch already had and breaks things users rely on. |
| **P6-5** stale DNS redirect, NetworkManager hook | conntrack part: **CONFIRMED** but **DOWNGRADED**. Hook part: **REFUTED** as a fix (it is a regression). | **NEEDS_PATCH_FIX** | `02`, LOW. **Not QSB.** | Only a client that keeps one socket (or one TCP/53 stream) is affected; the hook change makes DNS go to the ISP resolver when a tunnel drops. |
| **P6-6** onion-grater hardening | **CONFIRMED** as hardening, impact **DOWNGRADED** | **NEEDS_PATCH_FIX** | `02` (Whonix), LOW, "no security impact demonstrated". **Not QSB.** | No cross-workstation leak was demonstrated; the patch silently depends on a tracker patch that is not upstream. |
| **P6-7** whonix-firewall hardening | **CONFIRMED** as hardening | **NEEDS_PATCH_FIX** | `02` (Whonix), LOW. **Not QSB.** | Works in my packet test, but the patch makes 2 assertions of upstream's own test suite fail. |
| **P6-8** IPv6 brackets in Tor proxy units | **REFUTED** | **Drop** `p6-08` | None. | The existing form works with the real `systemd-socket-proxyd`; the "fixed" form fails with "Name or service not known". |

## 4. Do P6-2 and P6-5 meet the strict QSB bar?

The question was asked with the fact that preloading is on by default (`preload-dispvm-max=1`, `preload-dispvm-threshold=1500`), and in comparison with `#11318` and `#11321`.

### P6-2: No. Keep it in `02`, MEDIUM.

- It is the same bug as the tracker's XSW-06, already published in `advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md` with a live trace (Trace 09) and a patch (`patches/qubes-core-admin.patch`, part 2 of 4). The second hostile pass (Claude Fable 5.2: LOW, Gemini 4 Carbon: MEDIUM) moved it out of the QSB folder.
- The three reasons given then still hold, and I confirmed each from the code: it needs **a settings change in dom0** on the disposable template; it affects **only the disposables that were already preloaded** (1 by default, 2 on machines with 32 GB or more); after those are used, new preloads get the new rules; **a qube cannot trigger it**.
- "On by default" removes only the "the user must opt in" caveat. I verified the default from source, not on the live dom0: the installer (`qubes-anaconda-addon` 4.3.4, `utils.py:185`, `gui/spokes/qubes_os.py:489,623`) offers and pre-selects "Preload disposable qubes" when the machine has about 15 GB of RAM or more, and the Salt state `qvm/disposable-preload.sls` then sets `preload-dispvm-max` to 1 (2 from 32 GB) and the threshold to at least 1500. Systems upgraded from 4.2 do not get it automatically. **[Retracted by the reviewer on 6 December 2026:** this last sentence is wrong. `qubes-dist-upgrade` turns preloading on at stage 5 on machines with at least 15000 MiB, without asking (read from the script, not run). See [the P6-2 placement review](fable-5-2-p6-2-preload-placement-review.md), section 5.**]**
- Compared with `#11318` (a named disposable loses its inherited firewall after every qubesd restart or reboot): that one needs no admin action, affects every named disposable of a restricted template, and does not heal. P6-2 is bounded and self-healing.
- Suggested text change for the existing advisory: say that preloading is on by default on fresh 4.3 installs with enough memory (and confirm that sentence on the live dom0 with `qvm-features dom0 preload-dispvm-max` before publishing it).

### P6-5: No. `02`, LOW.

- **Conntrack part.** The redirect really stays on the old resolver, but only for a flow that keeps the same source port (or an already open TCP/53 stream). In my forwarded test the old flow kept going to the old resolver; a query from a fresh socket (what a normal stub resolver does) goes to the new resolver without any patch. P6's own test also sends the second query "on SAME UDP socket". No default Qubes component was shown to keep one DNS socket.
- No packet was shown crossing a boundary that the user's configuration promised to block. The report's example ("keeps leaking to the clearnet ISP DNS after a VPN connects") was not demonstrated. With a full-tunnel VPN the old flow should be routed into the tunnel like everything else (reasoning from the routing, not tested).
- Compared with `#11321`: there the dom0 firewall, a documented control with code that is meant to evict flows, fails to evict some of them after the user tightens a rule. Qubes makes no such promise for the DNS redirect.
- **Hook part.** It is not a fix at all. It creates the DNS leak described in section 6 (P6-5, test T3).

Context for both answers: upstream currently labels `#11318` and `#11321` themselves as ordinary bugs (`P: default`, `needs diagnosis`), with no security handling. Narrower variants of them will not clear the bar "demonstrate an actual security vulnerability".

## 5. Checks that apply to all patches

| Check | Result | Log |
|---|---|---|
| Patch checksums | 13 of 13 match `SHA256SUMS.txt`. The checksum printed in `report.md` for `p6-06` is mistyped (65 characters). | — |
| `git am --whitespace=error` on fresh upstream clones, after the verified patches for the same repository | 33 of 33 apply: the 20 verified patches for these 5 repositories, then the 13 P6 patches. The other 213 files in `tracker/patches/verified/` belong to repositories P6 does not touch and were not re-applied. | `$W/stack.log` |
| Same 13 patches on plain upstream (no verified patches) | 12 apply. `p6-07` does not (it needs `s8-whonix-kicksecure/whonix-firewall.patch`). `p6-06` applies but then fails at run time (see P6-6). | `$W/logs/apply-plain.txt` |
| `black -l80 --check` | Clean on all touched `qubes-core-admin` files. | `$W/lint_core_admin.sh` |
| `pylint` with upstream's own `.pylintrc` | Plain upstream: clean. **`p6-02` adds `R0911 Too many return statements` in `qubes/vm/dispvm.py`** (8/6 on main, 7/6 on r4.3). P6 only ran `pylint --errors-only`, which cannot see this. | `$W/logs/pylint-*.txt` |
| `shellcheck`, `bash -n`, `sh -n` | No new findings. | `$W/logs/sc-*.txt` |
| Upstream unit tests, `qubes-core-admin`, 18 modules per branch | Identical results before and after P6 on both branches. The only failure, `test_notes_set`, also fails before P6 (the test host lacks `libqubes-pure.so.0`). | `$W/logs/units/` |
| Upstream `qubesagent.test_firewall` | 25 of 25 before and after P6, both branches. | — |
| P6's own tests, re-run in my clones | `test_p6_qubes_core_admin.py`: 10 tests, fail before (7 failures, 4 errors), pass after, on main and r4.3. `test_p6_whonix_stack.py`: 11 tests, fail before, pass after. | `$W/logs/p6-own-tests.txt` |
| P6's own netns script | Not run as written, because it writes temporary files into the P6 directory. I wrote stricter tests instead (`$W/tests/net_p6_*.sh`). | — |

Bases used: `qubes-core-admin` main `afb19463` (version 4.4.1, the development branch) and release4.3 `16d5a733` (4.3.53); `qubes-core-agent-linux` main `573c5c05` and release4.3 `e1cf5585`; `qubes-core-admin-client` main `5b0fa85` and release4.3 `57a4b6c`; `onion-grater` `347c8f0`; `whonix-firewall` `919cbd6`; `anon-ws-disable-stacked-tor` `37207d1`.

Tree names in the logs: `pure` = plain upstream, `base` = upstream plus verified patches, `p6` = base plus P6, `fix` = p6 plus my fixups.

## 6. Item by item

### P6-1 — "`devices_denied` bypass through the attach mode": REFUTED, drop the patch

**What the report says.** A caller of `admin.vm.device.<class>.Attach` can send `mode='required'` (or `auto-attach`) and the check of the qube's deny list is skipped.

**What is true.** The code does that. It is on purpose.

- This is point 2 of `QubesOS/qubes-issues#11323`, filed on 2026-12-02 and closed the same day as "not applicable". The maintainer's answer: *"This is very much intentional. `devices_denied` is supposed to protect against accidental manual attach to a wrong qube (miss-click in the UI). [...] In short: stuff works as intended."* The tracker already records this in `patches/WITHDRAWN.md`.
- The stock client says the same. When you assign a denied device it prints: "Warning: The assigned device is on the denied list. Auto-attach will work, but make sure that the assignment is correct." (`qubesadmin/tools/qvm_device.py:357`).
- The report presents P6-1 as new and ranks it third. It is not new.

**What the patch does (unit tier, `$W/logs/edge-*.log`, `$W/logs/e2e-*.log`).**

| Call | upstream | with `p6-01` |
|---|---|---|
| `Attach`, `mode='manual'`, device on the deny list | `PermissionDenied` | `PermissionDenied` (same) |
| `Attach`, `mode='required'`, device on the deny list | attached | `ProtocolError: Only 'manual' mode is allowed for device attach` |
| `Attach`, `mode='required'`, **no deny list at all** | attached | **the same `ProtocolError`** |
| `Assign`, `mode='auto-attach'`, device on the deny list | assigned | **assigned (unchanged)** |
| Stock client: `qvm-device <class> attach --persistent VM BACKEND:PORT`, r4.3 | attached now and assigned | exit 0, **not attached now**, only assigned (the server drops the connection and the client hides the error) |
| Same command, main | attached now and assigned | **the tool dies with `ProtocolError`**, nothing attached, nothing assigned |

- The stock client sends `mode='required'` to `Attach` for `--persistent` and `--required` (`qvm_device.py:227`). The client's own tests pin this: `qubesadmin/tests/devices.py::test_022_attach_required` and `test_023_attach_required_options`, on both branches. So the patch breaks a documented command for everyone, deny list or not.
- The patch does not close what it calls a bypass. A caller who may call `Attach` can call `Assign` with `auto-attach`, and the device is attached at the next start or re-plug without any deny-list check. That path is unchanged.
- `ProtocolError` is the wrong error class in any case. It means "the client is broken". Here the client is the shipped one.
- `qvm-usb attach`, `qvm-block attach` without `--persistent`, and the Devices tray widget (`qui/devices/backend.py:334-341`, default mode) send `mode='manual'` and are not affected.

**Verdict.** Finding REFUTED. Drop both `p6-01` patches. There is no diff that rescues this. If someone still wants the deny list to cover non-manual `Attach` calls, that is a design question for an ordinary upstream issue, not a security fix.

---

### P6-2 — preloaded disposables keep the old firewall or tags: CONFIRMED (duplicate), patch needs fixing

**What is true (unit tier).** On plain upstream, main and r4.3, after the disposable template's firewall is set to `drop`, `request_preload()` still hands out the preloaded `disp42` with `action=accept` (`$W/logs/edge-main-pure.log`, `edge-r43-pure.log`). The tracker has the live version of this (Trace 09). Placement and the QSB answer are in section 4.

**Why it is not new.** Same bug, same function (`DispVM.is_preload_outdated()`), as the published XSW-06 item. The tracker's patch already compares firewall and tags. What `p6-02` adds is the event handlers, so stale preloads are replaced when the template changes and not only when one is requested. That part is a real improvement.

**Results (unit tier, `$W/logs/edge-*.log`).**

| Check | upstream | with `p6-02` | with my fixup |
|---|---|---|---|
| Template set to `drop`, then `request_preload()` | stale preload handed out | preload discarded, nothing stale is handed out | same as `p6-02` |
| 200 `firewall-changed` events in a row | — | 1 cleanup, 1 refill. No storm, no loop. | same |
| Template firewall changes while a preload is being handed out | — | that disposable is cleaned up; from the code, upstream already treats property changes the same way | same |
| Comment-only or re-ordered firewall rules | — | treated as outdated (harmless, one needless refresh) | same |
| **Fresh preload, dom0 has `tag-created-vm-with=corp`, template lacks the `corp` tag** | not outdated | **3 of 3 brand-new preloads judged outdated and discarded** (`{'tags': ['corp']}`) | 0 of 3 |

**Answers to the questions asked.**

- *Race with `request_preload()`*: none found. The handler and `request_preload()` are both synchronous, and an outdated preload is taken off the list in the same call that detects it. `delay=30` only delays the refill.
- *Infinite loop*: none. Creating a preload fires tag and firewall events on the new disposable, not on the template, so the handler is not re-entered.
- *But*: in the tag setup of the last table row the comparison is simply wrong. A disposable can correctly have tags its template does not have (the `created-by-*` handling adds them). There, every preload is thrown away when requested and preloading silently stops working for that template. From reading it (not tested), the tracker's older patch has a milder form of the same flaw: it ignores only the `created-by-`, `guivm-` and `audiovm-` prefixes.

**Patch problems.**

1. False "outdated" result described above.
2. New pylint `R0911` on both branches.
3. The report's example "or having an `expire=` rule expire" is not a case of this bug: the clone carries the same expiry time.
4. The workaround text ("toggling `preload-dispvm-max` to `0` and back") is vague. The tracker's `WORKAROUNDS.md` section 10 has the live-verified sequence (the dom0-wide setting, wait until the list is empty, restore) and notes that the per-template variant did not work.

**Exact fix.** `$W/fixes/fixup-p6-02-main-preload-tags.patch` and `fixup-p6-02-r43-preload-tags.patch` (same change on both branches). It remembers the template's tags at the moment the disposable copied them and compares the template with that snapshot, and it folds the new early returns so pylint stays clean. Core of it:

```diff
+            self._template_tags = frozenset(template.tags)   # where the tags are copied
 ...
-        if set(self.tags) != set(appvm.tags):
-            differed["tags"] = sorted(
-                set(self.tags).symmetric_difference(appvm.tags)
-            )
+        elif self._template_tags is not None and self._template_tags != set(
+            appvm.tags
+        ):
+            differed["tags"] = sorted(self._template_tags ^ set(appvm.tags))
```

Tested (unit tier only): P6's own 10 tests still pass on both branches; the 18 upstream unit modules give the same results as with P6; `black` and `pylint` clean. Not tested live.

**Recommendation.** Do not publish P6-2 as a new finding. Merge the event handlers of `p6-02` and this fixup into the one existing preload patch, so the tracker has a single patch for XSW-06.

---

### P6-3 — cancelled `start()`, double `Remove`, `ImportEnd`: partly confirmed, patch needs fixing

The patch bundles three separate things. I judge them one by one.

#### 3a. `CancelledError` in `QubesVM.start()`

**Main branch (4.4.1, development): CONFIRMED as a reliability bug. Simulation tier.** `cancel_start()` exists only on main (commit `9bb1f6d8`, 2026-08-21). There, `kill()`, `shutdown()` and the "domain stopped" handler cancel a running start.

**release4.3 (4.3.53, what users run): REFUTED as reachable.** There is no `cancel_start()`. With the real code, `kill()` during a start raises `QubesVMNotStartedError` and the start keeps running (`$W/logs/r43start-r43-pure.log`). I listed every `.cancel()` in the tree: only `admin.Events` and `admin.vm.Stats` handlers are cancellable, the other calls cancel helper tasks, and qubesd's shutdown path does not cancel tasks. So nothing delivers a `CancelledError` to `start()` on 4.3. P6's r4.3 tests pass only because the test itself cancels the task.

**Results on main (simulation, `$W/logs/sim-main-pure.log`, `sim-main-p6.log`, `sim-main-fix.log`).**

| Scenario | upstream main | with `p6-03` | with my fixup |
|---|---|---|---|
| A. `kill` while storage is starting | Qube stays "Transient". The next start returns success **without creating a domain**. | "Halted"; the next start works | same as `p6-03` |
| G. The NetVM's start is cancelled while a dependent qube waits for it | The dependent qube stays "Transient" | "Halted"; retry works | same |
| D1. An ordinary `QubesException` after the domain exists (for example from qubesdb) | Domain left running, state "Transient". The clean-up `kill()` cancels its own start task and aborts. | Domain destroyed, "Halted" | same |
| C. `kill` while qubesdb is starting; D2. `QubesVMError`; E. domain dies | Correct | Correct | Correct |
| B1. `kill` handled right after the domain was created | Domain destroyed, but **`kill()` never returns**; `InvalidStateError` in the libvirt event callback | **Still never returns.** New: storage is stopped while the domain is still alive. | Returns; the domain is destroyed first, storage is stopped after |
| B2. As B1, and storage refuses to stop while in use (as LVM does) | as B1 | **`kill()` fails with `StoragePoolException`, the domain is NOT destroyed, and qubesd reports "Halted"** | Correct |
| B3. `shutdown` in the same window | "Halting", paused domain left | Reports success and "Halted" **with the domain still alive** | Domain destroyed, "Halted" |
| B4. Start again after B1 | A second domain is created, then the start fails with a left-over `CancelledError`; "Transient" | Same, but "Halted" with a live domain | Start works |
| F. qubesd exits with a start pending | one asyncio warning | **New:** `RuntimeError: no running event loop` and a never-awaited `notify_failed_startup` | as upstream |

So `p6-03` really fixes A, G and D1 on main. D1 is the best catch in the patch and the report barely mentions it.

How reachable B1 to B4 are: I forced the order "the cancel is handled before the libvirt STARTED event". On a real system that event normally arrives within one or two event-loop turns after `createWithFlags()` returns, so the window is narrow. I did not reproduce it against real libvirt. It still matters for the patch, because in that window `p6-03` turns a hang into a wrong state.

**Claims in the report that do not hold.**

- "Leaks the qmemman reservation": not reproduced. On plain upstream the client object is released right after the cancel even without `close()` (scenario A2). For the real client that closes its socket (source reasoning).
- "Strands spawned Xen domains" by cancellation: in scenario C upstream destroys the domain and ends in "Halted". The stranded domain appears in D1, which is a different bug (no cancellation involved).
- "On both `main` and `release4.3`": false for r4.3, see above.
- The `cancel_start()` guard "`startup_task is current_task()`" never triggers on the clean-up path, because the clean-up `kill()` runs in its own task. What actually fixes D1 is setting `startup_task = None` before that `kill()`.

**Answers to the questions asked.**

- *Deadlock*: `p6-03` introduces none. The hang in B1 exists upstream and stays.
- *Double clean-up*: storage is stopped once in every scenario. The new problem is the order in B1 to B3: storage is stopped under a live domain.
- *`GeneratorExit`*: catching `BaseException` is the cause of the new noise in F, and it also intercepts `KeyboardInterrupt` and `SystemExit`. Catch `(Exception, asyncio.CancelledError)` instead.
- Also: `domain-start-failed` is fired with an empty reason (`''`) on cancel, and `startup_task = None` is repeated in seven places and missing in the `libvirtError` branch.

#### 3b. Second `admin.vm.Remove` gets `KeyError`: CONFIRMED, cosmetic

The second caller gets an obscure error instead of "qube not found". Nothing else happens. The hunk is fine.

#### 3c. `ImportEnd` on a running qube: CONFIRMED only for the old `file` pool (source tier)

The report says "`file` / `file-reflink` pools". For `file-reflink` that is wrong: its `start()` removes unfinished import images. LVM and ZFS refuse to start a qube with an import in progress. Only the legacy `file` driver is affected, and the result is a failed or lost import for an admin who starts a qube during an import. The hunk is fine as robustness.

**Exact fix.**

- main: `$W/fixes/fixup-p6-03-main-start-cancel.patch`. It catches `(Exception, asyncio.CancelledError)`; if the domain already exists when the spawn step is cancelled it destroys the domain and lets the normal "stopped" handling stop storage; it gives the cancel a reason text ("startup cancelled"); and it stops a cancelled waiter from poisoning the next start. Result: the 11 kill, cancel and failure scenarios end in a correct state and scenario F is back to upstream's behaviour (table above); P6's own 10 tests pass; the 18 upstream unit modules are unchanged; `black` and `pylint` clean. **Simulation only. It needs a run on a real main-based system before anyone calls it tested.**
- r4.3: remove the four `qubes/vm/qubesvm.py` hunks from `p6-03-...-r43.patch` and the three start-cancel tests for that branch. Keep the `admin.py` and `internal.py` hunks.
- Split the patch into three commits (start clean-up, `Remove`, `ImportEnd`). The report calls it "single-concern"; it is not.

**Placement.** `02`, LOW, "no security impact demonstrated". Better still: file 3a as an ordinary bug against the main branch. It is not a security report.

---

### P6-4 — the IPv6-disabled rule file is never loaded: fact CONFIRMED, impact DOWNGRADED, patch needs fixing

**What is true.** `network/qubes-iptables` compares with `ip6tables`, a name that stopped being used in commit `28b95535` (2023-02-04). So a qube without IPv6 loads the normal IPv6 rules.

**Why it is not new.** The tracker patch `patches/qubes-core-agent-linux-firewall-leaks.patch` (part 2 of 2, "qubes-iptables: load the IPv6-disabled rules when IPv6 is off") fixes the same line, and the advisory `02-.../05-LOW-qubes-firewall-stop-and-restart-ip-leak.md` describes it. That patch has three hunks. `p6-04` has only the first.

**How much it matters (netns tier, `$W/logs/net-*.log`, test T1).** With upstream rules, a neighbour on the qube's uplink gets ping replies from the qube's link-local address, and a Router Advertisement from that neighbour gives the qube a global IPv6 address and a default route. That is all I could show.

- The report's headline risk, "`chain forward` with `policy accept`", is misleading. `vm-systemd/network-proxy-setup.sh` turns IPv6 forwarding on only when `/qubes-netvm-gateway6` exists, and in the test it was `0`. Nothing is forwarded.
- A downstream qube cannot use this: its packets are already dropped by the anti-spoofing rules (tested: no answer).
- For an ordinary qube the only uplink neighbour is its own NetVM, which already carries all of its traffic.
- No leak of a downstream qube's traffic was demonstrated. The report's "elevated on `sys-net` and VPN ProxyVMs" has no test behind it.

**What `p6-04` breaks (netns tier, `$W/logs/net-*.log` and `$W/logs/net04b.log`).**

| Check | upstream | with `p6-04` | + fixup 04 | + optional 04b |
|---|---|---|---|---|
| Uplink neighbour pings the qube | answered | no answer | no answer | no answer |
| Router Advertisement from the uplink | address and default route taken | ignored | ignored | ignored |
| `nft add rule ip6 qubes custom-forward oifname eth0 counter drop` (the IPv6 kill-switch line of forum guides 19141, 23694, 23804, 25107, 39005) | exit 0 | **exit 1, "No such file or directory"** | exit 0 | exit 0 |
| A user script with `set -e` that has an `ip6` line before the IPv4 kill-switch line (my own example, not from a guide) | 1 IPv4 rule installed | **0 installed** | 1 | 1 |
| The qube's own IPv6 through a layer-3 tunnel it runs itself: ping and TCP | works | **broken** | broken | works |
| Tunnel peer pings the qube / connects to a TCP port in the qube | answered / blocked | blocked / blocked | blocked / blocked | blocked / blocked |

- In the five guides the IPv4 line comes first and there is no `set -e`, so their IPv4 kill switch is still installed; they get one error line. The "0 installed" row is a script I wrote to show the risk for stricter scripts.
- The tunnel row is the important one. A qube that runs its own WireGuard or OpenVPN client with IPv6 inside the tunnel, while the Qubes IPv6 feature is off (the default), works today and stops working with `p6-04`. By the same rules `sys-net` would lose its own IPv6 on the LAN (from reading the rules; not tested with NetworkManager). The tracker patch's own description says this restores what Qubes 4.1 did, but it changes what 4.2 and 4.3 have done for three years. That is a maintainer decision, and not one for a stable branch without a release note.
- `p6-04` also never removes the `qbs-filter` table when the normal IPv6 rules are loaded later.

**Exact fix.** Put back the two hunks the tracker patch already had (`$W/fixes/fixup-p6-04-main-keep-custom-chains.patch`, same for r4.3):

```diff
--- a/network/qubes-ipv6-disabled.nft
+++ b/network/qubes-ipv6-disabled.nft
@@ -11,3 +11,10 @@ table ip6 qbs-filter {
       counter
    }
 }
+
+# Keep the chains reserved for end-users (see qubes-ipv6.nft), so that
+# scripts adding rules to them still work when IPv6 is disabled.
+table ip6 qubes {
+   chain custom-input {}
+   chain custom-forward {}
+}
--- a/network/qubes-ipv6.nft
+++ b/network/qubes-ipv6.nft
@@ -1,4 +1,7 @@
 #!/usr/sbin/nft -f
+# Remove the rules loaded while IPv6 was disabled (qubes-ipv6-disabled.nft)
+table ip6 qbs-filter {}
+delete table ip6 qbs-filter
 table ip6 qubes {
```

Optional, and a maintainer decision (`$W/fixes/fixup-p6-04b-*-OPTIONAL-accept-replies.patch`): add `ct state established,related accept` to the `input` chain of `qubes-ipv6-disabled.nft`. In my test this keeps the qube's own tunnel IPv6 working while pings, Router Advertisements and unsolicited connections stay blocked. It does not help interfaces that need neighbour discovery (bridges, tap devices).

**Recommendation.** Do not ship `p6-04`. Keep the tracker's existing three-hunk patch as the fix and add the tunnel regression to its "known problems" list.

---

### P6-5 — stale DNS redirect and the NetworkManager hook: downgraded, patch needs fixing

The patch has two unrelated halves.

#### 5a. Flush old DNS flows after the redirect changes: CONFIRMED but narrow

**Netns tier, test T2 (`$W/logs/net-main-pure.log`, `net-main-p6.log`).** My test forwards the flow through a NetVM namespace with the real `qubes-ipv4.nft`, the real anti-spoofing rules and the real `qubes-accel` flowtable (the entry shows `[OFFLOAD]`). P6's own test used resolver addresses local to the NetVM.

| Check | upstream | with `p6-05` |
|---|---|---|
| Same-socket client, 2 queries after the resolver changed | both answered by the **old** resolver | both answered by the new one; old resolver saw 0 |
| Open TCP/53 stream across the change | keeps talking to the old resolver | reset |
| Established flow after the rules became `drop` (no resolver) | still answered | no answer |
| Exit status: resolver unchanged / changed / `nft` fails | 100 / 0 / 1 | 100 / 0 / 1 (same) |
| Output when `nft` fails | 1 line from `nft` | **14-line Python traceback** |
| No `conntrack` program in `PATH` | — | exit 0, silent |

**Answers to the questions asked.**

- *`nft -f -` instead of `nft -- <text>`*: both are one atomic transaction and produced the same rules. No behaviour change.
- *Exit codes*: unchanged, so `qubes-nmhook`'s "100 means nothing changed" logic still works. Only the traceback is new.
- *`conntrack -D` exits 1 when nothing matched*: handled, the patch uses `check=False`. A missing binary is handled too. The package is already a dependency (`rpm_spec/core-agent.spec.in:315`, `debian/control:154`).
- *IPv6 DNS*: untouched. The script and the Qubes DNS addresses are IPv4-only, before and after.
- *Custom `/qubes-netvm-*-dns` values*: the flush uses the same list the rules are built from (source tier; my fake qubesdb returned the default addresses).
- *Limit*: the flush worked at once on kernel 7.0 with an offloaded flow. Not checked on a Qubes kernel.

Why the impact is small: see section 4. Only a client that reuses one socket, or an open TCP stream, is affected.

#### 5b. Run the DNS script on NetworkManager `down`, `reapply`, `dns-change`: REFUTED as a fix. It is a regression.

The tracker withdrew this exact change before. `advisories/02-.../05-LOW-qubes-firewall-stop-and-restart-ip-leak.md` says about it: "when a NetworkManager WireGuard tunnel drops, DNS forwarding is pointed back at the normal upstream resolvers. Combined with a dom0 firewall that still allows DNS, that can create a DNS leak the unpatched code did not have. This is reasoning from source and was not replayed."

I replayed it. **Netns tier, test T3.** A VPN qube sits behind a firewall qube. The firewall qube's rules for it are generated by the tree's own `qubesagent/firewall.py` from what the Settings window writes for "Limit outgoing connections to 203.0.113.9": allow that address, allow DNS, allow ICMP, drop the rest. The tunnel comes up, then goes away, and the tree's `qubes-nmhook` is called with the event name, as the NetworkManager dispatcher would do. NetworkManager and WireGuard themselves were not run.

| Event when the tunnel drops | upstream | with `p6-05` |
|---|---|---|
| `down` (the event the P6 report names for a WireGuard tunnel going away) | DNS redirect still points at the VPN's resolver; the app gets **no answer**; ISP resolver received **0** queries | redirect switched to the uplink; the app is answered by the **ISP resolver**; it received **1** query (`secret-while-down`) |
| `dns-change` | no answer, 0 queries | ISP resolver, 1 query |
| `vpn-down` (VPN plugins such as OpenVPN) | ISP resolver, 1 query | same |

The last row shows that upstream already behaves this way for `vpn-down`. That is a design question about upstream. It is no reason to extend the same behaviour to WireGuard under the name of a leak fix.

**Exact fix** (`$W/fixes/fixup-p6-05-main-no-nmhook-quiet-nft.patch`, same for r4.3): drop the hook hunk and exit with `nft`'s own status.

```diff
--- a/network/qubes-nmhook
+++ b/network/qubes-nmhook
-if [ "$2" = "up" ] || [ "$2" = "down" ] || [ "$2" = "vpn-up" ] || [ "$2" = "vpn-down" ] || [ "$2" = "dhcp4-change" ] || [ "$2" = "reapply" ] || [ "$2" = "dns-change" ]; then
+if [ "$2" = "up" ] || [ "$2" = "vpn-up" ] || [ "$2" = "vpn-down" ] || [ "$2" = "dhcp4-change" ]; then
--- a/network/qubes-setup-dnat-to-ns
+++ b/network/qubes-setup-dnat-to-ns
-    subprocess.run(
+    nft = subprocess.run(
         ["nft", "-f", "-"],
         input="\n".join(preamble + rules) + "\n",
         text=True,
-        check=True,
+        check=False,
     )
+    if nft.returncode != 0:
+        # nft already printed the reason; keep its exit status, as execvp did
+        sys.exit(nft.returncode)
```

With the fixup (`$W/logs/net-main-fix0405.log`, r4.3 identical): the flush still works, an `nft` failure prints one line, and `down` and `dns-change` give "no answer, 0 queries" again.

**Placement.** 5a: `02`, LOW, with the sentence "only flows that keep one socket; no leak across a boundary demonstrated on Qubes". 5b: do not publish, do not ship.

---

### P6-6 — onion-grater hardening: CONFIRMED as hardening, impact DOWNGRADED, patch needs fixing

**Unit tier, fake Tor (`$W/logs/og-*.log`). No real Tor was run; none is installed on the test host.**

| Input | upstream | with `p6-06` |
|---|---|---|
| `ADD_ONION ...` with a NUL byte before the appended `Flags=DiscardPK` (wahay and bitcoind example profiles) | forwarded to Tor with the NUL inside | `510 Command filtered` |
| Vertical tab or form feed as separator | forwarded | filtered. Tab and a bare line feed still work. |
| Non-ASCII byte | the client's own session crashes (`UnicodeDecodeError`) | `510`, and the session goes on |
| tor-browser-mode with the exact rule `circuit-status` | no variant leaks | no variant leaks |
| tor-browser-mode with a loose rule I wrote for the test | upper case, trailing space and multi-key forms return another client's circuit line | none leak |
| `SETCONF` with glued assignments, or a trailing space | accepted | filtered |
| `confs: {}` | adds a `GETCONF` rule `()` | no rule |

**Why the impact is small.**

- NUL: if Tor cuts the line at the NUL (source tier, not run), the client gets back the private key of the onion service **it just created itself**. No other workstation's data.
- tor-browser-mode: **no shipped profile uses `tor-browser-mode`** (grep of the repository). The leak needs a loose rule that someone wrote by hand. As far as I know a real Tor matches `GETINFO` keys case-sensitively and would refuse the upper-case form; I could not test that here.
- Every `40_*.yml` profile is an example under `/usr/share/doc/`. A user has to switch one on.
- The part with real privacy meaning is `own-onions-only: true` for `HS_DESC` events in the cwtch, haveno and onionshare examples. P6's test for it only checks that the YAML line is present. No event carrying another workstation's onion address was shown to be delivered or suppressed, by P6 or by me.

**Patch problems.**

1. **Hidden dependency.** `p6-06` applies to plain upstream without complaint, and then every profile with `confs:` fails with `NameError: name 'grouped_pattern' is not defined` (`$W/logs/og-p6only.log`). The helper and the `own-onions-only` option itself come from the tracker's `frontiers/onion-grater-main.patch`, which is not upstream. The patch must say so, or be folded into that patch.
2. **Five concerns in one patch**: control characters, tor-browser-mode, `confs` parsing, an error-message fix, and three profile changes.
3. Behaviour change to mention: `SETCONF` with a trailing space was accepted before and is filtered now.

**Other test.** Upstream's own profile test from `dist-ai`: plain upstream 96 of 96; with the verified frontier patch 95 of 96; with P6 on top 95 of 96. P6 adds no failure. The one failure comes from the frontier patch (section 9).

**Placement.** `02`, Whonix, LOW, "no security impact demonstrated". Report to Whonix as hardening after splitting.

---

### P6-7 — whonix-firewall hardening: CONFIRMED as hardening, patch needs fixing

**Netns tier (`$W/logs/net07-*.log`).** The rules are generated by the tree's `whonix-gateway-firewall --dry-run` and loaded into a namespace.

| Check | upstream | with `p6-07` |
|---|---|---|
| Router Advertisement sent by a Workstation on the gateway's internal interface | the gateway takes a global address and a default route on that interface | ignored |
| Router Advertisement from the external side; neighbour discovery | work | still work |
| Fail-closed time-sync mode, loopback, ordinary user or root: ports 9108, 9190, 9229, 9040, 9041, 5300, 5400 | all open | all blocked |
| Same, `sdwdate` user | all open | only 9108 open |

**Why it is hardening only.**

- Real Whonix ships `security-misc`, which sets `net.ipv6.conf.*.accept_ra=0` and `accept_redirects=0` (`990-security-misc.conf`, lines 584 and 505). My namespace used kernel defaults. On a real gateway the advertisement is ignored before the firewall matters.
- Fail-closed time-sync mode is not the default (`firewall_mode=full` in both default config files).
- The extension-header part (`ip6 nexthdr` replaced by `meta l4proto`) was not shown to bypass anything. Source tier only.

**Patch problem: it breaks upstream's own test suite.** `tests/test_firewall_dry_run.sh`, run in an overlay with private mount and network namespaces (`$W/wfsuite/*/suite.log`): plain upstream 95 passed, 0 failed; with the verified `s8` patch 94 and 1; **with `p6-07` 92 and 3**. The two new failures:

```
FAIL: gateway-timesync: unexpectedly contains 'tcp dport 9108 counter reject'
FAIL: workstation-timesync: unexpectedly contains 'tcp dport 9108 counter reject'
```

The report cites only `test_reloadfirewall_errexit.sh`.

**Exact fix** (`$W/fixes/fixup-p6-07-dry-run-assertions.patch`), in both places of `tests/test_firewall_dry_run.sh`:

```diff
-  assert_not_contains "gateway-timesync" "${f}" "tcp dport 9108 counter reject"
+  ## 9108 (sdwdate SocksPort) stays reachable for the sdwdate user only.
+  assert_contains "gateway-timesync" "${f}" "skuid != [0-9]* ip daddr 127.0.0.1 tcp dport 9108 counter reject"
+  assert_not_contains "gateway-timesync" "${f}" "output ip daddr 127.0.0.1 tcp dport 9108 counter reject"
```

With it: 96 passed, 1 failed. The one left is the failure the `s8` patch already causes (section 9).

Also split the patch: it bundles three concerns (neighbour discovery, extension headers, time-sync loopback).

**Placement.** `02`, Whonix, LOW. Not QSB.

---

### P6-8 — "unbracketed IPv6 target": REFUTED, drop the patch

**Real binary tier (`$W/logs/net08-*.log`).** `systemd-socket-proxyd` from systemd 255, started with the exact `ExecStart=` line, listener on `fd19:c33d:88bc::10`.

| Unit text | Result |
|---|---|
| upstream: `systemd-socket-proxyd fd19:c33d:88bc::10:9050` | the client received `GATEWAY-PORT-9050` |
| `p6-08`: `systemd-socket-proxyd [fd19:c33d:88bc::10]:9050` | connection closed, log: **`Failed to resolve host: Name or service not known`** |

The source explains it and is the same in systemd 252, 257 and main (source tier): the program splits at the **last** colon with `strrchr()` and gives the left part to `getaddrinfo()` unchanged. Brackets are not stripped, so the bracketed form is not an address.

P6's test only checks with a regular expression that the unit text contains brackets. It never starts the program. `p6-08` rewrites all 9 IPv6 proxy units into the failing form (I ran 2 of them, ports 9050 and 9150). Drop it.

## 7. What each patch needs

| Patch | Verdict | Required change |
|---|---|---|
| `p6-01` main, r4.3 | Drop | — |
| `p6-02` main, r4.3 | Needs fix | Apply `fixup-p6-02-*`; merge with the tracker's existing preload patch; correct the report text. |
| `p6-03` main | Needs fix | Apply `fixup-p6-03-main-start-cancel.patch`; split into 3 commits; test on a real main-based system. |
| `p6-03` r4.3 | Needs fix | Remove the 4 `qubesvm.py` hunks and the 3 start-cancel tests; keep the other two hunks. |
| `p6-04` main, r4.3 | Needs fix | Apply `fixup-p6-04-*` (or simply use the tracker's existing patch); decide on `04b` with the maintainers. |
| `p6-05` main, r4.3 | Needs fix | Apply `fixup-p6-05-*`: no hook change, quiet `nft` failure. |
| `p6-06` | Needs fix | State the dependency on `frontiers/onion-grater-main.patch` or fold it in; split. |
| `p6-07` | Needs fix | Apply `fixup-p6-07-dry-run-assertions.patch`; split. |
| `p6-08` | Drop | — |

## 8. My fixups

All in `$W/fixes/`, checksums in `$W/fixes/SHA256SUMS.txt`. Each applies with `git am --whitespace=error` on top of the matching P6 branch. They are review proposals: none has been run on live Qubes, and none has had its own hostile review.

| File | Tested with |
|---|---|
| `fixup-p6-02-main-preload-tags.patch`, `fixup-p6-02-r43-preload-tags.patch` | unit: `$W/logs/edge-*-fix.log`; P6's 10 tests; 18 upstream modules; black; pylint |
| `fixup-p6-03-main-start-cancel.patch` | simulation: `$W/logs/sim-main-fix.log`; P6's 10 tests; 18 upstream modules; black; pylint |
| `fixup-p6-04-main-keep-custom-chains.patch`, `...-r43-...` | netns: `$W/logs/net-main-fix04.log` |
| `fixup-p6-04b-main-OPTIONAL-accept-replies.patch`, `...-r43-...` | netns: `$W/logs/net04b.log` |
| `fixup-p6-05-main-no-nmhook-quiet-nft.patch`, `...-r43-...` | netns: `$W/logs/net-main-fix0405.log`, `net-r43-fix0405.log` |
| `fixup-p6-07-dry-run-assertions.patch` | upstream suite in overlay: `$W/wfsuite/fix/suite.log` |

## 9. Errors in the report text, and side findings

**The report.**

1. "All 8 findings below were discovered on top of the fully stacked verified patch series" reads as "8 new findings". P6-1 is the rejected `#11323`. P6-2 and P6-4 are already published in folder `02` with patches. The hook half of P6-5 is a withdrawn change.
2. "13 single-concern patches": `p6-03` has 3 concerns, `p6-05` has 2, `p6-06` has 5, `p6-07` has 3.
3. "Live Linux kernel `ip netns` test" for P6-4 and P6-5: these are namespace tests on the AWS host kernel. The word "live" is reserved for Qubes in this project.
4. The patches "pass `pylint --errors-only`": with upstream's `.pylintrc`, `p6-02` adds a warning.
5. The `p6-06` checksum in the report is mistyped.
6. Per-finding overstatements are listed in section 6 (P6-3: r4.3, qmemman, file-reflink; P6-4: forward policy; P6-5: "leak to ISP after VPN connects"; P6-7: test coverage; P6-8: test checks only text).

Section 4 of the report (its negative checks) was not re-verified. Its two side notes are factually present in upstream on both branches (`net.py`: the handler name `property-reset:ipv6`, and `self.netvm.start()` called without `await` in `attach_network()`); the report makes no security claim for them and neither do I.

**Side findings about already-verified patches (not part of P6).**

1. `11317a` (both branches) adds pylint `R0911` in `qubes/ext/admin.py` (`_can_manage_backup_restore_tag`, 8 returns, limit 6).
2. `s8-whonix-kicksecure/whonix-firewall.patch` makes one assertion of upstream's dry-run suite fail: `workstation-default: missing 'ip protocol != tcp counter reject'`.
3. `frontiers/onion-grater-main.patch` makes one check of the `dist-ai` profile test fail: `40_bisq.yml SETCONF 'DisableNetwork=1': expected ALLOW, got BLOCK`.
4. The `dist-ai` test for `anon-ws-disable-stacked-tor` fails the same way before and after P6 (2 checks), so it is unrelated to P6.

## 10. Limits of this review

- No live Qubes test. Package freshness of the lab was not checked because the lab was not used.
- Namespace tests ran on kernel 7.0, not on a Qubes kernel, with veth pairs in place of real vif, WireGuard or tun devices. NetworkManager was replaced by calling its hook by hand.
- The `start()` results come from a simulation with a fake libvirt. The B scenarios use an event order that I forced.
- onion-grater was tested against a fake Tor. What a real Tor does with a NUL byte is from reading Tor's source.
- `systemd-socket-proxyd` was run at version 255. Versions 252, 257 and main were read, not run.
- The preload defaults come from the installer and Salt sources, not from the live dom0.
- The `dist-ai` leak-test suite for whonix-firewall was not run: its `anon-leak-test` dependency could not be cloned.
- My fixups have the limits stated in section 8.

## 11. How to re-run

All commands run on the AWS host as `ubuntu`. `W=/srv/qubes-lab/runs/post-sat-20261204/verify-fable-p6`. The namespace tests need `sudo`, create namespaces with unique names and remove them on exit.

```sh
$W/stack.sh                                                   # rebuild the base and p6 trees, prints AM-OK lines
$W/lint_core_admin.sh                                         # black + pylint, before and after P6
$W/ns.sh $W/run_core_admin.sh main-p6 -W ignore $W/tests/test_vf_core_admin.py        # P6-1, P6-2 edge cases
$W/ns.sh $W/run_e2e.sh r43-p6 $W/tests/test_vf_client_e2e.py                          # stock client against the server
$W/ns.sh $W/run_core_admin.sh main-p6 -W ignore $W/tests/test_vf_start_cancel_sim.py  # P6-3 simulation
$W/ns.sh $W/run_core_admin.sh r43-pure -W ignore $W/tests/test_vf_r43_start.py        # P6-3 on release4.3
$W/tests/net_p6_agent.sh $W/wt/qubes-core-agent-linux-main-p6 main-p6                 # P6-4 (T1), P6-5 (T2, T3)
$W/tests/net_p6_04b.sh   $W/wt/qubes-core-agent-linux-main-p6 p6-04                   # IPv6 through a qube's own tunnel
$W/run_wf_suite.sh p6                                         # whonix-firewall's own suite, in an overlay
$W/tests/net_p6_07.sh p6                                      # P6-7 packets, uses the rules the line above generated
$W/tests/net_p6_08.sh $W/wt/anon-ws-disable-stacked-tor-master-p6 p6-08               # P6-8, real systemd-socket-proxyd
python3 -B $W/tests/test_vf_onion_grater.py $W/wt/onion-grater-master-p6/usr/lib/onion-grater   # P6-6
```

Replace the tree tag or path (`...-pure`, `...-base`, `...-p6`, `...-fix`) to compare. Each test prints `RESULT` lines or labelled lines and asserts nothing; the verdicts above come from comparing the outputs of the different trees. `run_wf_suite.sh <tag>` deletes and rebuilds `$W/wfsuite/<tag>`, and `stack.sh` deletes and rebuilds the `base` and `p6` trees under `$W/wt/` (the `pure` and `fix` trees are left alone).
