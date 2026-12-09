# Independent review of `lane-v2-rebase-stack-lint`: 20 replacement patch files

- **Reviewer:** `anthropic/claude-fable-5-2` (subagent), 9 December 2026, 02:44–04:18 UTC, on the `aws` lab host.
- **Reviewed:** the 20 files in `lane-v2-rebase-stack-lint/out/` and the statements about them in `SUMMARY.md` and `rebase-and-lint-matrix.md`, against the published files in `tracker/patches/verified/` and today's upstream heads.
- **Wrote only:** this folder (`review.md`, `logs/`, `scripts/`, `proposed/`, `work/`), plus five container images in the host's podman store. The lane folder, the tracker and `dom0` were not written to. One side effect on the repository mirrors is disclosed in section 7.
- **Kind of evidence:** `git am` replays, upstream's lint jobs, upstream's unit tests, and real `rpmbuild -bb` runs, all in containers. **No live Qubes test was run. Nothing here adds or changes a security claim.**
- **Still open:** the `gemini-4-carbon` half of the required dual review. This file is the Fable half only.
- **Round 2:** sections 1 to 8 are the round-1 review of `out/`. The corrected set in `v2-final/` was checked afterwards: **20 of 20 PASS**, see the addendum at the end.

## 1. Result

**15 of 20 files PASS. 5 need a change before they are published.** None of the five has a code bug in the documented stack. The problems are: one file that silently stopped working alone while published text says it works alone, two files that lost a property the tracker README promises, and two files that would overwrite the only fix that applies to the version users run today.

| # | File in `out/` | Verdict | Why |
|---|---|---|---|
| 1 | `core-python/11317a-…-tag-created-vm-with-r43.patch` | **PASS** | Adds the `%files` line and registers the test module. `rpmbuild` fails without it and passes with it. Upstream's loader now finds and passes 5 tests (0 before). |
| 2 | `core-python/11317c-…-duplicate-ip-firewall-r43.patch` | **PASS** | Two test names shortened, one comment re-wrapped. No code change. |
| 3 | `core-python/11318-…-dispvm-firewall-r43.patch` | **PASS** | Same code as the reviewed `main` twin; `has_firewall()` kept where `release4.3` still has it. Works alone and in the stack. |
| 4 | `core-python/11319-…-firewall-expire-reload-r43.patch` | **NEEDS-CHANGE** | Correct in the stack. But it now calls `Firewall.cancel_expire_timer()`, which only the new `11318-r43` adds. Alone it still applies with `git am` and then every `Firewall` object fails to load. The tracker README and a published advisory say it is standalone. Section 2.1. |
| 5 | `saturation/s5-…/qubes-core-admin-s5b-r43.patch` | **PASS** | One regular expression re-wrapped in commit 3/7. Same syntax tree. |
| 6 | `post-saturation/p6-…/qubes-core-admin-r43.patch` | **PASS** | Context lines only. Added and removed lines are identical to the published file. |
| 7 | `post-saturation/pass2-unified/qubes-core-admin-main.patch` | **PASS** | One `%files` line. `rpmbuild` fails without it and passes with it. |
| 8 | `post-saturation/pass2-unified/qubes-core-admin-r43.patch` | **PASS** | Same. Note: it now needs the new `11317a-r43` before it (fails cleanly otherwise). |
| 9 | `post-saturation/p6-…/qubes-core-agent-linux-main.patch` | **PASS** | One `%files` line. Applies alone and in the stack. Real `rpmbuild` passes at that commit. |
| 10 | `post-saturation/p6-…/qubes-core-agent-linux-r43.patch` | **PASS** | Same. |
| 11 | `post-saturation/pass2-unified/qubes-core-agent-linux-main.patch` | **NEEDS-CHANGE** (small) | The four new `%files` lines use P6's new line as context. The file no longer applies alone or before P6. The tracker README says it "commutes in either order" with P6. Section 2.2. |
| 12 | `post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch` | **NEEDS-CHANGE** (small) | Same. |
| 13 | `post-saturation/pass2-unified/qubes-mgmt-salt-dom0-update.patch` | **PASS** | Pure move of the test to `ci/` plus two message lines. Real `rpmbuild` fails before and passes after, on `main` and on `release4.3`. |
| 14 | `saturation/s6-…/qubes-app-linux-usb-proxy-main.patch` | **PASS** | Correct rebase onto v4.3.8. Dropping the `_serial` hunk loses nothing. Two optional notes in section 5. |
| 15 | `post-saturation/p5-…/qubes-app-linux-usb-proxy-main.patch` | **PASS** | Byte-identical to file 14. |
| 16 | `saturation/s6-…/qubes-app-linux-usb-proxy-r43.patch` | **NEEDS-CHANGE** (file name) | Content is file 14 and is correct for v4.3.8. But it would replace the published `-r43` file, which is the only one that applies to v4.3.6 and v4.3.7. The stable R4.3 repository ships 4.3.6 today. Section 2.3. |
| 17 | `post-saturation/p5-…/qubes-app-linux-usb-proxy-r43.patch` | **NEEDS-CHANGE** (file name) | Same. |
| 18 | `saturation/s6-…/qubes-core-qubesdb-main.patch` | **PASS** | One word of one commit message. Same `git patch-id`, same tree. |
| 19 | `saturation/s6-…/qubes-core-qubesdb-r43-v434.patch` | **PASS** | Same. |
| 20 | `saturation/s6-…/qubes-core-qubesdb-r43.patch` | **PASS** | Same. |

The verdicts are for these exact files (first 16 hex digits of the SHA-256; all 20 match `out/SHA256SUMS.txt`): 1 `8029278ea539c353`, 2 `fc9c9fa3f5641868`, 3 `b146805309c1ebc6`, 4 `6bac35739a161896`, 5 `0fdd0aa06c53e5ec`, 6 `faf888a3ea34d3d0`, 7 `1bf9f610215eb730`, 8 `6c489873ae43cf54`, 9 `a376318fcda5b3ae`, 10 `f512878de0aa23ae`, 11 `58638bd34d9c59ea`, 12 `c4641d5b6969e859`, 13 `ec7f49dbcc7611a8`, 14–17 `6803195947dbeec0`, 18–19 `e695a6acb9edc365`, 20 `b04ff4dd54e9cb51`.

The lane's main technical claims hold: both full `qubes-core-admin` stacks apply and add no lint message and no failing test at any commit, the three packaging failures are real, and their fixes work. Section 4 lists each claim with what I found, including two statements in `SUMMARY.md` that need rewording.

## 2. What has to change

### 2.1 `11319-…-r43.patch` can no longer be used alone, and published text says it can

**What happened.** To get rid of the lint messages, the lane replaced a tolerant `getattr(self, "_expire_timer", None)` block by a call to `self.cancel_expire_timer()`, as on `main`. That method is added by `11318`. So the new `11319-r43` needs the new `11318-r43` first.

