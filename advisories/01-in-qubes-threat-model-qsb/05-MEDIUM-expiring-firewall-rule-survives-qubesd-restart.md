# An expired temporary firewall rule stays active after qubesd restarts

A compromised qube with temporary network access keeps that access after it should have ended. The trigger is a restart of the Qubes daemon `qubesd` before the temporary firewall rule expires. The code suggests that a reboot has the same effect if the qube starts again before the rule expires, but the live tests restarted only `qubesd`. The rule then stays active in `sys-firewall` indefinitely, while `qvm-firewall` and Qube Settings show only your restrictive rules. The attacker controls only the qube. The firewall is enforced outside the qube, in its net qube (`sys-firewall` by default), with rules that you set in dom0. A live test on Qubes OS 4.3.2 restarted `qubesd` while a 20-second rule was active. After a 25-second wait the rule had expired and `qvm-firewall` listed only `0 drop`, but the qube still got 2 of 2 ping replies.

## What to do

No official update contains the fix yet. If you use temporary rules, make `qubesd` save the rules and push them to `sys-firewall` again. Temporary rules are rules with `expire=`, such as `qvm-firewall <vm> add --before 0 accept expire=+600`. The button "Allow full access for X min" in Qube Settings creates one too.

The commands on this page assume that the qube's net qube is `sys-firewall`. If it is another qube, replace `sys-firewall` in them with the name that `qvm-prefs <vm> netvm` prints. Run these commands after any `qubesd` restart or reboot, and when you expect the temporary window to have ended:

```bash
# In dom0, trigger a firewall save/reload without changing your intended rules:
qvm-firewall <vm> add drop
qvm-firewall <vm> del --rule-no <index-of-added-drop-rule>

# Verify sys-firewall QubesDB no longer holds the expired accept rule:
IP=$(qvm-prefs <vm> ip)
qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$IP/"
```

Avoid restarting `qubesd` while temporary rules are active. Installing an update of `qubes-core-dom0` restarts it. If a restart happened anyway, save the rules again with the commands above. Saving also schedules the expiration again. `qvm-firewall --reload <vm>` only pushes the rules that have not expired to `sys-firewall`, so it helps only after the temporary rule has expired.

For a named disposable, check first with `qvm-firewall <vm> list` that its intended rules are still there. A restart can replace the rules that it inherited from its disposable template with `accept`, as [04-HIGH](04-HIGH-named-disposable-loses-inherited-firewall.md) describes. If that happened, set the rules again instead of saving them.

### Am I affected?

This read-only check in dom0 compares two views of a running qube: what `qvm-firewall` reports, and what `sys-firewall` enforces according to its QubesDB. It also searches the files `/var/lib/qubes/appvms/*/firewall.xml` for `name="expire"`:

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

The first view may show `0 drop`, or your allowlist, while the second shows `0000 = action=accept`. That qube then has a stale expired rule that is still active in `sys-firewall`. The search can miss temporary rules that exist only in memory or in other qube directories.

No advisory in this repository is an official Qubes Security Bulletin.

| At a glance | Details |
|---|---|
| Affected | `qubes-core-dom0-4.3.53-1.fc41.noarch`, tested live on Qubes OS 4.3.2. Upstream `qubes-core-admin` at `afb194637fe5` has the same code. |
| Upstream status, checked 18 December 2026 | [`qubes-issues#11319`][issue] is open. The pull request [`qubes-core-admin#999`][pr999] is open. The maintainer requested changes on 11 December. The revision of 15 December, with a [question to the maintainer][pr999q] about the design, waits for his answer. |
| Fix | The upstream pull request, and patches in this repository that need earlier patches first: two on `main`, one on `release4.3`. Both are described under "The fix". |
| Rating in this repository | MEDIUM |

## Who is affected, and why it is in the threat model

Qubes OS lets you give a firewalled qube short-lived network access. You can click "Allow full access for 5 min" in Qube Settings -> Firewall, or run `qvm-firewall <vm> add --before 0 accept expire=+300`. You are affected if you use such rules and `qubesd` restarts while one is active. A disposable is affected too if it is created from a disposable template while a temporary rule of that template is active.

The qube keeps network access past the deadline that you set in dom0, and neither Qube Settings nor `qvm-firewall` shows that access. This occurs in a default installation of Qubes OS 4.3.2. That puts it inside the Qubes threat model.

## What happens, step by step

