# Batch 10: what the saved tests show

Two entries support distinct local correctness findings: the kernel directory check (#3) and the device identity round trip (#7). Four need evidence outside the fixture. Two belong with earlier notes, one shows only parser behavior, and one reports an expected result as a defect.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0044-03 | refuted | ungraded | source+log | source+log | yes | In-memory policy and synthetic domain map | none | Both test suites expect the different matches. |
| Q44-G-0046-01 | duplicate | ungraded | source+log | source+log | partial | Local PolicyAdmin and temporary include files | EXP-U17-02 | Nested write check names the wrong file. |
| Q44-G-0090-02 | confirmed-source | [bug:low] | source+log | source+log | yes | Direct default-kernel validation with a temporary kernel root | none | Existence check only, not a property change or boot. |
| Q44-G-0074-01 | needs-live-verification | ungraded | source+log | absent | partial | Sender loop with pipe input and socketpair output | none | Six field triples matched, not six observed device effects. |
| Q44-G-0086-02 | needs-live-verification | ungraded | source+log | source+log | partial | FakeVM and separately supplied shell arguments | none | Printed block matches; executed block calls a recorder. |
| Q44-G-0094-03 | confirmed-source | [bug:low] | source+log | source+log | yes | Core-admin wire round trip with seven literal underscores | secondary Q44-G-0095-01 only: Q44-G-0094-01 / U2-01 | Identity mismatch only; wildcard strings do not prove an assertion failed. |
| Q44-G-0095-03 | code-note | ungraded | source+log | source+log | partial | Manual assignment deserialized against a fake domain map | none | Lookup observed; manual mode fails before collection insertion. |
| Q44-G-0101-04 | needs-live-verification | ungraded | source+log | source+log | partial | Query shim holds the response until a PTY is recycled | none | Forced ordering, no lock ownership measurement. |
| Q44-G-0053-04 | duplicate | ungraded | source+log | source-only | yes | Assertion-enabled client reuses a handle after a failed list | audit/phase1/qubesdb.md §6 | New client regression evidence for known framing and assertion handling. |
| Q44-G-0039-02 | needs-live-verification | ungraded | source+log | source-only | partial | Direct I/O library call with simulated transport, pipes and timed child | none | Return marker and PID existence are not cleanup or parentage checks. |

## How to read the evidence

`source+log` means the cited source was checked and the batch log identifies that tree. `source-only` means matching relevant source but no separate run in the log. `absent` means no checkout. These are not claims about installed packages. `yes` under `harness_valid` applies only to the narrow observation in the note; `partial` means the setup or measurement substitutes for a material part of the stated result.

In `VERDICTS.tsv`, `affected` refers to the **local defect**, not source availability. `yes` includes previously recorded defects and identical source where noted. `no` means the alleged defect contradicts an explicit test expectation. `unknown` means the evidence does not establish a defect for that release. No live impact was assessed.

Source pins under `<lanes>/qubeswave/trees/` matched `RESULTS.md` (r44 / r43): `qubes-core-qrexec` b36b251 / 205db68, `qubes-core-admin` f4313e5 / d092db8, `qubes-core-qubesdb` ec6e829 / ec6e829, `qubes-vmm-xen-stubdom-linux` 33cfacf / 45b6b86, `qubes-app-linux-input-proxy` 7d6ceb8 / absent. No tracked changes appeared in those checkouts.

I compared the ten fenced excerpts against `<lanes>/QUBES-HARNESS-BATCH10/work/` in order. **73 of 88 lines match literally.** The 15 others are four shortened lines each in #2 and #3, one condensed compiler line each in #5, #11 and #12, and four shortened diagnostic prefixes in #12. The heading “Verbatim” is inaccurate. The C logs show no compiler warnings or sanitizer reports, but #11 records two assertion failures. A successful parent exit does not establish that its children succeeded.

I searched `<lanes>/qubeswave/history.tsv` and the local `ref/tracker/` snapshot at `8ec844348` by ID, function, symptom and related terminology, including `advisories/`, `audit/phase1/`, `audit/phase2/`, `audit/tcb/`, `work/`, `patches/`, `verification/`, `docs/` and `proofs/`. `none` means no equivalent finding located, not proof of novelty. A new test for the same recorded failure counts as a duplicate; a shared filename or symptom alone does not. Entries #4 and #10 were excluded. The secondary ID in #7 is not an eleventh row.

## Entry notes

Source line pairs below are r44 / r43. `hNN` denotes the matching script and log in `work/`. Tracker references are relative to `ref/tracker/`.

### 1. Q44-G-0044-03

`h01.log:1–13,15–27` agrees with `qrexec/policy/parser.py:558–566,582–590 / 547–555,571–579`. The defect interpretation is refuted, not the output. `test_100_match_single` explicitly expects both false results for the token and both true results for the name (`qrexec/tests/policy/parser.py:614–617 / qrexec/tests/policy_parser.py:616–619`). The fixture constructs domain records and stops at policy resolution. It tests no `ask` rule or execution. Its file scan includes editor tests and cannot establish installed defaults.

### 2. Q44-G-0046-01

`h02.log:4–13,17–26` matches the earlier `work/EXP-U17/SUMMARY.md:8,20` and `proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md`. `parser.py:2129–2135 / 2095–2101` resolves the includes; `policy/admin.py:325–333 / 293–301` explains the different exception names. The fixture uses real temporary files and five-field rules despite its `4COL` labels. Its line 69 checks `my-inc.policy`, not `include/my-inc`. The four-rule reload covers several accumulated writes, not an isolated check of that nested write.

### 3. Q44-G-0090-02

`h03.log:2–15,17–30` agrees with `qubes/app.py:988–1012 / 711–735`. The default property has no setter but does have a pre-set validator (`2139–2143 / 1838–1842`). The fixture changes the base directory, uses placeholder files and a dummy property lookup, then computes `resolved` itself. The helper accepts the two outside directories containing `vmlinuz`. The separate VM setter (`qubes/vm/qubesvm.py:69–81` in both) rejects slashes; both dot values fail subsequent validation here. The older generalization in `verification/full-tcb-proof-2026-12-10/entry_points/track-06-entry-points.json:170` does not describe this distinction.

### 5. Q44-G-0074-01

`h05.log:1–13` shows an r44 build with renamed `main`. It calls `process_events` directly (`src/input-proxy-sender.c:97–143`), omitting device open, grab, capability exchange, mask and release (`149–201`). All six type/code/value comparisons pass. `exact_verbatim` does not compare timestamps, and the final return checks only the count. The r44 `version` file says `1.0.47`; `audit/tcb/historical-qsb-gap-components.md:151–153` names a different commit, `6a517c4`, and describes receiver checks. Neither establishes r43 sender parity.

### 6. Q44-G-0086-02

`h06.log:10–19,35–44` matches `rootfs/init:139–148` in both trees. The fixture copies the character set from `qubes/api/misc.py:69 / 61` rather than calling that API. It invokes `CoreFeatures` on a dictionary-backed `FakeVM`, not a `StandaloneVM`. Separate hand-written `dm_args` feed a foreground fragment without the original background wrapper or `set -e`. Line 76 replaces `qemu-ifup` with a logger; line 102 imposes 0.8 seconds. The log records argument strings and timeouts, not a boot or interface change. `work/EXP-U16/covered-clean.md:212–214` is an inventory, not this test.

### 7. Q44-G-0094-03 with Q44-G-0095-01

`h07.log:2–7,14–19` shows a core-admin `DeviceInfo` round trip, not a USB backend or CLI run. Its constructed header matches `qubes/api/admin.py:1892–1917 / 1414–1438`. Both `device_protocol.py:550–558,631–658` decode seven underscores in the header; the unchanged body disagrees, yielding `UnknownDevice` at `1181–1204 / 1162–1185`. `_parse` builds `Port`, not the `AnyPort` used in the assertion control. `work/N2-core-fresh/review.md:87–101` covers argument encoding; `audit/tcb/historical-qsb-gap-components.md:83` covers spaces. The separate `_interfaces` override and direct hook call repeat `QUBES-HARNESS-BATCH1/RESULTS.md:14` and `work/EXP-U2/finding-01/report.md:28–32` (related: `history.tsv:433`).

### 8. Q44-G-0095-03

`h08.log:2–5,7–10` shows a real deserializer with a fake app, VMs and map. Its string lookup agrees with `VMCollection.__getitem__` (`qubes/app.py:815–835 / 538–558`). The setter is at `device_protocol.py:1445–1454 / 1435–1444`. `api/admin.py:2050–2068,2146–2160 / 1562–1580,1653–1667` loads device information first, then deserializes before the permission event. The fixture calls neither endpoint. `devices.py:279–283 / 250–253` rejects its manual mode before insertion. There is no save or reload. The earlier example in `work/ENTRY-ADMINAPI-20261217/FINDINGS.md:63` uses required mode.

### 9. Q44-G-0101-04

`h09.log:1–10` matches both runs of the identical `qubes-rpc/admin.vm.Console:4–22`. PTYs and `socat` are real, but the query shim waits for the replacement PTY before returning. The script has not yet read the result at that point. The fixture substitutes `sudo`, redirects real `flock` to a temporary directory and labels a directory listing `LOCK_FILES_HELD`. The second transcript includes terminal echo. Group `SIGKILL` skips the shell's exit trap. `work/EXP-U7/covered-clean.md:47` covers locking, not PTY reuse. No actual domain lifetime or timing was measured.

### 11. Q44-G-0053-04

`h11.log:4–12` adds two child aborts after a failed list and a subsequent read. `audit/phase1/qubesdb.md:112–138` already records the connected short-read state and the same read assertion. `patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch:151–159,243–253,268–310` also covers stale errno and response checks. Keep the interruption and list-to-read sequence as additional evidence. The copied POSIX handle matches `client/qdb-client.c:32–49`; a mock peer, timed signal and split writes replace daemon setup. Only r44 was built; both trees have identical `get_response`, `qdb_list` and `qdb_read` (`321–361,466–497,408`). No allocation failure, other next operation or daemon crash was tested.

### 12. Q44-G-0039-02

`h12.log:4–11` agrees with both trees' `libqrexec/remote.c:67,140` and `process_io.c:37–41,155–157,330–331,384–406`. Only r44 was built. The fixture implements `libvchan` over sockets and checks shared pipe flags. Its line 112 writes a return marker, not the cleanup in `daemon/qrexec-client.c:423–428`. The helper sleeps for different durations across cases; `kill(pid, 0)` does not check parentage or exclude a zombie. The default caller starts with PID zero (`daemon/qrexec-daemon-common.c:303–305`). Neither client ran. `work/EXP-U21/SUMMARY.md:11` describes a buffered-output hang, not this early exit.