**Why it matters.** `git am --whitespace=error`, `git am -3` and plain `patch -p1` all accept the new file on bare `release4.3`. The result is a tree where creating any `Firewall` object raises `AttributeError: 'Firewall' object has no attribute 'cancel_expire_timer'`. On `main` the same dependency is at least documented (the README says the `main` `11319` needs `11317c` and `11318` before it). For `release4.3` the published text says the opposite.

| Tree (all on `release4.3` `16d5a73334`) | `git am` | New failing upstream unit tests | New pylint messages |
|---|---|---:|---|
| published `11319-r43` alone | applies | 0 | 4 warnings, black 2 files (the known lint gap) |
| **`out/` `11319-r43` alone** | **applies** | **53** | 4, of which 2 are errors (`E1101 no-member`) |
| published `11318-r43` + `out/` `11319-r43` | **applies** | **62** | 14, of which 2 are errors |
| `out/` `11318-r43` + `out/` `11319-r43` | applies | 0 | 0 |
| full `out/` stack | applies | 0 | 0 |

The 53 failures are in `api_admin` (13), `app` (3), `firewall` (11), `vm.dispvm` (12), `vm.mix` (10) and `vm.qubesvm` (4). Logs: `logs/22-ca-ut.log`, `logs/23-ca-lint.log`, `logs/37-11319-alone.log`. This is unit-test evidence in a container, not a live test.

**Where the old promise is published** (text in the tracker, which this review did not change):

1. `patches/verified/core-python/README.md`, line 3: "`11319-qubes-core-admin-firewall-expire-reload-r43.patch` still applies standalone on `release4.3`".
2. `advisories/01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md`, line 3: "(standalone on `release4.3`; stacked on `11317c` + `11318` on `main` …)", and line 151: "… and standalone `r43`".
3. The lane's own `SUMMARY.md`, section 2, "Replay": "Each of the 5 r43 files up to s5b (`11317a` to `11319`, s5b) also applies **alone** on bare release4.3." True for `git am`, but a reader takes it to mean the file works alone.

A user who follows the advisory and applies only the new `11319-r43` gets a broken `qubesd` source tree.

**Minimal change (required): fix the text when the file is published.**

```diff
 # patches/verified/core-python/README.md, line 3
-`11319-qubes-core-admin-firewall-expire-reload-r43.patch` still applies standalone on `release4.3`)
+since 9 December 2026 the same holds on `release4.3` `16d5a73334`: apply `11318-qubes-core-admin-dispvm-firewall-r43.patch` before `11319-qubes-core-admin-firewall-expire-reload-r43.patch`, which calls `Firewall.cancel_expire_timer()`)

 # advisories/01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md, line 3
-(standalone on `release4.3`; stacked on `11317c` + `11318` on `main` `da440b65e2` since the 7 December 2026 lint clean-up;
+(on `release4.3` apply `11318-…-r43.patch` first, since the 9 December 2026 lint clean-up; stacked on `11317c` + `11318` on `main` `da440b65e2` since the 7 December 2026 lint clean-up;

 # same advisory, line 151
-and standalone [`r43`](../../patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch)
+and [`r43`](../../patches/verified/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch) (apply after `11318-…-r43.patch` since the 9 December 2026 lint clean-up)

 # lane SUMMARY.md, section 2, "Replay"
-- Each of the 5 r43 files up to s5b (`11317a` to `11319`, s5b) also applies **alone** on bare release4.3.
+- Each of the 5 r43 files up to s5b (`11317a` to `11319`, s5b) also applies **alone** on bare release4.3 with `git am`.
+  Four of them also work alone. `11319-r43` does not: it calls `Firewall.cancel_expire_timer()`, which the new
+  `11318-r43` adds, so it must come after `11318-r43` (as on `main`).
```

**Recommended as well: make git refuse the wrong base.** `proposed/core-python/11319-qubes-core-admin-firewall-expire-reload-r43.patch` is the same commit exported with `git format-patch -U10` (10 context lines instead of 3). Author, date, message and every added and removed line are identical to the `out/` file. The extra context of the `Firewall.save()` hunk reaches the `self.cancel_expire_timer()` line that only the new `11318-r43` adds. Nine lines are the minimum that gives the results below; ten leaves one line of margin.

| With the proposed file | Result |
|---|---|
| alone on bare `release4.3` | **refused** by `git am`, `git am -3` and `patch -p1` |
| after the published (old) `11318-r43` | **refused** |
| after the new `11318-r43` only | applies |
| in the full `out/` stack | applies, same final tree `f1d31c5f0c6d`; the P6 and pass2 files apply after it unchanged |

Log: `logs/60-proposed-11319.log`. To reproduce: on the stack, `git format-patch --stdout -U10 -1 <the 11319 commit>`.

**The same gap exists on `main`, in a published file that is not one of the 20.** `11319-…-main.patch` is refused alone and after `11318-main` only, but `git am` accepts it after `11317c-main` without `11318-main`. That tree fails the same way: the same `AttributeError`, and `qubes/tests/firewall.py` gives 10 failed and 5 errors (58 passed and none failing in the documented order). The README states the right order for `main`, so no published sentence is wrong there. The same `-U10` export closes it: refused after `11317c` only, applies in the documented order, final stack tree unchanged (`a2bc660ff749`). Log: `logs/39-11319-main-alone.log`.

**Evidence tier to keep straight.** Trace 28 (the live post-fix run for `11318`/`11319`) was recorded on 3 December, so it used an earlier revision of both `release4.3` files, not the ones in `out/`. The new revisions change six functions (`Firewall.__init__`, `_schedule_expire`, `save`, `close`, the new `cancel_expire_timer`, and `NetVMMixin._cancel_firewall_timer`). They behave the same in every unit test (same outcomes at stack states 02, 03, 04, 07 and 16, `logs/22-ca-ut.log`), but they were not run live. Where the tracker ties Trace 28 to the `release4.3` files, it should say that the trace used an earlier revision and that the lint-cleaned revision is unit-tested only.

### 2.2 `pass2-unified/qubes-core-agent-linux-{main,r43}.patch` lost "applies alone" and "commutes with P6"

**What happened.** The lane added the four missing `%files` lines right below the line that P6 adds. A `git am` hunk needs its three context lines to match, so the pass2 file now only applies after the new P6 file.

| After `11320` + `11321` + `h12-04` + s6 | published files | `out/` files | `proposed/` pass2 + `out/` P6 |
|---|---|---|---|
| P6 then pass2 | applies | applies | applies |
| pass2 then P6 | applies, same tree | **does not apply** | applies, same tree |
| pass2 alone on the bare branch | applies | **does not apply** | applies |
| P6 alone on the bare branch | applies | applies | applies |