`sys-firewall` itself never receives the expiration timestamp. It relies completely on a timer in the memory of `qubesd` in dom0.

1. `qubesd` restarts before the timer expires, for example during a routine update of `qubes-core-dom0`. The timer existed only in the memory of the old process. The new process reads `firewall.xml` only when something first uses the firewall of the qube, and that load doesn't schedule the expiration callback either. The code suggests that a reboot has the same effect if the qube starts again before the deadline. A reboot was not tested live.
2. The deadline passes. `sys-firewall` is never notified and keeps `0000 = action=accept` active indefinitely, also across normal traffic.
3. You check the qube's firewall with `qvm-firewall <vm> list` or Qube Settings. Both tools filter out expired rules before display. They show only `0 drop`, or your allowlist, and hide that `sys-firewall` still allows full access.

Disposables are hit by the same defect. A disposable may be created from a disposable template while a temporary rule is active. `Firewall.clone()` then copies the expiring rule and does not schedule `_expire_rules()`. That leaves `action=accept` open for the lifetime of the disposable.

## What was shown, and what was not

| Claim | State of the evidence |
|---|---|
| The expired rule still passes traffic after the restart | Shown live ([Trace 11][trace11]). After the restart and a 25-second wait, the 20-second rule had expired and `qvm-firewall` displayed only `0 drop`. The QubesDB of `sys-firewall` still held `0000 = action=accept`, and the ping succeeded with 2/2 replies and 0% packet loss. |
| Saving the rules again ends the access | Shown live ([Trace 11][trace11]). The QubesDB of `sys-firewall` changed to `0000 = action=drop`, and `ping` was blocked at once: 0/2, 100% packet loss, `Packet filtered`. |
| Loading the rules omits the timer | Verified by the unit test [`test_invariants.py`][unit]. |
| Cloning the rules omits the timer | Verified in the source. |
| A disposable keeps the access of a copied rule | First observed live before any fix, on 5 December 2026 at 23:55 UTC (step 3 of [Trace 41][trace41]). A disposable was preloaded while a temporary `accept expire=+100` rule was active on its template. After the deadline it still sent both `ping` echo requests out through `sys-net`, on stock `qubes-core-dom0-4.3.53`. |
| A named disposable keeps the access too | Shown live on the stock package in both stock runs of the [proof folder][proof999], on 14 December 2026: 3 of 3 pings passed 8 s after the ICMP rule expired. |
| This repository's patch fixes the restart case | Shown live on Qubes OS 4.3.2 ([Trace 28][trace28]) on 3 December 2026, with the earlier `release4.3` revision of the patch, which still applied on its own. The current revision of 9 December, reformatted for lint and dependent on `11318`, was unit-tested in a container and not run live. |
| This repository's patch fixes the disposable case | Unit-tested only. This was not tested live for a disposable. |
| The change of the upstream pull request fixes both cases | Shown live on Qubes OS 4.3.2, for the restart and for a named disposable, with a backport of the change to 4.3.53 ([proof folder][proof999]). "The fix" says which revision ran. |

## Evidence

| Tested on | Version |
|---|---|
| Environment | Qubes OS 4.3.2 in the main lab of this audit, where Qubes runs as a KVM virtual machine |
| Repositories | `latest + security-testing` |
| dom0 | `qubes-core-dom0-4.3.53-1.fc41` |
| Template of the qubes | `qubes-core-agent-4.3.48-1.fc44` |

### The live test

The test qube is `personal`. It got `accept expire=+20` above `drop`. Then `systemctl restart qubesd` ran before the deadline, and the test waited 25 seconds so that the deadline passed. Three checks followed. The first was `qvm-firewall personal list`. The second read the QubesDB of `sys-firewall`. The third was `ping -c 2 -W 2 -n 10.0.2.2` from the qube.

<details>
<summary>Trace 11: the rule is listed as gone but still passes pings after the restart; saving the rules again blocks them (47 lines)</summary>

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

</details>

The full trace is [`11-live-expiring-firewall-rule-survives-qubesd-restart.txt`](../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt).

### The unit test

[`test_invariants.py`][unit] reproduces the missing timer on stock code, for rules that `qubesd` loads from disk. The test is `test_2_firewall_expire_timer_dropped_on_load_and_clone`. Despite its name, it doesn't copy rules into a disposable.

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py
```

A historical result exists for the old combined patch, which is withdrawn and is not a verified fix. It is in [`verification.log`](../../patches/third-pass/verification.log) and refers to [`03-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch). That patch applied cleanly to commit `afb194637fe5`. Both `git apply --check` and `git am` passed. The file under that name is now a placeholder without a diff, and the original is kept as [`03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch`](../../patches/third-pass/withdrawn/03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch).

