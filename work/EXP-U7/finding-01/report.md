# Finding 01: any qube can stall qubesd with one `qubes.FeaturesRequest` call

Status: confirmed live on bare-metal Qubes OS 4.3.2 (perf3bm), fix tested live before and after. Not posted anywhere.

## What breaks

Any running qube, including a disposable, can make `qubesd` in dom0 stop answering for as long as it likes. It writes many entries under `/features-request/` in its own QubesDB and calls `qubes.FeaturesRequest`, which the shipped policy allows for every qube. While dom0 handles the request, nothing else that needs `qubesd` works: other qubes' qrexec calls wait, and so do `qvm-*` tools and the tray widgets. The entries also stay as features of the calling qube in `qubes.xml`.

This is an availability bug. Nothing is read or changed across qubes. Qubes does not treat denial of service as a security issue, so this is a `[bug:low]` candidate, not a security bulletin.

## Measured on stock `qubes-core-dom0-4.3.53-1.fc41`

The caller is an unprivileged process (user `user`, no root) in a throwaway AppVM based on `fedora-44-xfce`, no network.

| Entries the qube wrote | `qubes.FeaturesRequest` took | Longest wait of an unrelated `qubesd` call | `qubes.xml` after |
|---|---|---|---|
| 500 | 0.53 s | 0.81 s | 59 KB (was 31 KB) |
| 5,000 | 2.85 s | 2.33 s | 321 KB |
| 20,000 | 7.36 s | 7.36 s | 1.19 MB |
| 60,000 (three runs of 20,000 left in the qube's QubesDB) | 24.60 s | see next line | 3.50 MB |

During the 60,000-entry request a second, unrelated qube was calling `qrexec-client-vm dom0 qubes.GetRandomizedTime` five times a second. Its calls normally take 22 ms. One of them took 24,150 ms.

The cost grows in a straight line, about 0.4 ms per entry. Writing the entries is cheap for the qube (20,000 entries in under a second). QubesDB has no cap on the number of entries (that part is already known, tracker advisory 06 and `qubes-core-qubesdb#88`), so a qube can ask for minutes of stall and repeat it.

The lasting cost after the request is small: with 20,000 features on one qube, a `qubesd` save took 0.17 to 0.23 s and `qubesd` used 63 MB. Removing the qube removes the features.

## Why it happens

`qubes/api/misc.py`, `qubes_features_request()` (lines 35 to 69 in 4.3.53; the same code is on `main` at `d6f47cb4`):

```python
keys = self.src.untrusted_qdb.list(prefix)
untrusted_features = {
    key[len(prefix):]: self.src.untrusted_qdb.read(key).decode("ascii", errors="strict")
    for key in keys
}
```

There is no limit on `len(keys)`. Each key costs one synchronous QubesDB read inside the `qubesd` event loop. Then `qubes/ext/supported_features.py`, `supported_rpc()` (lines 76 to 106 in 4.3.53) stores every `supported-rpc.*` entry with value `1` as a feature of the calling qube. That handler has no "ignore template-based qubes" check, on purpose (commit `dbf1bc19`, qubes-issues#8051: each qube announces the services in its private volume), so AppVMs and disposables reach it. Each stored feature fires two events and ends up in `qubes.xml`.

The policy line that lets every qube call it is `/etc/qubes/policy.d/90-default.policy:25`: `qubes.FeaturesRequest * @anyvm dom0 allow`.

## Who is affected

Every Qubes OS 4.3 install in its default configuration. The attacker is any compromised qube. No user action is needed. Qubes 4.2 has the same `supported_rpc()` handler (added in February 2023); not tested there.

## Reproduce

Scripts are in `poc/`. In dom0, with a throwaway qube `e2e-u7-a`:

```
qvm-run -p -u user e2e-u7-a 'cat > /home/user/f1_vm_flood.py' < f1_vm_flood.py
./f1_dom0_run.sh e2e-u7-a 20000
```

Verbatim output of that run on perf3bm (`poc/traces/run-20000.log`):

```
== host perf3bm boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date 2026-12-12T15:32:53Z
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-db-dom0-4.3.3-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
== qube: e2e-u7-a|AppVM|fedora-44-xfce|Running
== policy rule that lets every qube call it:
25:qubes.FeaturesRequest   *           @anyvm	        dom0	    allow
== before: qubes.xml bytes 310284, features on e2e-u7-a: 5001, supported-rpc.*: 5000
== in the qube (user 'user', no root): python3 f1_vm_flood.py 20000
entries=20000 qubesdb_write_s=0.90 features_request_rc=0 features_request_s=7.36
== unrelated qubesd call (admin.vm.List dom0) latency during the run: max 7.362617222s, median .163919184s, samples 10
== after: qubes.xml bytes 1188313, features on e2e-u7-a: 20001, supported-rpc.*: 20000
```

Effect on a second qube (`poc/traces/cross-20000.log`, `./f1_cross.sh e2e-u7-a e2e-u7-b 20000 c`):

```
== victim e2e-u7-b times 'qrexec-client-vm dom0 qubes.GetRandomizedTime' 5x per second; attacker e2e-u7-a sends 20000 new entries
== 15:48:34 attacker starts
entries=20000 qubesdb_write_s=4.75 features_request_rc=0 features_request_s=24.60
== 15:49:04 attacker done
== victim calls: 65 samples; median 22 ms; slowest:
15:49:08 call_ms=76 rc=0
15:49:04 call_ms=119 rc=0
15:48:39 call_ms=24150 rc=0
== supported-rpc.* on e2e-u7-a now: 60000; qubes.xml bytes 3495877
```

Honest notes on this trace: the qube's QubesDB still held the 40,000 entries of the two earlier runs, so this request carried 60,000 entries. Another test of this lane (finding 02) was running on the host at the same time, which explains the slower QubesDB writes.

## Fix

Refuse a request with more than 1024 entries before reading any value. A stock `fedora-44-xfce` template has 90 features in total, 45 of them `supported-rpc.*`, so 1024 leaves a wide margin. The check sits next to the existing value check and uses the same `enforce()` helper.

```diff
+# A template announces about a hundred entries; a qube can write any
+# number of them into its QubesDB.
+MAX_FEATURES_REQUEST = 1024
 ...
         keys = self.src.untrusted_qdb.list(prefix)
+        self.enforce(len(keys) <= MAX_FEATURES_REQUEST)
```

Patches: `patch/qubes-core-admin-main-d6f47cb4-features-request-limit.patch`, `patch/qubes-core-admin-release4.3-271eeb6a-features-request-limit.patch` and the same change on the `v4.3.53` tag (the files that were swapped in for the live test). On `main`, `enforce()` takes a reason, so the main patch passes one.

With the cap, a second call can still replace up to 1024 `supported-rpc.*` features with 1024 others, which costs well under a second. The cap does not limit `qubes.NotifyTools`, which reads five fixed keys.

What the fix does not do: it does not cap QubesDB itself (tracker advisory 06 covers that), and `qubesd` still lists the keys, which takes QubesDB one request.

### After the fix, live on perf3bm

The three patched files were copied over the stock 4.3.53 files inside `flock /root/e2e/LOCK`, `qubesd` was restarted, and the same request was sent again (`poc/traces/swap-run.log`):

```
== 2026-12-12T16:18:01Z ##### finding-01 AFTER: same request from e2e-u7-a (its QubesDB still holds 60000 entries)
== 16:18:06 attacker starts
entries=20000 qubesdb_write_s=8.15 features_request_rc=1 features_request_s=0.34
== 16:18:15 attacker done
== victim calls: 75 samples; median 26 ms; slowest:
16:18:04 call_ms=59 rc=0
16:18:04 call_ms=61 rc=0
16:18:05 call_ms=61 rc=0
== supported-rpc.* on e2e-u7-a now: 60000; qubes.xml bytes 3499099
== 2026-12-12T16:18:37Z ##### finding-01 regression: a small request (3 entries) from e2e-u7-b
features_request_rc=0
== 2026-12-12T16:18:38Z supported-rpc.* on e2e-u7-b: supported-rpc.u7ok.3 1;supported-rpc.u7ok.1 1;supported-rpc.u7ok.2 1;
```

The request is refused in 0.34 s, the second qube's calls stay at their normal speed, and a normal small request still works. (The 60,000 features in the last line are the ones stored before the fix; the refused request added none.)

### Unit tests

Two new tests in `qubes/tests/api_misc.py` (1025 entries are refused before any value is read; 1024 are accepted). Run in the Fedora 43 CI container with Python 3.14 (`patch/unit-tests-before-after.log`, recipe in `patch/admin-tests2.sh` and `patch/run-unit.sh`):

| Branch | New tests on unpatched code | With the fix |
|---|---|---|
| `main` `d6f47cb4` | `test_004` and `test_005` fail | 70 passed |
| `release4.3` `271eeb6a` | `test_004` and `test_005` fail | 48 passed, 1 skipped |

(The counts include the tests of finding 02, which were run in the same call.)

## What was not tested

- A template or standalone qube sending a real post-install request with the fix in place. A stock template sends about 90 entries, far below the cap; the live regression used 3 entries from an AppVM.
- Qubes 4.2.
- More than 60,000 entries. The numbers above are linear up to there.
- The package was not rebuilt as an RPM. The live test swapped the three Python files of the installed 4.3.53 package and restored them afterwards (sha256 of all three back to stock; `rpm -V` lists none of them).

## Duplicate check

- Tracker advisories 01 to 65, `docs/`, `proofs/`: no mention of a `qubes.FeaturesRequest` entry limit or of `supported-rpc` (the only hits for `supported-rpc` are unrelated review notes). Advisory 06 covers the missing entry cap in `qubesdb-daemon` (dom0 memory), not `qubesd`.
- Upstream: GitHub search in `QubesOS/qubes-issues` and `QubesOS/qubes-core-admin` for `FeaturesRequest`, `"supported-rpc"` and `"features-request" limit` (12 December 2026) shows the non-ASCII fixes (#11227, #11306, core-admin#933, #996) and nothing about the number of entries. `main` at `d6f47cb4` still has no limit.

## Suggested route

One small PR on `QubesOS/qubes-core-admin` (`api: limit the number of entries in qubes.FeaturesRequest [bug:low]`), with the traces above. A short qubes-issues ticket is only needed if the maintainers want one (Minor bug template).