Same result on `main` (`573c5c0571`) and `release4.3` (`e1cf5585c0`). Log: `logs/34-cal-commute.log`. The tracker says the opposite in `patches/verified/post-saturation/pass2-unified/README.md`, row `qubes-core-agent-linux-main.patch`: "Commutes in either order with `P6-4`+`P6-5a`".

**Minimal change, option A (text only):** in that README row replace "Commutes in either order with `P6-4`+`P6-5a`" by "Apply after the P6 file: the `%files` hunks of commits 6, 10, 11 and 12 use P6's `test_qubes_iptables.py*` line as context".

**Minimal change, option B (recommended, keeps the promise):** put the four lines after `test_firewall.py*` instead. Then neither file sees the other's line as context. Final `rpm_spec/core-agent.spec.in` of the `out/` stack compared with the proposal (`main`; `release4.3` is the same at lines 1075–1088):

```diff
--- a/rpm_spec/core-agent.spec.in
+++ b/rpm_spec/core-agent.spec.in
@@ -1101,6 +1101,10 @@
 %{python3_sitelib}/qubesagent/__init__.py*
 %{python3_sitelib}/qubesagent/firewall.py*
 %{python3_sitelib}/qubesagent/test_firewall.py*
+%{python3_sitelib}/qubesagent/test_rpc_scripts.py*
+%{python3_sitelib}/qubesagent/test_firewall_leaks.py*
+%{python3_sitelib}/qubesagent/test_startapp.py*
+%{python3_sitelib}/qubesagent/test_vif_route_qubes.py*
 %{python3_sitelib}/qubesagent/vmexec.py*
 %{python3_sitelib}/qubesagent/test_vmexec.py*
 %{python3_sitelib}/qubesagent/xdg.py*
@@ -1108,10 +1112,6 @@
 %{python3_sitelib}/qubesagent/test_tools.py*
 %{python3_sitelib}/qubesagent/test_getimgrgba.py*
 %{python3_sitelib}/qubesagent/test_qubes_iptables.py*
-%{python3_sitelib}/qubesagent/test_rpc_scripts.py*
-%{python3_sitelib}/qubesagent/test_firewall_leaks.py*
-%{python3_sitelib}/qubesagent/test_startapp.py*
-%{python3_sitelib}/qubesagent/test_vif_route_qubes.py*
 
 %dir /usr/share/qubes/mime-override
 /usr/share/qubes/mime-override/globs
```

Each line still arrives in the commit that adds its test file (commit 6 `test_rpc_scripts`, 10 `test_firewall_leaks`, 11 `test_startapp`, 12 `test_vif_route_qubes`), each one below the previous one. Ready-made files are in `proposed/post-saturation/pass2-unified/qubes-core-agent-linux-{main,r43}.patch`: 12 commits each, every header and message identical to `out/`, the only differing lines are the context lines of those four hunks. Real `rpmbuild -bb` passes for the proposal at commits 6, 10, 11 and 12 with P6, and at the end without P6, on both branches (`logs/62-proposed-cal-rpmbuild.log`). Files 9 and 10 (P6) stay as they are.

### 2.3 The two usb-proxy `-r43` files must not replace the published ones

**What happened.** Upstream moved `release4.3` to the same commit as `main` (`ae8b6034f7`, v4.3.8). The lane therefore put the rebased v4.3.8 series into both `-r43` slots.

**Why it matters.** The slot is the only place where the tracker has a usb-proxy fix for the version that is installed today.

| Version | Where it is today (official R4.3 fc41 repositories, read on 9 December) | published `-r43` pair (s6 then p5) | new `out/` `-r43` file |
|---|---|---|---|
| v4.3.6 | `current`, dom0 and VM packages; also the lab's `dom0` in the 4 December inventory | applies | **does not apply** |
| v4.3.7 | tagged; in none of the three repositories | applies | **does not apply** |
| v4.3.8 | `current-testing`, dom0 package only | does not apply | applies |

`security-testing` has no usb-proxy package. Log: `logs/16-usb-versions.log`. The tracker already solved the same situation for `qubes-core-qubesdb`: the `-r43` file stays for v4.3.3 (which is in `current`) and a second file `-r43-v434` serves the new branch head.

**Minimal change:** do not overwrite; publish the rebased series under a versioned name.

```text
keep     patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43.patch      (sha256 40b2c07301abfd3e…, for v4.3.6 and v4.3.7)
keep     patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-r43.patch         (sha256 50b3eb8cf5fdc9fc…, applies after it)
add      out/saturation/s6-…/qubes-app-linux-usb-proxy-r43.patch      as  …/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43-v438.patch
add      out/post-saturation/p5-…/qubes-app-linux-usb-proxy-r43.patch as  …/p5-ipc-userspace/qubes-app-linux-usb-proxy-r43-v438.patch   (or leave this fourth identical copy out)
README   usb-proxy rows: "-r43: release4.3 up to v4.3.7 (4.3.6 is in `current`). -r43-v438: release4.3 at v4.3.8 (`ae8b6034f7`), byte-identical to the main file. Apply exactly one series."
```

One more fact for that README row, found while checking: the published `-r43` pair never contained the `_serial` hunk. With the pair applied, v4.3.7 still stores the serial in `_name` (`core3ext.py` line 305), and v4.3.6 has the same line. Only v4.3.8 fixes that caching bug. No security impact has been demonstrated for it.

### 2.4 Two statements in `SUMMARY.md` to reword

1. **Section 2, unit tests:** "The failures … come from the container (`devices`, `storage_reflink`, `api_admin`, …). They were not investigated." I investigated them. Most do not come from the container. The lane's script ran `setup.py egg_info` without `QUBES_TEST=1`. Upstream's `./run-tests` sets it, and `setup.py` then registers the `testclass` device entry point that `qubes.tests.devices` and `api_admin` need. The image also had no `lvm2` and no `libqubes-pure`.

   | Base of | Lane: non-passing | This review: non-passing |
   |---|---:|---:|
   | `main` `cbc49fc803` | 152 (devices 51, api_admin 35, storage_reflink 42, …) | 18 |
   | `release4.3` `16d5a73334` | 144 (devices 46, api_admin 34, storage_reflink 42, …) | 17 |

   This matters because a test that already fails at the base cannot show a regression, and the s5b commits change `qubes/devices.py`, `qubes/device_protocol.py` and `qubes/ext/pci.py`. With the upstream-style setup all `devices`, `api_admin` and `rpc_import` tests run and pass at every commit. **The lane's conclusion stands** (no commit adds a failing test), now on about 130 more tests. Log: `logs/22c-baseline-compare.log`.
2. **Section 2, "Replay":** the sentence about the five files that apply alone (see 2.1).

## 3. Evidence by area

### 3.1 `qubes-app-linux-usb-proxy` (files 14–17)