- The test `test_02_h05a_02_firewall_expire_timer_rescheduled_on_load_and_clone` failed before the fix with `rc=1`. It passed after the fix with `rc=0`.
- The upstream suite `qubes.tests.firewall` passed, 55/55.

## Why it happens

`Expire.rule` intentionally returns `None`. So `sys-firewall` receives only `0000 = action=accept`, with no expiration metadata. Revoking the rule depends entirely on a timer that `qubesd` schedules with `loop.call_later(expire_when.total_seconds(), self._expire_rules)`. That call happens only inside `Firewall.save()`, at `qubes/firewall.py:554-560`.

Two other functions do not schedule `_expire_rules()`. One is `Firewall.load()`. It runs when the new `qubesd` first uses the firewall of a qube, for example when the qube starts after a reboot or when `qvm-firewall` reads its rules. The other is `Firewall.clone()` at `qubes/firewall.py:469-483`, which runs when a disposable is created.

The timestamp then passes and the callback has not fired. `NetVMMixin` never receives a `firewall-changed` event. So nothing refreshes `/qubes-firewall/<ip>/` in `sys-firewall`. At the same moment `Rule.api_rule` starts returning `None`. That makes `qvm-firewall` and Qube Settings hide the `accept` rule that is still enforced.

<details>
<summary>Code locations in qubes-core-admin and qubes-core-agent-linux</summary>

- `qubes-core-admin/qubes/firewall.py:224-244`: `Expire.rule` returns `None`, so `expire=` is never serialized into the QubesDB of `sys-firewall`.
- `qubes-core-admin/qubes/firewall.py:386-400`: `Rule.api_rule` returns `None` once `self.expire.expired` is `True`. That hides expired rules from `admin.vm.firewall.Get`, from `qvm-firewall` and from Qube Settings.
- `qubes-core-admin/qubes/firewall.py:469-516`: `Firewall.clone()`, `Firewall.load()`, `Firewall.load_v2()` and `Firewall._expire_rules()`.
- `qubes-core-admin/qubes/firewall.py:517-560`: `Firewall.save()`. Line `560` is the only call site of `loop.call_later(expire_when.total_seconds(), self._expire_rules)`. In the live `4.3.53` it is line `640`.
- `qubes-core-agent-linux/qubesagent/firewall.py` contains zero references to `expire`. Enforcement depends 100% on `qubesd` firing `firewall-changed`.

</details>

## The fix

### The pull request upstream

[`qubes-core-admin#999`][pr999] makes `qubesd` start the expiry timer when it loads the rules from disk and when it copies them into a new disposable. When `qubesd` starts, it now also loads the firewall of every qube. The change was tested on Qubes OS 4.3.2 as a backport to 4.3.53, in an installed `qubes-core-dom0` package. That package came from an earlier revision of the backport. The two changed files that `qubesd` runs are identical in that revision and in the final backport.

The final backport adds and removes the same lines as the [commit for `main`](../../proofs/QubesOS__qubes-core-admin__999/0001-firewall-schedule-rule-expiry-on-load-and-clone.patch) in the proof folder. The branch for `main` was not run live. The [proof folder][proof999] in this repository records the runs before and after the change, and compares the two revisions.

On 15 December 2026 the pull request was replaced by one smaller commit, `31f2251218f7`, with the same added and removed lines as that commit for `main`. A [question to the maintainer][pr999q] about the design came with it. Since 16 December 2026 the pull request has three commits, with head `641d76b6963e`. The first makes an existing test run the expiry timer, the second is the fix, and the third adds tests that fail without it. The final tree is identical to that of `31f2251218f7`, so the code that `qubesd` runs is unchanged. The [record of the split][proof999c] has the results of the repository's CI commands on each commit.

### The patches in this repository

The patch is available for `main` and `release4.3`:

- [`11319-qubes-core-admin-firewall-expire-reload-main.patch`](../../patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-main.patch)
- [`11319-qubes-core-admin-firewall-expire-reload-r43.patch`](../../patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch)

