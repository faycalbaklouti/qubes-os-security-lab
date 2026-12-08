> **Published copy.** Copied on 7 December 2026 from the lab run directory `verify-carbon-p6-2-placement/review.md` (SHA-256 `05da4b5f87b4800064dc5e796cbdb178b7d0e8b5d8d0741ed33e15a3bedc98d2`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Adversarial Threat-Model Placement Review — `P6-2` (`XSW-06`) After Live `Trace 41` & `QSB-047` Comparison

| | |
|---|---|
| **Reviewer** | `Carbon-Placement-P6-2` (`google/gemini-4-carbon`) |
| **Date** | 2026-12-06 |
| **Target Evaluated** | `P6-2` / `XSW-06`: default-on `preload-dispvm-max=1` stale firewall rules & tags, `expire=` rule lapse on preloaded `DispVM`s, and wrong `audiovm-*`/`guivm-*` tags on `DispVM` creation |
| **Inputs Scrutinized (read-only)** | `live-qsb-traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt` (SHA-256 `34ce07f149c2f503150ab873b28bad3ee7883e51544798954faace8403249b1f`) & `.cast` (`decbcfe2f43681c75b77358da1e410e51419e1bee517754bd597af1c462c22ec`), `qsb-docs-draft/_check/t41-patch/RESULT.txt`, `qsb-docs-draft/08-MEDIUM-preloaded-disposable-stale-firewall-and-tags.md`, `QSB-047` (`qubes-secpack`), `QubesOS/qubes-issues#11318` / `#11319` / `#11321`, `Trace 09`, `verify-carbon-p6`, `verify-fable-p6`, `k2-fable` |
| **Isolation** | Wrote ONLY `/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-carbon-p6-2-placement/review.md`; `/srv/qubes-lab/tracker/` and `dom0` completely untouched |

---

## 1. Executive Verdict

**Verdict: `KEEP IN 02-outside-threat-model-worth-fixing`**
- **Severity:** **`MEDIUM`** for stale preloaded-disposable firewall/tag retention (`XSW-06` / `P6-2`); **`LOW` ("no security impact demonstrated")** for the `qubes/ext/{audio,gui}.py` `clone-properties` wrong-tag bug.
- **Publication action:** Do **not** publish `08-MEDIUM-preloaded-disposable-stale-firewall-and-tags.md` into `advisories/01-in-qubes-threat-model-qsb/` (its publication gate remains unfulfilled). Keep [`advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md`](../../../../advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md) and [`49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md`](../../../../advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md) as the canonical advisories, and cite `Trace 41` there (applying the accuracy tweaks in Section 4 below).

---

## 2. Reconciling `verify-carbon-p6`'s Prior Conditional Note

In `verify-carbon-p6`, I placed `P6-2` in `02-outside-threat-model-worth-fixing` *"for now (until live-reproduced end-to-end on Qubes 4.3.2 with the corrected `p6-02` patch)"* and flagged it as *"the only borderline QSB candidate in Lane P6"* because `preload-dispvm-max=1` is enabled by default on fresh Qubes OS 4.3 installs with `>= ~15 GiB` RAM.

Live pre/post `dom0` verification (`Trace 41`) was a **necessary** precondition even to consider promotion, not a sufficient one. `Trace 41` removes the evidence-tier objection — the bug and the 5-file `qubes-core-admin` fix are cleanly proven live on Qubes OS 4.3.2. Evaluating the issue strictly on **Qubes OS threat-model scope**, **`QSB-047`**, **stock `dispvm.py`/`net.py` mechanics**, and **upstream `#11318`/`#11319` triage** shows that `P6-2` belongs in `02-outside-threat-model-worth-fixing`, not `01-in-qubes-threat-model-qsb`.

---

## 3. Five Objective Reasons `P6-2` Does Not Clear the Strict `01-in-qubes-threat-model-qsb/` Bar

### 3.1 `QSB-047` Was a Permanent `netvm` Isolation Bypass — Stock Qubes 4.3.2 Already Invalidates Preloads on `netvm` Changes
- **`QSB-047` ("Insecure default DisposableVM networking configuration", 2019-02-19)** addressed a **permanent, steady-state `netvm` isolation bypass** on every default Qubes 4.0 system: air-gapped (`netvm=None`) AppVMs and even `disp-no-netvm` could spawn **unlimited** networked (`netvm=sys-firewall`) DisposableVMs at any time solely at a compromised qube's initiative, with zero `dom0` transition required.
- `QSB-047` explicitly scoped its fix and security boundary to **`netvm`**, not `qvm-firewall`:
  > *"While limiting network access in this manner should not be considered to be an effective leak-prevention mechanism [1], we still consider this type of potentially ineffective network isolation to be a problem."*
  > *"Note that these changes concern only NetVM settings, not firewall settings."*
- Crucially, in **stock `qubes-core-dom0-4.3.53`**, `netvm` **is** in `property_dict()` and **not** in `PRELOAD_OUTDATED_IGNORED_PROPERTIES` (`qubes/vm/dispvm.py:469-481`, pinned by upstream `TC_00_DispVM::test_030_preload_outdated`), and `DVMTemplateMixin` already listens to `property-set:*` / `property-reset:*` (`qubes/vm/mix/dvmtemplate.py:162-170`). If a user isolates `default-dvm` using Qubes's recommended network-isolation control — disconnecting `netvm` (`qvm-prefs default-dvm netvm ''`) or switching `netvm` to `sys-whonix` — **stock Qubes 4.3.2 already invalidates and replaces waiting preloaded disposables**. Only `qvm-firewall` rules and tags (which Qubes explicitly documents as non-isolation filtering) were missed.

### 3.2 Transient 1-Shot Delay on `dom0` Tightening vs Steady-State Fail-Open (`#11318`, `#11319`) or Attacker-Sustained Flows (`#11321`)
- **Zero steady-state exposure & zero qube trigger:** If a disposable template was already tightened *before* its current preload booted (or after 1–2 disposable launches, suspend, reboot, or any property edit), **zero** preloaded disposables carry wider rules. No compromised qube can cause, recreate, or extend the stale state.
- **Strictly narrower than `04-HIGH` (`#11318`), `05-MEDIUM` (`#11319`), and `07-MEDIUM` (`#11321`):**
  - `#11318` (`04-HIGH`): A restricted named disposable (`0 drop`) **permanently reverts to `0 accept`** after every reboot or routine `qubes-core-dom0` update (and in backups), with no admin firewall edit.
  - `#11319` (`05-MEDIUM`): After a temporary `expire=` allow rule passes across a `qubesd` restart (or `Firewall.clone()`), `sys-firewall` **permanently keeps `0000 = action=accept`** while `qvm-firewall` and Qube Settings deceptively display `0 drop`.
  - `#11321` (`07-MEDIUM`): An attacker inside a running compromised qube **actively holds open** TCP port-range (`dport=443`) or ICMP/GRE flows to survive `dom0` containment indefinitely.
  - **`P6-2` (tightening case):** Only delays a newly applied `dom0` firewall/tag tightening across the `1` waiting disposable (`2` at `>= 32 GiB` RAM), then permanently self-heals. For the `@dispvm` qrexec caller scenario invoked from `QSB-047`, *before* `dom0` tightened `default-dvm` that caller already had unrestricted `@dispvm` network access by configuration; `P6-2` only means the new restriction takes effect after the 1 queued preload is consumed (or flushed). While this is a genuine user-facing footgun if an admin tightens `default-dvm`'s firewall right before opening a suspicious file (justifying **`MEDIUM`** in folder `02` and `WORKAROUNDS.md` #10), it is not a QSB-class vulnerability.

### 3.3 `Trace 41` Step 3 (`expire=+100` Pre-Fix Leak) Primarily Reproduces `#11319` (`Firewall.clone()`) Because Stock `4.3.53` Lacks `#11319`
- `Trace 41` applied Commit 1 (`P6-2`) directly onto **stock `qubes-core-dom0-4.3.53` without `11318` or `11319`**.
- In Step 3 (`PRE-FIX-EXPIRED-RULE`), `disp5976` leaked 2/2 ICMP echo requests after `exp_ts` lapsed because stock `Firewall.clone()` (`qubes/firewall.py:513-526`) never schedules an expiry timer on the cloned `DispVM` — the exact `Firewall.clone()` defect **already documented in `05-MEDIUM` (`#11319`)**.
- A waiting preloaded disposable is in `Paused` libvirt state (`libvirt_domain.isActive() == 1`), so `QubesVM.is_running()` returns **`True`** (`qubes/vm/qubesvm.py:2930`). Therefore, with **`#11319` applied alone** (even *without* `P6-2`), `disp5976.firewall._on_expire_timer()` fires `disp5976.fire_event("firewall-changed")`, `NetVMMixin.on_firewall_changed` (`qubes/vm/mix/net.py:963`) sees `self.is_running() and self.netvm`, and `sys-firewall` reloads `disp5976`'s QubesDB rules to `0000 = action=drop` at the deadline — blocking any post-expiry `ping`!
- What `P6-2` (`_had_expired_rule` + `on_dvmtemplate_policy_changed`) uniquely adds on top of `#11319` (+ `#11321` conntrack eviction) is **discarding and cold-replacing** a waiting preload whose userspace booted while temporary network access was open. That is clean defense-in-depth hardening, not a separate QSB.

### 3.4 Wrong `audiovm-dom0` / `guivm-dom0` Policy Tag Has No Demonstrated Security Impact
- `Trace 41` Steps 1 & 5 cleanly prove the `qubes/ext/{audio,gui}.py` `clone-properties` bug and fix live (`audiovm-dom0` wrongly present on `disp8953` pre-fix, absent on `disp3646` post-fix).
- On default installs, `dom0` already holds full privilege and microphone attachment checks the `vm.audiovm` property rather than the tag (`qubesguidaemon/mic.py`). In opt-in `sys-gui` / `sys-audio` setups, Salt policy impact (`@tag:guivm-sys-gui` / `@tag:audiovm-sys-audio`) was read from source only and never demonstrated live. Under the repository's claim bar, a "no security impact demonstrated" sub-defect cannot anchor a QSB promotion.

### 3.5 Consistency With Second-Pass Hostile Consensus & Upstream Maintainer Triage
- In Second Pass (`07-second-pass-hostile-review.md`), `XSW-06` *already* had a live `default-dvm` HTTP leak trace (`Trace 09`) and verified default-on preloading (`k2-fable`), and was moved out of folder `01` into folder `02`.
- Upstream Qubes maintainers triaged even the *permanent, non-self-healing* firewall persistence bugs (`#11318` and `#11319`) as ordinary bugs (`Type: Bug`, `P: default`, `needs diagnosis`, no `security` label). Promoting a strictly narrower, 1-shot, self-healing transition bug into `01-in-qubes-threat-model-qsb/` would dilute the strict QSB folder bar.

---

## 4. Scrutiny of `Trace 41` Stack Adaptation & Accuracy Tweaks Needed in `08-MEDIUM` (and When Citing `Trace 41` in `01-MEDIUM` / `49-MEDIUM`)

### 4.1 Stock `4.3.53` Adaptation vs Stacked `11318 + 11319 + P6-2`
- **Is a new live `dom0` run with `11318 + 11319 + P6-2` stacked needed?** **No** for placement (even with full live stack proof, `P6-2` stays in folder `02`). Code-level trace of the full 3-patch stack (`11318` + `11319` + Commit 1 of `p6-qubesd-net-whonix/qubes-core-admin-r43.patch`) confirms both expiry timer orderings work without conflict:
  - If `disp.firewall._on_expire_timer()` fires before `dvm.firewall._on_expire_timer()`, `disp.firewall._had_expired_rule` is set to `True` (and `save()` preserves it), so when `dvm` fires `firewall-changed` moments later, `disp.is_preload_outdated()` returns `{"firewall": ["expired"]}`.
  - If `dvm.firewall._on_expire_timer()` fires first, `datetime.now() > r.expire.datetime` is already true on `disp.firewall.rules`, so `any(r.expire and r.expire.expired ...)` returns `{"firewall": ["expired"]}`, and `11318`/`11319` cancels `disp`'s pending `_expire_timer` on `remove_from_disk()` / `close()`.
- However, keeping the explicit disclosure that `Trace 41` ran Commit 1 adapted onto stock `qubes-core-dom0-4.3.53` (while the full stacked series was unit-tested) is essential under the evidence-tier rule.

### 4.2 Six Specific Accuracy Tweaks for `08-MEDIUM` (and for `01-MEDIUM` / `49-MEDIUM` Updates)

1. **Wrong patch attribution in *"What Trace 41 ran"* (`11318`, NOT `11319`):**
   - `08-MEDIUM` (line 185) states that `Trace 41`'s `firewall.py` used *"hunks 1, 2, 4 and 5 and **the `11319` patch's check** that the qube's directory still exists at the top of `_expire_rules()`"*.
   - **Correction:** `if not os.path.exists(self.vm.dir_path): return` at the top of `Firewall._expire_rules()` comes from **`11318-qubes-core-admin-dispvm-firewall-r43.patch`** (`qubes/firewall.py:590-594`, minus `self._expire_timer = None`), **not** `11319` (`11319` did not touch `_expire_rules()`; it added that check inside `_on_expire_timer()`, which is Hunk 3 that `Trace 41` omitted on stock `4.3.53`). State: *"hunk 3 (`_on_expire_timer`, added by `11319`) omitted, and the 2-line `os.path.exists(self.vm.dir_path)` guard from `11318` included at the top of `_expire_rules()`"*.

2. **Clarify `#11319` overlap on paused waiting preloads in *"The fix"* and `Trace 41` Step 3:**
   - `08-MEDIUM` (line 181) says: *"For disposables already in use when a temporary rule ends, the separate `11319` fix (05-MEDIUM) makes `Firewall.clone()` schedule the expiry."*
   - **Correction:** Because a paused preloaded disposable has `libvirt_domain.isActive() == 1` (`dispvm.is_running() == True`), `11319` alone **also** updates `sys-firewall` QubesDB to `0 drop` on expiry for **waiting preloaded disposables**, blocking post-expiry packets even without `P6-2`. Note explicitly that Step 3 of `Trace 41` leaked packets on stock `4.3.53` because stock `4.3.53` lacked **both** `11319` (`Firewall.clone()` timer) and `P6-2`, whereas on top of `11319`, `P6-2` (`_had_expired_rule`) adds full disposal/replacement of a preload that booted during an open window.

3. **Clarify what `Trace 41` Step 8 (`Short accept expire=+5, request after 7 s`) actually tested:**
   - In `run_trace41.py:257-266`, Step 8 did **not** call `wait_preload_ready` (booting a Fedora 44 preload on nested KVM takes ~45–50s, as seen in Steps 3 & 7, and Step 7 had just queued a refill with `delay=30`). Thus no preload completed during the 5-second window; `disp990` was cold-booted *after* `preload-test-dvm`'s rule had already expired (a case stock `4.3.53` also blocks).
   - **Correction:** Label Step 8 (`disp990`) in the table/text as a **post-fix short-expiry sanity check (cold-booted fallback, no preload completed within 5 s)**, keeping Step 7 (`disp8720`) as the genuine preload-expiry invalidation proof.

4. **Explicitly state that stock Qubes 4.3.2 ALREADY invalidates preloads when `netvm` changes:**
   - When mentioning template property changes (`08-MEDIUM` line 40) or comparing against `QSB-047` (lines 55–72), explicitly note that **`netvm` is checked by `DispVM.is_preload_outdated()` in stock `qubes-core-dom0-4.3.53`**, so disconnecting a DVM template (`netvm=''`) or changing its `netvm` already discards waiting preloads without any patch.

5. **Minor Salt mechanism precision in *"Is preloading on by default?"*:**
   - `08-MEDIUM` (line 48) says `service/tasks.py:247` *"applies the `qvm.disposable-preload` Salt state"*. More precisely, `tasks.py:247-249` enables the **pillar** `pillar.qvm.disposable-preload` (and queues `post_disabled_pillars`), while `qvm.default-dispvm` (`tasks.py:240` -> `qvm/default-dispvm.sls:15` `include: - qvm.disposable-preload`) applies the `qvm.disposable-preload` state.

6. **Update `49-MEDIUM`'s "Limits" bullet when citing `Trace 41`:**
   - `49-MEDIUM` currently says *"Nothing new in this round was run on a live Qubes system"* and *"The preload default comes from installer and Salt sources, not from the live dom0."* When citing `Trace 41` in `49-MEDIUM` (and `01-MEDIUM`), update both bullets to reflect that `Trace 41` verified `dom0 preload-dispvm-max=1` and `preload-dispvm-threshold=1500` live on `dom0` (while first-boot RAM thresholds come from `qubes-anaconda-addon` / Salt sources) and ran `P6-2` (`0b08e50379b8`, adapted onto stock `4.3.53`) live pre/post on `dom0`.