- **Upstream state, checked live with `git ls-remote`:** `main` = `release4.3` = `ae8b6034f7` (v4.3.8). It merged pull request #64: `b2d6bfa` (only qrexec-safe characters in `device_id`) and `b59e15d` (serial cached in `_serial`).
- **Apply:** all four files are byte-identical (`68031959…`). Strict `git am --whitespace=error` on `main` and on `release4.3`: 8 of 8 replays pass, tree `ca855d278450`, `git diff --check` clean. The published file is refused there, so the rebase was needed. Applying the series twice fails cleanly.
- **Compared with the published Dec-08 series (`git range-diff`):** commit 2/2 is unchanged (`=`). Commit 1/2 differs in exactly three things: the message, the dropped one-line `core3ext.py` hunk, and the test renamed `test_100_…` to `test_110_…` (upstream added its own `test_100`). No test name is defined twice.
- **Dropping the `_serial` hunk loses nothing.** Upstream's line is our line plus the new character filter: `self._serial = result["serial"] = self._sanitize(untrusted_serial, safe_chars=self._device_id_safe_chars)`. For the five non-test files, "old final tree → new final tree" equals upstream's own change between the two bases, apart from that one line. Proof that the test still guards the bug: with `b59e15d` reverted on the final tree, `test_110` fails (`'SER01' != 'Widget'`); on the untouched base it passes.
- **Interaction with `b2d6bfa`:** probed on the base and on the final tree, against core-admin `main` and `release4.3` (`logs/14-usb-probe.log`). Device ids contain no `+`, the qrexec argument uses only safe characters, and `VirtualDevice.from_qarg()` round-trips in every case that produces a device id, including the case commit 2/2 changes (`interfaces` made of delimiters only now gives the "unknown" interface and is not cached). An interface string that is not hexadecimal raises `ProtocolError` with and without the series. Upstream's three new tests pass at every state. `on_device_get_usb("1-1")` no longer matches a device at `1-10`.
- **Unit tests** (Fedora 41 container, against core-admin `main` and `release4.3`, same numbers):

  | Tree | Failed | Passed |
  |---|---:|---:|
  | base `ae8b6034f7` | 3 | 15 |
  | base with the final test file | 7 | 17 |
  | after commit 1/2 | 3 | 21 |
  | after commit 2/2 | 3 | 21 |

  The 3 are the `TC_00` integration tests that need real qubes; they fail the same way on untouched upstream. The 4 extra failures before the fix are the `TC_40` script tests: failing before, passing after.
