# Temporary expiring firewall rules stay active permanently in `sys-firewall` after `qubesd` restart while `qvm-firewall` hides them

> **Upstream (checked 12 December 2026):** [`#11319`](https://github.com/QubesOS/qubes-issues/issues/11319) (open); [`QubesOS/qubes-core-admin#999`](https://github.com/QubesOS/qubes-core-admin/pull/999) (open, marmarek requested changes on 11 Dec, revised the same day, waiting for re-review).

> **Verification summary:** Live-reproduced pre-fix ([Trace 11](../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt)) and live-verified post-fix on Qubes OS 4.3.2 ([Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)) using [`11319-qubes-core-admin-firewall-expire-reload-{main,r43}.patch`](../../patches/verified/core-python/README.md) (on `release4.3` `16d5a73334` apply `11318-qubes-core-admin-dispvm-firewall-r43.patch` first since the 9 December 2026 lint clean-up; stacked on `11317c` + `11318` on `main` since the 7 December 2026 lint clean-up; [Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt) ran on 3 December 2026 with the earlier standalone `release4.3` revision, whereas the 9 December lint-reformatted revision is container unit-tested; replacing [withdrawn combined patch 03](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch)).


When you grant a qube temporary network access with an expiring firewall rule (such as Qube Settings' **"Allow full access for X min"** or `qvm-firewall <vm> add --before 0 accept expire=+600`), restarting `qubesd` or rebooting before the timer expires drops the expiration timer forever — leaving `action=accept` active in `sys-firewall` indefinitely while `qvm-firewall` and Qube Settings falsely report only `drop`.

| | |
|---|---|
| **Finding ID** | `H05A-02` |
| **Severity** | **MEDIUM** |
| **Package / Version tested** | `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-agent-4.3.48-1.fc44` on live Qubes OS 4.3.2 (`latest + security-testing`); upstream `qubes-core-admin` (`afb194637fe5`) |
| **Threat-model placement** | **Inside the Qubes threat model (QSB candidate)** — silent fail-open of a `dom0`-configured firewall expiration boundary combined with deceptive CLI and GUI reporting in a default Qubes OS 4.3.2 installation. |
| **Proof method** | **Live end-to-end on Qubes OS 4.3.2** ([Trace 11](../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt)): after adding `accept expire=+20` above `drop` on `personal`, running `systemctl restart qubesd`, and waiting 25 seconds past expiration, `qvm-firewall personal list` displayed **only `0 drop`**, yet `sys-firewall` QubesDB still held `0000 = action=accept` and `ping -c 2 -W 2 -n 10.0.2.2` succeeded (**`2/2` replies, `0%` packet loss**). Re-saving rules on `personal` updated `sys-firewall` QubesDB to `0000 = action=drop` and immediately blocked `ping` (**`0/2`, `100%` packet loss, `Packet filtered`**). `Firewall.load()` timer omission is also verified in [`test_invariants.py`](../../reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py) (`Firewall.clone()` timer omission at `qubes/firewall.py:469-483` is source-verified). |
| **Independent reviewers** | Hunter [`h05a-admin-fw-api`](../../verification/adversarial-review/third-pass/h05a-admin-fw-api-result.json) -> Opposite-family verifier [`v05a-admin-fw-api`](../../verification/adversarial-review/third-pass/v05a-admin-fw-api-verdict.json) (`CONFIRMED_QSB`, `MEDIUM`) |
| **Reproducer** | [`reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py`](../../reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py) (`test_2_firewall_expire_timer_dropped_on_load_and_clone`) |
| **Trace** | [`11-live-expiring-firewall-rule-survives-qubesd-restart.txt`](../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt) ([`.cast`](../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.cast)) |
| **Verified fix (`main` & `release4.3`)** | [`11319-qubes-core-admin-firewall-expire-reload-main.patch`](../../patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-main.patch) / [`r43`](../../patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch) (resyncs past & future `expire=` rules on `domain-load` & `Firewall.clone()` without touching VMs lacking `expire=`: [index & logs](../../patches/verified/core-python/README.md), **[live Qubes 4.3.2 post-fix Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)**; replaces [WITHDRAWN patch 03](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch)). On `qubes-core-admin` `main` (`da440b65e2`) the `main` file is no longer standalone: since the 7 December 2026 lint clean-up it stacks on `11317c` + `11318` ([patch notes](../../patches/verified/core-python/README.md)); the `r43` file still applies on its own. |
| **Master ledger** | [`08-third-pass-deep-hunt-ledger.md`](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) |

## How a Qubes OS user is affected

Qubes OS lets you give a firewalled qube short-lived network access — for example, clicking **Allow full access for 5 min** in Qube Settings -> Firewall, or running `qvm-firewall <vm> add --before 0 accept expire=+300`.

Because `sys-firewall` itself never receives the expiration timestamp and relies completely on an in-memory timer inside `dom0`'s `qubesd`:

1. If `qubesd` restarts (for example, during a routine `qubes-core-dom0` update) or the host reboots and starts the qube before the timer expires, `qubesd` reloads `firewall.xml` **without** scheduling the expiration callback.
2. When the deadline passes, `sys-firewall` never gets notified and keeps `0000 = action=accept` active **indefinitely** — even across normal traffic.
3. Worse, if you check the qube's firewall afterwards with `qvm-firewall <vm> list` or Qube Settings, both tools filter out expired rules before display and show **only `0 drop`** (or your allowlist), hiding the fact that `sys-firewall` is still allowing full access.
4. The same defect hits disposable qubes created from a disposable template while an `expire=` rule is active: `Firewall.clone()` copies the expiring rule without scheduling `_expire_rules()`, leaving `action=accept` open for the lifetime of the disposable. **First live observation (before any fix), 5 December 2026 (23:55 UTC):** in step 3 of [Trace 41](../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt), a disposable preloaded while a temporary `accept expire=+100` rule was active on its template still sent both `ping` echo requests out through `sys-net` after the deadline on stock `qubes-core-dom0-4.3.53`. The `11319` fix for this item (the copied rule gets its own timer) is unit-tested only (`test_003_clone_schedules_expiration`), not live, for a disposable.

## Am I affected?

Run this read-only check in `dom0` to compare each running qube's `qvm-firewall` view against what `sys-firewall` actually enforces in QubesDB, and to find any `firewall.xml` files containing `<property name="expire">`:

```bash
rpm -q qubes-core-dom0
# Check if any qube has an expire= rule on disk:
grep -rn 'name="expire"' /var/lib/qubes/appvms/*/firewall.xml 2>/dev/null || echo "No expire rules currently stored on disk"

# Compare dom0's reported rule 0 vs sys-firewall's enforced rule 0000 for a specific running qube:
VM=personal
IP=$(qvm-prefs "$VM" ip)
echo "=== dom0 qvm-firewall $VM list ==="
qvm-firewall "$VM" list
echo "=== sys-firewall QubesDB /qubes-firewall/$IP/ ==="
qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$IP/"
```

If `qvm-firewall` shows `0 drop` (or your allowlist) while `sys-firewall`'s QubesDB shows `0000 = action=accept`, that qube has a stale expired rule still active in `sys-firewall`.

## Reproducer & Verification

### 1. Live Qubes OS 4.3.2 verification (`Trace 11`)

From [`11-live-expiring-firewall-rule-survives-qubesd-restart.txt`](../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt) on live Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-agent-4.3.48-1.fc44`):

```text
# Configure personal with '0 accept expire=+20' above '1 drop':
$ qvm-firewall personal reset
$ qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0
$ qvm-firewall personal add --before 0 accept expire=+20
$ qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          +17s    -
1   drop    -     -         -        -               -          -       -

$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=accept
0001 = action=drop
policy = drop

# Restart qubesd before the 20s deadline, then sleep 25s past expiration:
$ systemctl restart qubesd
# ... sleep 25s ...

# BEFORE workaround: qvm-firewall hides the expired rule, yet sys-firewall keeps action=accept and live packets pass:
$ qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=accept
0001 = action=drop
policy = drop

$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2'
PING 10.0.2.2 (10.0.2.2) 56(84) bytes of data.
64 bytes from 10.0.2.2: icmp_seq=1 ttl=253 time=8.23 ms
64 bytes from 10.0.2.2: icmp_seq=2 ttl=253 time=6.05 ms
--- 10.0.2.2 ping statistics ---
2 packets transmitted, 2 received, 0% packet loss, time 1003ms

# AFTER workaround (re-saving firewall rules triggers QubesDB reload to drop):
$ qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0
$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=drop
policy = drop

$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2 || true'
PING 10.0.2.2 (10.0.2.2) 56(84) bytes of data.
From 10.138.38.122 icmp_seq=1 Packet filtered
From 10.138.38.122 icmp_seq=2 Packet filtered
--- 10.0.2.2 ping statistics ---
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1003ms
```

### 2. Deterministic pre-fix / post-fix unit verification

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py
```

Historical selected-test result (NOT a verified fix) in [`verification.log`](../../patches/third-pass/verification.log) for [`03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) (`git apply --check` / `git am` clean against `afb194637fe5`):
- `test_02_h05a_02_firewall_expire_timer_rescheduled_on_load_and_clone`: **PRE-FIX FAIL (`rc=1`) -> POST-FIX PASS (`rc=0`)**
- Upstream `qubes.tests.firewall`: **`55/55` OK**

## Immediate Workaround

If you use temporary `expire=` firewall rules (or **Allow full access for X min**), force `qubesd` to re-save and push the rules to `sys-firewall` after any `qubesd` restart, reboot, or when you expect the temporary window to have ended:

```bash
# In dom0, trigger a firewall save/reload without changing your intended rules:
qvm-firewall <vm> add drop
qvm-firewall <vm> del --rule-no <index-of-added-drop-rule>

# Verify sys-firewall QubesDB no longer holds the expired accept rule:
IP=$(qvm-prefs <vm> ip)
qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$IP/"
```

Avoid restarting `qubesd` (including installing `qubes-core-dom0` updates) while temporary `expire=` rules are active, or run `qvm-firewall --reload <vm>` / resave rules afterward until an upstream fix is available.

## Technical Details

### Upstream locations

- `qubes-core-admin/qubes/firewall.py:224-244` (`Expire.rule` returns `None`, so `expire=` is never serialized into `sys-firewall` QubesDB)
- `qubes-core-admin/qubes/firewall.py:386-400` (`Rule.api_rule` returns `None` once `self.expire.expired` is `True`, hiding expired rules from `admin.vm.firewall.Get` / `qvm-firewall` / Qube Settings)
- `qubes-core-admin/qubes/firewall.py:469-516` (`Firewall.clone()`, `Firewall.load()`, `Firewall.load_v2()`, `Firewall._expire_rules()`)
- `qubes-core-admin/qubes/firewall.py:517-560` (`Firewall.save()`, the **only** call site of `loop.call_later(expire_when.total_seconds(), self._expire_rules)` at line `560`; live `4.3.53` line `640`)
- `qubes-core-agent-linux/qubesagent/firewall.py` (contains zero references to `expire`; enforcement depends 100% on `qubesd` firing `firewall-changed`)

### Root cause

`Expire.rule` intentionally returns `None` so `sys-firewall` receives only `0000 = action=accept` with no expiration metadata. Revocation depends entirely on `qubesd` scheduling `loop.call_later(expire_when.total_seconds(), self._expire_rules)` — which only happens inside `Firewall.save()` (`qubes/firewall.py:554-560`). Neither `Firewall.load()` (used at `qubesd` startup/reboot) nor `Firewall.clone()` (used when creating a DispVM) schedules `_expire_rules()`. Once the timestamp passes without `_expire_rules()` firing, `NetVMMixin` never receives a `firewall-changed` event to refresh `/qubes-firewall/<ip>/` in `sys-firewall`, while `Rule.api_rule` immediately starts returning `None`, causing `qvm-firewall` and Qube Settings to hide the still-enforced `accept` rule.

### Verified fix status (`11319` replaces withdrawn Patch 03)

The previously proposed [`03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch) remains **WITHDRAWN — DO NOT APPLY** (because `vm.firewall` is lazy-loaded, scheduling `_expire_rules()` only inside `Firewall.load()` missed running VMs across `qubesd` restarts). Its verified replacements [`11319-qubes-core-admin-firewall-expire-reload-main.patch`](../../patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-main.patch) (which stacks on `11317c` + `11318` on `qubes-core-admin` `main` `da440b65e2` since the 7 December 2026 lint clean-up) and [`r43`](../../patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch) (which since the 9 December 2026 lint clean-up applies after `11318-qubes-core-admin-dispvm-firewall-r43.patch` on `release4.3` `16d5a73334`) implement the `domain-load` + `Firewall.clone()` resync for both pending and already-expired `expire=` rules (without touching VMs lacking `expire=`), pass pre-expiry and already-expired regression tests, and had their earlier 3 December `release4.3` revision verified live on Qubes OS 4.3.2 in [Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt) (the 9 December lint-reformatted `release4.3` revision is container unit-tested).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3 / Admin API / Pillow PNG logic — `PC_CONTROLLED = 0` on tested paths and `0` command executions both pre-fix and post-fix)
- **What the proof shows:** In plain English: these `qubesd`, disposable-firewall, backup-restore, `qmemman`, and app-icon bugs live in Python 3 logic and XML/tag state, so they do not perform native memory writes on the tested Python/shell paths (`PC_CONTROLLED = 0` observed) or hijack `RIP`. `py_ast_boundary_check.py` across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC) confirms **`0` `ctypes` pointer writes, `0` `eval`/`exec`/`compile`, `0` `pickle`/`marshal`, and `0` guest-interpolated `shell=True` calls**, while obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`) confirm Jinja2 `autoescape=True` SSTI immunity, `lxml` external-entity (`XXE`) rejection, and `.bashrc`/`/proc/self/mem` symlink rejection in `appicons_create` (`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0` pre & post).
- **Proof artifacts & recorded trace:** [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) (JSON verdict: [`lane-13-core-admin-restore-dispvm.json`](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
  ```