It resyncs past and future temporary rules on `domain-load` and in `Firewall.clone()`. It covers both pending and already-expired rules, and it does not touch qubes that have no `expire=` rule. It passes regression tests for the cases before expiry and after expiry. For a disposable, the copied rule gets its own timer. Only the unit test `test_003_clone_schedules_expiration` covers that part.

Neither file applies on its own any more. The [patch notes](../../patches/verified/core-python/README.md) have the index and the logs.

| Branch | Apply first |
|---|---|
| `main` at `da440b65e2` | `11317c` and `11318`, since the lint clean-up of 7 December 2026 |
| `release4.3` at `16d5a73334` | `11318-qubes-core-admin-dispvm-firewall-r43.patch`, since the lint clean-up of 9 December 2026 |

The patch replaces the [withdrawn combined patch 03](../../patches/third-pass/03-qubes-core-admin-firewall-restore-devices.patch), which must not be applied. `vm.firewall` is loaded lazily. Patch 03 scheduled the callback only inside `Firewall.load()`. That missed running qubes across `qubesd` restarts.

## Code execution: what was checked

The tests showed no code execution. The proof covers this bug together with other bugs in the same Python code of dom0: in `qubesd`, the disposable firewall, backup restore, `qmemman` and the app icons. They live in Python 3 logic and in XML and tag state. On the tested Python and shell paths they perform no native memory writes and don't hijack the instruction pointer. The analysis classifies them as Class A2: memory-safe Python 3, Admin API and Pillow PNG logic. It observed `PC_CONTROLLED = 0` on the tested paths and `0` command executions, before and after the fixes.

<details>
<summary>What the analysis checked</summary>

`py_ast_boundary_check.py` ran across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC). It confirms:

- `0` `ctypes` pointer writes
- `0` uses of `eval`, `exec` or `compile`
- `0` uses of `pickle` or `marshal`
- `0` calls with `shell=True` that interpolate guest data

[Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) covers the unusual mechanisms `M10` and `M11`. In its tests, the Jinja2 environment of `qubesd` (`autoescape=True`) rendered a template expression as plain text, so the injection attempt (SSTI) did nothing there. The `lxml` parser it tested rejected external entities (`XXE`). `appicons_create` rejected symlinks to `.bashrc` and to `/proc/self/mem`.

`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0`, before and after the fixes.

</details>

The [proof notes](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) come with a [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json). The [proof index](../../verification/pc-control-proofs/README.md) has the matrix of unusual mechanisms `M1` to `M12`. [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt) is the recorded run.

To run the proof from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

## References

| Item | Where |
|---|---|
| Live test before the fix | [Trace 11][trace11] ([`.cast`][cast11]) |
| Live test after the fix | [Trace 28][trace28] |
| Live observation on a disposable | [Trace 41][trace41] |
| Live test of the pull request | [proof folder][proof999] |
| Unit test | [`test_invariants.py`][unit] |
| First report of the finding | [hunt result][hunt] |
| Verifier from the opposite model family | [verdict][verdict]: `CONFIRMED_QSB`, `MEDIUM` |
| Ledger | [third-pass ledger][ledger] |

[issue]: https://github.com/QubesOS/qubes-issues/issues/11319
[pr999]: https://github.com/QubesOS/qubes-core-admin/pull/999
[pr999q]: https://github.com/QubesOS/qubes-core-admin/pull/999#issuecomment-7736512086
[proof999]: ../../proofs/QubesOS__qubes-core-admin__999/README.md
[proof999c]: ../../proofs/QubesOS__qubes-core-admin__999-commits/README.md
[trace11]: ../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt
[cast11]: ../../traces/11-live-expiring-firewall-rule-survives-qubesd-restart.cast
[trace28]: ../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt
[trace41]: ../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt
[unit]: ../../reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py
[hunt]: ../../verification/adversarial-review/third-pass/h05a-admin-fw-api-result.json
[verdict]: ../../verification/adversarial-review/third-pass/v05a-admin-fw-api-verdict.json
[ledger]: ../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md

Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier. The [third-pass ledger][ledger] records this pairing, with Claude Fable 5.2 or Opus 5.5 on one side and Gemini 4 Carbon or 4 Neon on the other. The ledger does not record which model did which step. The [proof folder of the pull request][proof999] credits Gemini 4 Carbon with the finding and lists the models it recorded for verification, the patch, the reviews, the logs and the text. Text by Claude Fable 5.2, with edits by Claude Fable 5.1 and Claude Opus 5.5. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.