- **Lint and shell:** `mypy` (upstream's only check for this repository): no issues at all three states, with mypy 2.4.1 and with Fedora 45's 1.18.2. `black -l80`: the same 15 and 55 diff lines as upstream; no reformatted hunk touches a line the series adds. `sh -n`, `dash -n`, `bash -n` pass. ShellCheck: 0 new findings (`usb-import` 28 → 26, `usb-export` 6 → 3). Pylint with its default configuration (the repository has no `.pylintrc` and no pylint job): 18 new messages, all in `tests.py`, none of error class; the published series had 19, so this is not from the rebase.
- **Packaging:** real `rpmbuild -bb --nodeps` of both spec files passes on the base and with the series; the lists of packaged files are identical (`logs/15-usb-rpmbuild.log`).

### 3.2 `qubes-core-admin` (files 1–8)

**Apply** (`logs/20-ca-apply.log`, strict `git am --whitespace=error`, no `-3`):

- Full `main` stack on `cbc49fc803` (6 published files, then pass2 from `out/`): 17 commits, tree `a2bc660ff749`, as the lane states.
- Full `release4.3` stack on `16d5a73334` (7 `out/` files): 16 commits, tree `f1d31c5f0c6d`, as the lane states.
- Alone on the bare branch: `11317a`, `11317c`, `11318`, `11319` and s5b apply. P6 and pass2 do not, and their published versions did not either.
- pass2 before P6 gives the same final tree on both branches. The published P6-r43 no longer applies on the new `11319`.

**What changed, exactly** (`logs/05-delta.log`, `logs/24-ca-astdiff.log`, `logs/29-ca-rangediff.log`). Comparing the old and new `release4.3` final trees by syntax tree, formatting ignored:

| File | Functions whose code differs |
|---|---|
| `qubes/firewall.py` | `Firewall.__init__` (sets `_expire_timer = None`), `_schedule_expire`, `save`, `close`, new `cancel_expire_timer` |
| `qubes/vm/mix/net.py` | `NetVMMixin._cancel_firewall_timer` |
| `qubes/api/__init__.py` | none (re-wrapped only) |
| `qubes/tests/__init__.py` | `load_tests` (one module added) |
| `qubes/tests/firewall.py` | one test (expiry in 5 s instead of 1 s, computed sleep) |
| `qubes/tests/vm/dispvm.py`, `qubes/tests/vm/mix/net.py` | three tests renamed; one of them also got the 5 s timing |

Authors, author dates and messages of all 16 commits are unchanged.

**`has_firewall()` on `release4.3` and `main`.** `release4.3` still has `NetVMMixin.has_firewall()`; `main` removed it. Its body is `os.path.exists(os.path.join(self.dir_path, self.firewall_conf))`, which is the expression the `main` twins write out. After the two stacks, `qubes/firewall.py` differs between the branches only where upstream's own branches differ (the full diff is the same before and after the stacks), `qubes/vm/mix/net.py` has no function that differs because of the stacks, and `DispVM.close()` is identical text. For the code and tests of `11317c`, `11318` and `11319`, the only differences the stacks make between the branches are the `has_firewall()` calls (one in `dispvm.py`, five in tests), the three shorter test names, and where the `protected-access` pragma sits (`logs/25-ca-branch-residual.log`). The older branch adaptations in s5b, P6 and pass2 were not touched by the lane and were not reviewed again.

**Lint, upstream's three jobs, every commit** (`logs/23-ca-lint.log`, `logs/26-ca-lint-fedora.log`):

| | pip tools (pylint 4.1.5, black 26.12.0, mypy 2.4.1) | Fedora 45 tools (black 26.5.1, pylint 4.0.10, mypy 1.18.2) |
|---|---|---|
| `main`, 18 states | pylint 0, black 0 files, mypy 0 new, at every state | black 0 files at every state; pylint and mypy 0 new at the final state |
| `release4.3`, 17 states | pylint 0, black 0 files, mypy 0 new, at every state | same |
| published `release4.3` stack, final state | pylint 18 new, black 4 files (the lane's "before" numbers) | not run |
| `11317a`, `11317c`, `11318`, s5b alone | 0 new | not run |

Good to know when reading "pylint 0": on both branches upstream's `.pylintrc` ignores most test files. `qubes/tests/vm/dispvm.py` and `qubes/tests/vm/mix/net.py` are checked; `qubes/tests/ext_admin.py`, `qubes/tests/firewall.py` and `qubes/tests/test_security_hardening.py` are not. Black checks all of them and is clean.

**Unit tests, upstream's own list of modules, every commit** (`logs/22-ca-ut.log`). Run the way `./run-tests` does it (`QUBES_TEST=1`, `test-packages` first, `egg_info`, `lvm2`, `libqubes-pure` built from the mirror, and a pass-through `sudo` because the container already runs as root), with the module list of `qubes.tests.load_tests`:

| Stack | At upstream | At the end | New non-passing at any commit |
|---|---|---|---|
| `main`, 18 states | 1043 ok, 18 not | 1080 ok, 18 not | none |
| `release4.3`, 17 states | 857 ok, 17 not | 897 ok, 17 not | none |

The 17 (18 on `main`) are the same ids at every commit. They need loop devices, `mkfs`, or a Qubes helper binary that the container does not have (`storage_reflink` 9, `storage_file` 4, `app` 4), plus one `main`-only kernel-options test. 126 more are skipped (127 on `release4.3`), 106 of them because there is no LVM pool or ZFS; so the s5b change to `storage/lvm.py` and `storage/zfs.py` is not exercised here.

- **`ext_admin` registration (file 1):** with the published `11317a-r43` upstream's loader does not load the module (0 tests). With the `out/` file it finds 5 and all pass.
- **Fail before, pass after, with the edited test files** (`logs/38-ca-prefix-fail.log`): each commit's tests were run on the previous commit's code and then on the commit itself. Failing before, with 0 failing after: `11317a` 3, `11317c` 11, `11318` 7, `11319` 4.
- **The timing change is an improvement** (`logs/33-ca-timing.log`). Under load (half a CPU, four busy loops, 24 runs of the two timing tests): published `release4.3` version 23 passed and 1 failed (the 1-second rule expired before the test looked at the timer); `out/` version 24 of 24; `main` 24 of 24.
- **`test_security_hardening.py`:** upstream's loader finds 0 tests in it, as the lane says (plain pytest functions). With pytest all 7 pass. It is now packaged but never run by upstream CI. The lane already lists this as a follow-up.

**Packaging: real `rpmbuild -bb` of `qubes-core-dom0`** (`logs/28-ca-rpmbuild.log`). The lane had an install-and-compare check only. Fedora 41, `--nodeps` because `python3-xen` is not in Fedora, with a three-line stand-in `xen.lowlevel` module so sphinx can build the man pages.

| Tree | `rpmbuild` | Detail |
|---|---|---|
| `main` upstream | exit 0 | |
| `main`, published stack | **exit 1** | unpackaged: `…/qubes/tests/test_security_hardening.py` |
| `main`, `out/` stack, after pass2 1/2 and at the end | exit 0 | file is in the rpm |
| `release4.3` upstream | exit 0 | |
| `release4.3`, published `11317a` only | **exit 1** | unpackaged: `…/qubes/tests/ext_admin.py` |
| `release4.3`, `out/` `11317a` only | exit 0 | |
| `release4.3`, published stack | **exit 1** | both files unpackaged |
| `release4.3`, `out/` stack, after pass2 1/2 and at the end | exit 0 | both files are in the rpm |

The three added `%files` lines, expanded with the build image's own macro (`%{python3_sitelib}` = `/usr/lib/python3.13/site-packages`), equal byte for byte the paths `rpmbuild` reported as unpackaged and the paths inside the built rpm (`logs/36-files-paths.log`).

### 3.3 `qubes-core-agent-linux` (files 9–12) and `qubes-mgmt-salt-dom0-update` (file 13)

**core-agent-linux, apply** (`logs/30-cal-apply.log`): the full stack (`11320`, `11321`, `h12-04`, s6, P6, pass2) applies on `main` (19 commits, tree `40bd55e2958e`) and on `release4.3` (tree `0892f02a6d03`), also without `h12-04`. The published final tree and the `out/` final tree differ only in the five `%files` lines. Per commit, `git patch-id` changed only for P6 1/2 and pass2 6, 10, 11 and 12. P6 applies alone; pass2 does not (section 2.2).

**core-agent-linux, packaging: real `rpmbuild -bb` of `qubes-core-agent`**, all sub-packages, C parts compiled, every BuildRequires installed (the Qubes ones from the official R4.3 fc41 repository, signature-checked), no `--nodeps` (`logs/31-cal-rpmbuild.log`, `logs/31b-cal-rpmbuild-intermediate.log`):

| Tree | `main` (4.4.2) | `release4.3` (4.3.48) |
|---|---|---|
| upstream | exit 0 | exit 0 |
| published stack | **exit 1**, 5 unpackaged `qubesagent/test_*.py` | **exit 1**, the same 5 |
| `out/` stack, before P6 | exit 0 | exit 0 |
| after P6 1/2 (adds `test_qubes_iptables.py`) | exit 0 | exit 0 |
| after pass2 6, 10, 11 (one file each) | exit 0 each | exit 0 each |
| end of stack | exit 0, all 5 in the rpm | exit 0, all 5 in the rpm |

- **Paths:** `make install-vm` runs `setup.py install --root`, which puts the five files into `/usr/lib/python3.13/site-packages/qubesagent/`. The five `%files` lines equal those paths byte for byte, on both branches (`logs/36-files-paths.log`). From upstream to the end of the stack, the packaged file list grows by exactly those five files and their `.pyc` files; the only other differences are build-id links, which change because the stack changes C programs.
- **Debian and Arch need nothing:** `debian/qubes-core-agent.install` has `usr/lib/python3/dist-packages/qubesagent/*` (with `dh_install --fail-missing`), and the Arch package has no file list.
- **Upstream's CI commands** (`./run-tests`, then ShellCheck on every shell script; `logs/32-cal-tests.log`): 35 tests at upstream, 53 at the end of the stack (the five new modules bring 2, 5, 2, 3 and 2 tests and all pass), no new failure, identical outcomes for the published and the `out/` stack, 0 ShellCheck findings. Six tests error at every state because the container has no DNS and may not mount. A first run with all trees in one container gave two false failures, because the tests use fixed names under `/tmp`; that run is kept as `logs/32-cal-tests-shared-tmp.log`.

**qubes-mgmt-salt-dom0-update** (`logs/35-salt.log`), on `main` (`320420b88e`, 4.3.6) and on `release4.3` (`0d17a8385d`, 4.3.5):

- Strict `git am` passes on both. Between the published tree and the `out/` tree there is one rename, `{tests => ci}/test_dom0_update.py`, similarity 100 %, same blob. One message line became two; they say where the test now is and why.
- **Why the move is needed:** `Makefile.install` (from `qubes-mgmt-salt`) runs `cp -r tests $(DESTDIR)/srv/formulas/test/update-formula/update`, so everything in `tests/` is installed. `ci/` is not installed.
- **Real `rpmbuild -bb`** (only `make` is required, so no `--nodeps`): upstream exit 0; published patch **exit 1** ("Installed (but unpackaged) file(s) found: /srv/formulas/test/update-formula/update/test_dom0_update.py"); `out/` patch exit 0. The 17 packaged files are the same as upstream's.
- **The test at its new place:** on the unfixed tree 3 of 7 fail, with the patch 7 of 7 pass, on both branches. Checked by running the file with Python 3.13 and 3.15, with pytest on 3.13, and on `main` also with Python 3.12 and `unittest discover -s ci`. The path logic is unchanged because `ci/` is as deep as `tests/` was.
- `update/dnf-cleancache`: `sh -n`, `dash -n`, `bash -n` pass; ShellCheck 0 findings.
- Note: this repository's CI has no test job, so nothing upstream runs the file. That was also true in `tests/`.

### 3.4 `qubes-core-qubesdb` (files 18–20)

`logs/40-qubesdb.log`.

| File | Lines that differ from the published file | `git patch-id --stable` | Tree after s6 / after pass2 on top |
|---|---|---|---|
| `-main` (on `ec6e82998c`) | 2 "From <sha>" lines + 1 message line | identical, 2 commits | `4816265eeed7` / `965390ac32aa`, identical |
| `-r43-v434` (on `ec6e82998c`) | the same 3 | identical, 2 commits | identical |
| `-r43` (on v4.3.3 `aeb3c8d848`, after `11322`) | 1 "From <sha>" line + 1 message line | identical, 1 commit | `52ed0a8b6575` / `08290d8c4be0`, identical |

With the "From <sha>" lines removed and the one word replaced, each published file has the same SHA-256 as its `out/` file. Authors, dates and subjects are unchanged. The corrected name is right: the function is `verify_hdr()` in `daemon/db-cmds.c` and it rejects `data_len >= QDB_MAX_DATA`; no `sanitize_hdr` exists in the source. Because the code is byte-identical, I did not rebuild it.

### 3.5 Authors and trailers (all 20 files)

`logs/50-authors.log`. 60 commits in 20 files.

| Author header | Commits | Where |
|---|---:|---|
| `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` | 51 | 16 files completely, and s5b-r43 commits 1–5 |
| `sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` | 9 | P6 `qubes-core-admin-r43` (3 of 3), P6 `qubes-core-agent-linux-main` (2 of 2), P6 `qubes-core-agent-linux-r43` (2 of 2), s5b-r43 commits 6/7 and 7/7 |

- No file uses the other placeholder identities ("Qubes Security Lab", "Qubes Security Audit", "Verify").
- All 60 commits end with exactly one `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` line.
- In the 9 bot-authored commits that trailer repeats the author, so the user's identity does not appear in them at all.
- Authors and author dates equal the published files in 18 of 20 files. The two exceptions are the usb-proxy `-r43` files, which now hold the two `main` commits.
- The lane did not change authors on purpose. These four files are being re-issued anyway, so this is a cheap moment to re-author the 9 commits: `git commit --amend --no-edit --author='faycalbaklouti <faycalbaklouti@users.noreply.github.com>'` on each during the replay. Trees do not change. I did not do it.

## 4. The lane's claims, one by one

| Claim in `SUMMARY.md` | Finding |
|---|---|
| usb-proxy: upstream v4.3.8 merged the `_serial` fix; `release4.3` equals `main` | **Confirmed**, also against live upstream refs. |
| usb-proxy: series applies on both branches, tree `ca855d278450`, 4 identical files | **Confirmed.** |
| usb-proxy: tests 3/15, 7/17, 3/21, 3/21; mypy clean; black diff lines 15 and 55 | **Confirmed**, same numbers. |
| usb-proxy: the `-r43` files are replaced by the same series | True, but **it should not replace them** (section 2.3). |
| core-admin: both full stacks apply; trees `a2bc660ff749` and `f1d31c5f0c6d` | **Confirmed.** |
| core-admin: published r43 stack had 18 pylint messages and 4 black files; cleaned stack has 0 at all 17 states; `main` 0 at all 18 | **Confirmed**, with two tool sets. |
| core-admin: the r43 code now matches the `main` twins apart from `has_firewall()` and three test names | **Confirmed** at function level. |
| core-admin: authors, dates and messages unchanged | **Confirmed.** |
| core-admin: P6-r43 changed in context only | **Confirmed.** |
| core-admin: no state adds a failing test id | **Confirmed**, with a stricter setup; the stated cause of the baseline failures is wrong (section 2.4). |
| core-admin: the 5 r43 files up to s5b apply alone | True for `git am`. **`11319-r43` does not work alone** (section 2.1). |
| core-admin: `ext_admin` 0 → 5 tests discovered on r43; `test_security_hardening` 0 through upstream's loader | **Confirmed.** |
| Packaging: three repositories would not build; fixed in `out/` | **Confirmed with real `rpmbuild` for all three** (the lane had it for one). |
| core-agent-linux: published `11320`, `11321`, `h12-04`, s6, then P6 and pass2 from `out/` | **Confirmed.** Not stated: pass2 no longer applies alone or before P6 (section 2.2). |
| Debian uses globs, Arch has no file list | **Confirmed** for core-agent-linux. |
| salt: test moved to `ci/`; 3 of 7 fail before, 7 of 7 after; `rpmbuild` 1 → 0 | **Confirmed**, on both branches. |
| qubesdb: message only, trees byte-identical | **Confirmed** (`git patch-id`, trees, checksums). |
| Authorship: `out/` keeps the published authors; every commit keeps the trailer | **Confirmed.** |
| "Did not touch `/srv/qubes-lab/repos/` (read only; every clone is `git clone --shared`)" | Content, refs and work trees: yes. But `--shared` clones update modification times of object files in the mirror (section 7). The same applies to this review. |

Three claims outside the 20 files, checked as a sample (`logs/70-spot-checks.log`): upstream i3-settings `efc9f80` touches `i3.config` and `i3.config.keycodes` while our s4 file touches two other files and still applies (confirmed); the two fwupd files are refused with `--whitespace=error`, apply with `--whitespace=nowarn`, and every flagged line is inside an added `.patch` file (confirmed); `qubes-ansible` `release4.3` is an ancestor of `main` with no commits of its own (confirmed). The rest of the 350-row audit was not re-run.

## 5. Optional improvements (none of them blocks anything)

1. **usb-proxy, script tests in an installed package.** `TC_40_USBProxy_scripts` reads `qubes-rpc/qubes.USBDetach` and `src/usb-import` next to the Python package. It is registered in `list_unit_tests()`, which `dom0` loads from the installed package, where those files do not exist (the dom0 rpm contains only `qubesusbproxy/*.py`). On a stock `dom0` the class skips because `dash` is not installed (it is not in the lab's `dom0` package list of 4 December), so nothing fails; with `dash` installed its 5 tests fail with `FileNotFoundError`. This was already so in the published series. Two lines fix it:

   ```diff
   --- a/qubesusbproxy/tests.py
   +++ b/qubesusbproxy/tests.py
   @@ -1119,6 +1119,8 @@
        def setUp(self):
            if not shutil.which("dash"):
                self.skipTest("dash not installed")
   +        if not os.path.exists(os.path.join(self.srcdir, "src", "usb-import")):
   +            self.skipTest("not running from a source tree")
            tmp = tempfile.TemporaryDirectory()
            self.addCleanup(tmp.cleanup)
            self.root = tmp.name
   ```

   Checked in `logs/63-proposed-usb.log`: source tree 5 passed; installed layout 5 skipped (5 failed without the lines); mypy clean; applies on both branches. A ready-made series is in `proposed/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-main.patch`.
2. **usb-proxy, commit 1/2 message.** The new paragraph is one 203-character line and keeps the internal labels "F5" and "F6". Wrapping at about 72 characters and dropping the labels would suit an upstream reader.
3. **core-admin `release4.3`, where the `%files` lines sit.** `11317a-r43` appends `ext_admin.py` at the end of the test list and pass2-r43 hangs its line below it, which is why pass2-r43 now needs the new `11317a-r43`. Listing `ext_admin.py` right after `ext.py` (where `main` has it) makes the pass2-r43 hunk identical to the pass2-`main` hunk and independent of `11317a`:

   ```diff
   --- a/rpm_spec/core-dom0.spec.in
   +++ b/rpm_spec/core-dom0.spec.in
   @@ -485,6 +485,7 @@
    %{python3_sitelib}/qubes/tests/devices_pci.py
    %{python3_sitelib}/qubes/tests/events.py
    %{python3_sitelib}/qubes/tests/ext.py
   +%{python3_sitelib}/qubes/tests/ext_admin.py
    %{python3_sitelib}/qubes/tests/firewall.py
    %{python3_sitelib}/qubes/tests/init.py
    %{python3_sitelib}/qubes/tests/never_awaited.py
   @@ -499,7 +500,6 @@
    %{python3_sitelib}/qubes/tests/storage_zfs.py
    %{python3_sitelib}/qubes/tests/storage_callback.py
    %{python3_sitelib}/qubes/tests/tarwriter.py
   -%{python3_sitelib}/qubes/tests/ext_admin.py
    %{python3_sitelib}/qubes/tests/test_security_hardening.py
   ```

   Ready-made files: `proposed/core-python/11317a-…-r43.patch` and `proposed/post-saturation/pass2-unified/qubes-core-admin-r43.patch` (`rpmbuild` exit 0, `logs/64-proposed-ca-spec.log`). Use both or neither.
4. **Re-author the 9 bot-authored commits** while files 5, 6, 9 and 10 are being replaced (section 3.5).

## 6. Limits of this review

- **No live Qubes run.** Everything is apply, lint, unit-test and build evidence in containers.
- **`qubes-core-dom0` `rpmbuild` used `--nodeps`** and a stand-in `xen.lowlevel` module for the man-page step. The `%files` check itself is rpm's own.
- **17 (18 on `main`) upstream unit tests cannot run in the container** and 126 are skipped, 106 of them for lack of LVM and ZFS. They behave the same at every commit, but they say nothing about the code they would test.
- **Lint tool versions:** pip's latest and Fedora 45's. Upstream's runners may have other versions.
- **Not re-verified:** the 350-row apply audit apart from three samples, the desktop-linux-manager and Windows items, and anything about external baselines (Xen, QEMU, Linux).
- **The files in `proposed/` are mine.** No second model has reviewed them. Treat them as suggestions with test logs, not as verified patches.
- **Repository versions** (section 2.3) are what the official R4.3 fc41 repositories listed at about 03:55 UTC on 9 December; they will move.

## 7. One side effect to disclose

My scratch clones were made with `git clone --shared`, the same way the lane made its clones. When a commit made in such a clone produces an object that already exists in the mirror, git "freshens" it: it sets a new modification time on the existing object file in the mirror. I noticed this at the end. Up to 222 object files in six mirrors under `/srv/qubes-lab/repos/` (`qubes-app-linux-usb-proxy` 13, `qubes-core-admin` 36, `qubes-core-agent-linux` 79, `qubes-mgmt-salt-dom0-update` 7, `qubes-core-qubesdb` 18, `qubes-fwupd` 69) got a new modification time during my runs. Other sessions were working on the host at the same time, so I cannot say that every one of them is mine.

- **Not changed:** object contents, refs, `HEAD`, index, work trees. `git fsck --connectivity-only` reports no error in the five mirrors I checked. The practical effect is that `git gc` keeps unreachable objects a little longer.
- **Mechanism shown** in a throw-away repository: `logs/98-freshen-mechanism.log`. Per-mirror counts: `logs/99-side-effects.log`.
- **Fixed for re-runs:** `scripts/lib.sh` now clones with `--no-hardlinks`, which leaves the mirror untouched (checked: file list and times identical before and after).
- The lane's sentence "Did not touch `/srv/qubes-lab/repos/` (read only …)" has the same caveat.

Nothing else outside this folder was written, except five container images that the scripts need: `localhost/verify-fable-v2-fc41`, `-f45`, `-fc41rpm`, `-fc41cal` and `-fc41calt`. They are still in the host's podman store so that the runs can be repeated. Their build files are in `scripts/images/`. To remove them: `podman rmi localhost/verify-fable-v2-{fc41calt,fc41cal,fc41rpm,fc41,f45}`. Network use was read-only: `git ls-remote` on five upstream repositories, package downloads for the venv and the images, and the metadata of the official Qubes repositories.

## 8. Files in this folder

| Path | Content |
|---|---|
| `review.md` | this report |
| `proposed/` | 6 suggested replacement files (`SHA256SUMS.txt` inside) and `diffs/` with the four small diffs quoted above |
| `scripts/` | every script used, numbered in the order of the logs; `scripts/images/` has the five container build files |
| `work/` | the exported trees (`x/`, about 0.5 GB) and the lint venv, kept so that single steps can be repeated; safe to delete |
| `logs/05-delta.log`, `06-format.log` | what differs between each published file and its `out/` file; format checks (numbering, line ends, UTF-8, trailing whitespace) |
| `logs/10`–`16` | usb-proxy: apply, comparison with the published series and with upstream, tests and mutations, lint, probe, `rpmbuild`, versions in the repositories |
| `logs/20`–`29`, `33`, `36`–`39` | core-admin: apply matrix, standalone trees, unit tests (`22`), baseline comparison (`22c`), lint (`23`, `26`), syntax-tree diff (`24`), branch comparison (`25`), `rpmbuild` (`28`), range-diff (`29`), timing (`33`), `%files` paths (`36`), `11319-r43` alone (`37`), fail-before/pass-after (`38`), `11319-main` without `11318` (`39`) |
| `logs/30`–`32`, `34`, `35` | core-agent-linux apply, `rpmbuild`, tests, commute check; salt |
| `logs/40`, `50` | qubesdb; authors and trailers |
| `logs/60`–`65` | checks of the files in `proposed/` |
| `logs/70`, `98`, `99` | three sample checks; the clone side effect |
| `logs/*-raw/` | raw tool output behind the tables |

Tools: git 2.43.0. Host venv: Python 3.12.3, pylint 4.1.5 (astroid 4.4.0), black 26.12.0, mypy 2.4.1, ShellCheck 0.9.0. Fedora 41 containers: Python 3.13.9, pytest 8.3.4, rpm 4.20.1, ShellCheck 0.10.0. Fedora 45 container: black 26.5.1, pylint 4.0.10, mypy 1.18.2.

## Round-2 Addendum (v2-final, 9 December 2026)

**Result: all 20 files in `/srv/qubes-lab/runs/expansion-20261209/v2-final/` PASS (20 of 20).** The three required patch changes of section 2 are in, exactly as proposed. Checked 04:21–04:26 UTC by the same reviewer (`anthropic/claude-fable-5-2`). Same kind of evidence as round 1: apply checks, unit tests and builds in containers, no live Qubes test.

**What was compared** (`logs/80-round2-compare.log`). `v2-final/SHA256SUMS.txt` (SHA-256 `4544730e75c0ea34…`) lists 20 files, the folder holds exactly those 20 patch files, and `sha256sum -c` gives 20 of 20 OK. Each file was then compared byte by byte with the file this review expected:

| Files (numbers as in section 1) | Byte-identical to | Round-1 verdict | Now |
|---|---|---|---|
| 1–3, 5–10, 13–15, 18–20 (15 files) | the lane's `out/` file | PASS | **PASS** |
| 4 `core-python/11319-…-r43.patch` (`f5a4146b2d703d73`) | `proposed/` (`-U10` export) | NEEDS-CHANGE | **PASS** |
| 11, 12 `pass2-unified/qubes-core-agent-linux-{main,r43}.patch` (`144cddd836f1c923`, `a9ac4b3a40aba7f8`) | `proposed/` | NEEDS-CHANGE | **PASS** |
| 16, 17 `qubes-app-linux-usb-proxy-r43-v438.patch` in s6 and p5 (`6803195947dbeec0`) | the lane's `out/` `-r43` file, renamed only | NEEDS-CHANGE (file name) | **PASS** |

No file named `qubes-app-linux-usb-proxy-r43.patch` is in `v2-final/`, and the published pair in the tracker is unchanged (`40b2c07301abfd3e`, `50b3eb8cf5fdc9fc`).

**Replayed again, from the `v2-final/` paths** (`logs/81-round2-replay.log`, strict `git am --whitespace=error`; 62 of 62 checks as expected):

- **`qubes-core-admin` `release4.3`:** the 7 files apply in order and give the round-1 tree after every file; final tree `f1d31c5f0c6d`, identical file by file to the tree that was linted, unit-tested and built in round 1. `main` with the `v2-final` pass2: `a2bc660ff749`.
- **`11319-r43`:** refused alone by `git am`, `git am -3` and `patch -p1`, refused after the published `11318-r43`, applies after the `v2-final` `11318-r43`.
- **`qubes-core-agent-linux`:** P6 then pass2 and pass2 then P6 give the same tree (`main` `4676053e5940`, `release4.3` `c32ab496e695`); each file also applies alone on the bare branch. These final trees are identical file by file to the ones that passed real `rpmbuild -bb` in round 1. Upstream's CI commands were run again on them (`logs/82-round2-checks.log`): 53 tests, 47 pass and 6 error, the same 6 that error on untouched upstream and in round 1 (no DNS and no mount in the container); ShellCheck 0 findings; C tests exit 0.
- **usb-proxy:** all four files apply on `main` and `release4.3` (`ae8b6034f7`, tree `ca855d278450`). `-r43-v438` is refused on v4.3.6 and v4.3.7; the published `-r43` pair applies there and is refused on v4.3.8. So the two sets do not overlap.
- **salt and qubesdb:** same trees as in round 1 (`7fb1dd35c76a` and `e7db72bc63d2`; `4816265eeed7`, then `965390ac32aa` with pass2; `52ed0a8b6575`, then `08290d8c4be0`).
- **Authors, trailers, format:** as in section 3.5: 60 commits, 51 by `faycalbaklouti`, 9 by `sisyphus-dev-ai` in the same four files, the trailer on 60 of 60; numbering, line ends and whitespace clean. No instance id, key or token in the 20 files; the only address-like strings are private and test addresses in test code and one deliberately invalid address in an upstream comment.

**Text that must change in the same staging step.** The PASS is for the patch files. At 04:23 UTC the tracker still had the old wording, which is expected before staging:

1. `patches/verified/core-python/README.md` line 3, and the 05-MEDIUM advisory lines 3 and 151, still call `11319-…-r43.patch` "standalone". Replace them with the text of section 2.1. Until then the damage is limited: a user who follows the old text now gets a refused patch, not a broken tree.
2. In the same advisory, say that Trace 28 was recorded on 3 December with an earlier revision of the `release4.3` files and that the revision published now is unit-tested only (section 2.1, "Evidence tier").
3. usb-proxy README rows (tracker README line 11, the s6 README, and the p5 README rows for `-main` and `-r43`): add `-r43-v438` for v4.3.8, keep `-r43` for v4.3.6 and v4.3.7, and say "apply exactly one series" (section 2.3).
4. `pass2-unified/README.md` needs no change: "Commutes in either order" with P6 is true again.

**Not part of this confirmation.**

- Files 4, 11 and 12 were made by this reviewer. Confirming them here is a consistency check, not an independent review. What changed in them is mechanical (the same commit with more context lines; four spec lines moved, proven with `rpmbuild`), but the `gemini-4-carbon` reviewer should look at these three in particular. That half of the dual review is separate.
- The optional items of section 5 were not taken, which is fine. The published `11319-…-main.patch` still has the gap described in section 2.1; it is outside these 20 files.
- The round-2 runs did not touch the repository mirrors (`logs/83-round2-side-effects.log`). Object files in three mirrors were re-stamped at 04:21:03–04:21:04 UTC, before my first round-2 clone (04:22:47) and at the moment another session's folder (`verify-carbon-v2/`) last changed. That suggests other lanes still clone with `--shared` (section 7).
