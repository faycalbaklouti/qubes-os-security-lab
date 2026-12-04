# Repair of 4 patches + 1 client patch (version 3.1, after the third Gemini review)

This folder has the repaired patches `11317c`, `h02`, `h03` and `11330c`, and the client patch `11317d`, for `main` and `release4.3` (10 `.patch` files).

Version 3.1 is version 3 plus the two fixes asked for after the third hostile review by `gemini-4-carbon` (`../verify-final-gemini-4p/r3/`):
- That review passed `11317d`, `h03` and `11330c`. Their 6 patch files are **byte-identical** to version 3.
- It found one remaining bug in `11317c` and one in `h02`. Both were first reproduced on version 3 with Gemini's own script, and the same script shows them gone in version 3.1. Only those 4 patch files changed.

Earlier versions are kept in `history/v3/`, `history/v2/` and `history/v1/` (patches, summaries, deltas).

## At a glance

All results hold on both `main` and `release4.3`.

| Patch | What it does, in plain English | Third review of v3 | v3.1 |
|---|---|---|---|
| `11317c` qubes-core-admin | Two qubes on the same network qube never get the same IP or IPv6 address, whichever way an address or a network qube is changed. Several qubes may still share a fake IP (`net.fake-ip`). | Changing `default_netvm` could still put two qubes that both follow it onto the new network qube with the same address. | Refused. 65 tests (main) and 57 (r43) pass. No test that passes upstream fails. |
| `11317d` qubes-core-admin-client | `qvm-clone` does not copy the IP address of the source qube. | Passed. | Byte-identical to v3. |
| `h02` qubes-core-qrexec | A GUI qube like `sys-gui` can only approve calls to itself and to the qubes it shows. A call to dom0 or to a qube without a GUI is asked on dom0 instead, when dom0 shows that GUI qube. Otherwise it is denied. | `qubes-video-companion webcam` (a call to `@default` without a default target) was denied when the GUI qube owns none of the webcam qubes, although a direct call to the same qube is asked on dom0. | Asked on dom0. 142 in-repo tests pass. 20,000 random cases: 0 bypasses. |
| `h03` qubes-gui-daemon `mic.py` | dom0 keeps its own record of which qube has the microphone. A compromised `sys-audio` cannot fake one. | Passed. | Byte-identical to v3. |
| `11330c` qubes-gui-daemon `pacat-simple-vchan.c` | When PulseAudio kills a stream, the audio daemon reconnects after 100 ms and keeps its connection to the qube. | Passed, including its 14 race tests. | Byte-identical to v3. |

## Read this first

**1. What kind of evidence this is.** All results come from source-level tests on the AWS build host:
- the real Qubes code with mocked qubes, policies and QubesDB;
- for `11330c`, the real `pacat-simple-vchan.c` against a real PulseAudio 16.1 server, with vchan and QubesDB replaced by stubs (there is no Xen on the host).

**No test ran on the live Qubes OS 4.3.2 lab.** dom0, `/srv/qubes-lab/vm` and `virtgpu*` were not touched. Nothing was pushed to GitHub. `/srv/qubes-lab/tracker` and `/srv/qubes-lab/repos` were not changed. None of this is claimed as a security vulnerability: these are bugs in the patches, found in review.

**2. Review status.**
- The third Gemini review covered version 3.
- **The two changes of version 3.1 have not been reviewed by Fable or Gemini.** This session could not start reviewer subagents, so that review is still pending.

**3. What users will notice compared with v3:**
- **11317c:** changing `default_netvm` is refused when two qubes that follow it would get the same address on the new network qube. That includes such duplicates that already exist, for example from an older `qubes.xml`. The change then waits until one of the two addresses is changed.
- **h02:** take a call to `@default` without a default target, none of whose targets the GUI qube owns. When dom0 shows the GUI qube (like `sys-gui`), it is now asked on dom0, which offers dom0 and the qubes without a GUI. Before, it was denied. Nothing changes when the GUI qube owns at least one of the targets (it is offered only those), or when dom0 does not show it (still denied).

**4. One requested result is still not 100%: the unchanged lane7 h03 test.** `test_020_sys_audio_audiovm` still fails, as with v2 and v3, for the same reason. lane7's mock has no dom0, so the test cannot find dom0's own QubesDB, where the record is kept. With dom0 added to the mock (`tests/repair/test_h03_lane7_with_dom0.py`), it passes 2/2.

**5. Where the patches differ from what was asked, or from Gemini's suggested fixes:**
- **New in v3.1:**
  - **11317c:** the helper `_addresses_on()` is now public (`addresses_on()`), because `qubes/app.py` uses it. With the leading underscore, pylint reports a protected access.
  - **11317c:** the new refusal says "IP address ... would be assigned to both A and B on N".
  - **h02:** the condition is exactly the one asked for. A rule with `ask target=` is already decided by the earlier branch, so the new branch only applies to calls without a redirect.
- **From version 3, still true:**
  - **11317c:** a qube's IPv6 address always counts, even while IPv6 is off (stricter than matching `_default_ip6`). The `default_netvm` check skips TemplateVMs, because they keep `netvm` empty.
  - **h02:** the redirect and the default target are compared with the offered targets exactly as the policy lists them, so a redirect by uuid is decided like a direct call. One 121-character line of the original patch in `qrexec/utils.py` was split for pylint.
  - **11330c:** only the dead stream is dropped at once, and both vchan watchers are stopped; the reconnect, 100 ms later, tears down the rest as before.
  - **h03:** when the AudioVM changes and the old one was not dom0, v3 does not write "0" into the old AudioVM's QubesDB.

**6. Known gaps (not fixed, not claimed):**
- **Disposables:** they get `10.138.x.y` addresses from their dispid. A new disposable is not steered away from a hand-set address in that range.
- **No free address left:** if the automatic address of every free qid is already set by hand on some qube, a new qube still gets the first free qid.
- **h02-2C and h02-2D behave as upstream does:**
  - a prompt for a target listed by uuid must be answered with the uuid (Gemini's script answers with the name, so the call is denied);
  - `ask target=@dispvm` raises `KeyError: '@dispvm'`, also upstream.
- **The 11330c "spin":** Gemini's stub vchan always reports data, while the real libvchan clears the event in `libvchan_wait()`. So the spin was not confirmed for real Xen. v3 removes it anyway (0 calls).
- **The 14 `11330c` race tests of the third review** were not rerun here; that patch is byte-identical to the one Gemini tested.

## The third Gemini review: findings in v3 and results in v3.1

Gemini's script was run unchanged with `scripts/run-gemini-r3-verification.sh`. That script does the same runs as Gemini's `run_v3_verification.sh`, with the same `PYTHONPATH`s. It differs in two ways: it really applies the 10 patch files with `git am`, and it runs each part on its own, so that one refusal does not hide the other parts. The logs are `logs/v3/gemini-r3-on-v3.log` and `-v3.1.log`.

| ID | What happened in v3 | v3.1 |
|---|---|---|
| V3-11317c-BUG1a | `default_netvm` was not set. `vm1` and `vm2` both follow it, and `vm1` had its IP set by hand to the automatic IP of `vm2`. Setting `default_netvm=net1` put both on `net1` with `10.137.0.4`. Started first, `vm2` took the firewall entry for that IP (`action=accept`), and `vm1` could not start. | Refused: "IP address 10.137.0.4 would be assigned to both vm1 and vm2 on net1". Nothing moves. |
| V3-11317c-BUG1b | Two qubes that follow `default_netvm` with the same hand-set IP `10.137.0.230`: setting `default_netvm=net2` put both on `net2`. | Refused; nothing moves. |
| V3-h02-qvc | The official policy `qvc.Webcam * @anyvm @default ask` (qubes-video-companion), called on `@default` from a qube shown by `sys-gui`, with only dom0 and a sys-usb without a GUI as webcam qubes: denied. A direct call to the sys-usb is asked on dom0. | Asked on dom0, which offers dom0 and the sys-usb; allowed. |
| h02 security checks (4) | Passed. | Still pass. |
| h03 checks | Passed. | Passed (byte-identical). |
| `git am --whitespace=error` | 10/10 | 10/10 |

**About the 11317c script:**
- On v3.1, Gemini's unchanged script stops at BUG1b, because v3.1 refuses the change with an error.
- `tests/gemini-r3/adapted/test_step2_hostile_v3_continue.py` is the same script with only that one step wrapped in `try`/`except`. The diff is next to it.
- In that copy, BUG1b is refused because `vm1` and `vm2` from BUG1a still follow `default_netvm` with their colliding addresses.
- The assertion version (`tests/gemini-r3/test_r3_11317c.py`) runs each scenario in a fresh store. There, BUG1b is refused for `vm3` and `vm4` themselves.

**Assertion versions** (`tests/gemini-r3/test_r3_*.py`):
- 11317c: 2/5 on v3, 5/5 on v3.1.
- h02: 7/8 on v3, 8/8 on v3.1.
- They also check that a change without a collision still works, and that `sys-gui-gpu` and a GUI qube that owns one of the targets behave as before.

## The second Gemini review: findings in v2, fixed since v3

Gemini's scripts were run unchanged with `scripts/run-gemini-final-reproducers.sh`. That script does the same steps as Gemini's `run_all_reproducers.sh`, but it really applies the patch files with `git am` and also builds the C test in the fc41 and fc44 containers. The logs are `logs/v3/gemini-final-reproducers-v2.log`, `-v3.log` and `-v3.1.log`. The assertion versions of the Python scripts are `tests/gemini-final/test_gf_*.py`. They fail on v2 and pass on v3 and v3.1 (`logs/v3/<patch>-<b>.log`).

| ID | What happened in v2 | v3 and v3.1 |
|---|---|---|
| 11317c-1A | `vm1` had its IP set by hand to the automatic IP of the next new qube. The new qube got the same IP, `10.137.0.6`. Started first, it took the firewall entry for that IP (`action=accept`), and `vm1` could not start. | The new qube gets `10.137.0.7`, and `vm1` starts. |
| 11317c-1B | Template `ipv6=''`, network qube `ipv6='1'`: moving `vm-a` to `net2` gave it the same IPv6 address that `vm-b` has set by hand. | Refused: "IPv6 address ... is already assigned to vm-b on net2". |
| 11317c-1C | Changing `default_netvm` moved `vm-c` onto `net1`, where `vm-d` has the same hand-set IP. | Refused; nothing changes. |
| 11317c-1D | A hand-set `ip6` equal to another qube's automatic IPv6 while IPv6 is off; turning IPv6 on gave both qubes the same address. | The hand-set `ip6` is refused. After IPv6 is on, the two addresses differ. |
| h02-2A | Split-GPG (`qubes.Gpg` to `@default`, `default_target=headless-vault`) from a qube shown by `sys-gui`: denied. A direct call to `headless-vault` is asked on dom0. | Asked on dom0 and allowed, like the direct call. |
| h02-2B | `@default ask target=dom0 default_target=dom0`: denied. | Asked on dom0. |
| h03-3A | Microphone attached with dom0 as AudioVM; the AudioVM changed to `sys-audio`; detached; changed back to dom0: the microphone was attached again. | Not attached. dom0's `/audio-input-config/work` is `0`. |
| h03-3B | A qube shut down, then qubesd restarted: the halted qube was listed with the microphone. | Not listed. |
| 11330c rec | A recording command from the qube during the 100 ms: the daemon exited (`pa_stream_peek failed`), in 6 of 6 runs. | Stays up, 6 of 6. |
| 11330c qdb | Microphone off and on in QubesDB during the 100 ms: crash on `assert(!u->rec_stream)`, in 6 of 6 runs. | Stays up, 6 of 6. |
| 11330c play | With Gemini's stub vchan, the playback callback ran 19,500 to 23,400 times in 100 ms. | 0 times. |

The 6 runs are main and r43, each on the host (gcc 13.3, libpulse 16.1), fc41 (gcc 14.3.1, libpulse 17.0) and fc44 (gcc 16.2.1, libpulse 17.0). Every binary was built with `-Wall -Wextra -Werror -fsanitize=address,undefined`, with 0 warnings. No run had a sanitizer report, on v2 or v3; the v2 crash is an `assert`.

**Where these bugs came from:**
- 2A, 2B, 3A, 3B and the three 11330c findings are bugs of v2 itself:
  - On upstream, Gemini's script shows no re-attachment (3A). 3B cannot run on upstream in this harness, because upstream's shutdown handler needs the installed microphone device class.
  - Upstream asks `sys-gui` instead of denying (2A, 2B); that is the hole h02 closes.
  - Upstream has no 100 ms reconnect.
- 1A to 1D are gaps in v2's new protection. Upstream has no duplicate-address protection at all.

**About the 11317c script:**
- On v3 and v3.1, Gemini's unchanged script stops at 1B, because the change is refused with an error.
- `tests/gemini-final/adapted/test_hostile_python_continue.py` is the same script with only the three refused steps wrapped in `try`/`except`. The diff is next to it.
- On v2 the adapted copy prints `SAME_IP=True` or `SAME_IP6=True` for 1A to 1D. On v3 and v3.1 it prints `REFUSED` for 1B to 1D and `SAME_IP=False` for 1A.

## 1. `11317c` + `11317d`: unique IP addresses

**What it does:**
- **No duplicates:** the real `ip` and `ip6` of a qube are unique among the qubes of one network qube. Each of these is refused with an error and changes nothing:
  - setting an address that is in use;
  - moving a qube to a network qube where one of its addresses is in use;
  - changing `default_netvm` when a qube that follows it would conflict on the new network qube, either with a qube already there or with another qube that follows it too (templates do not follow it);
  - resetting `ip`/`ip6` to an automatic address another qube already uses.
- **IPv6 while it is off:** a qube's IPv6 address counts even while IPv6 is off, so turning IPv6 on later cannot create a duplicate.
- **New qubes:** a new qube does not get a qid whose automatic IPv4 or IPv6 address is already set by hand on another qube, if another qid is free.
- **Shared fake IP:** several qubes may share the same `net.fake-ip`.
- **Unchanged:** the firewall entry guards, and skipping the checks while `qubes.xml` loads (so qubesd still starts with old duplicates).
- **`11317d`:** `qvm-clone` skips `ip` and `ip6`, like `name` or `uuid`. qubes-core-admin already marks them `clone=False`.

**`11317c` needs `11317d`:** with the core patch alone, `qvm-clone` of a qube with a hand-set IP fails, as with the original patch. qubes-core-dom0 and qubes-core-admin-client must be updated together, including in any management qube that runs `qvm-clone` with its own copy of the client.

**Evidence** (`logs/v3/11317c-<b>.log`, `logs/v3/11317d-<b>.log`, `logs/v3/r3-new-tests-pre-post.log`):

| Check | Upstream | v3 | v3.1 |
|---|---|---|---|
| The 11 tests of the patch (`TC_10`) | 11/11 fail | the new `test_011` fails | `net.py` + `init.py`: 65 pass (main), 57 (r43) |
| Third review, assertion version (`test_r3_11317c.py`) | | 2/5 | 5/5 |
| Second review, assertion version (`test_gf_11317c.py`) | 0/4 | 4/4 | 4/4 |
| lane7 `test_11317c_regressions.py`, unchanged | 4/4 | 3/4 with the unpatched client, 4/4 with `11317d` | same as v3 |
| First review checks (`tests/gemini/test_gemini_11317c_checks.py`) | | 5/5 with `11317d` | 5/5 with `11317d` (4/5 with the unpatched client) |
| Clone from a qube on another network qube, IPv6, explicit changes | | 2/2 | 2/2 |
| `11317d` `test_046_clone_skip_ip` | fails | passes | passes, with all 17 clone tests |

- **Whole core-admin unit suite** (`logs/v3/11317c-unit-suite-*`, `logs/11317c-unit-suite/v3.1-*`): no test that passes upstream fails with v3.1. Passing tests: main 987 → 1000, r43 815 → 830. The other differences are storage tests that also fail upstream on this host.
- **Whole client suite** (`logs/v3/11317d-client-suite/`): the only difference from upstream is the new test.

**What changes for users (compared with upstream):**
- A change that would give two qubes on one network qube the same address now fails with "IP address ... is already assigned to ..." (or "... would be assigned to both ..."). Upstream accepted it.
- A hand-set `ip6` equal to another qube's automatic IPv6 on the same network qube is refused, even while IPv6 is off.
- `qvm-clone` with a client older than `11317d` fails for a qube with a hand-set IP.

## 2. `h02`: who may answer "ask" prompts

**What a GUI qube other than dom0 may approve:**
- **Allowed:** itself, and the qubes whose GUI it provides. A RemoteVM belongs to the GUI qube of its relay qube.
- **Never:** dom0, qubes without a GUI, qubes shown by dom0, or qubes of another GUI qube.

**Which qube a call is for:**
- the target of an `ask target=` rule;
- otherwise, for a call to `@default` with a default target, that default target (Split-GPG works this way);
- otherwise, the qube that was called.

**If that qube is one the GUI qube cannot approve**, and the default target is not one of its qubes either:
- **dom0 or a qube without a GUI**, when dom0 itself shows the GUI qube (`sys-gui`, `sys-gui-vnc`): dom0's policy agent shows the prompt.
- **Anything else** (for example with `sys-gui-gpu`): the call is denied without a prompt.

**A call to `@default` without a default target** (like `qvm-copy` without a target, or `qubes-video-companion webcam`):
- if the GUI qube owns some of the offered qubes, it is offered only those;
- if it owns none and dom0 shows the GUI qube, dom0's policy agent asks, offering dom0 and the qubes without a GUI (new in v3.1);
- otherwise the call is denied.

**Other behavior:**
- If the policy agent cannot be reached, the call is denied.
- The official `sys-gui-gpu` USB mouse prompt (`default_target=sys-gui-gpu`) still offers only `sys-gui-gpu`.

**Evidence** (`logs/v3/h02-<b>.log`, `logs/v3/h02-differential.log`, `logs/v3/h02-qrexec-suite/`, `logs/v3/r3-new-tests-pre-post.log`):

| Check | Upstream | v3 | v3.1 |
|---|---|---|---|
| Original tests `test_h02_regression.py` | 0/5 | 5/5 | 5/5 |
| New or changed in-repo prompt tests | the 14 earlier ones all fail | the new `test_039` fails (`test_040` is a guard and passes) | 142/142 in-repo tests pass |
| Third review, assertion version (`test_r3_h02.py`) | | 7/8 | 8/8 |
| Second review, assertion version (`test_gf_h02.py`) | 0/4 | 4/4 | 4/4 |
| lane7 `test_h02_regressions.py`, unchanged | 4/4 | 4/4 | 4/4 |
| First review checks | 1/4 | 4/4 | 4/4 |
| Prompt targets compared with what a direct call may reach (1,320 cases) | 11 bypasses, 1 over-deny | 0 / 0 | 0 / 0 |

**Random check** (`tests/repair/h02_v3_vs_v2_diff.py`): 20,000 cases per branch, plus 5,000 calls to `@default` without a default target.
- It covers random qubes, GUI qubes, RemoteVMs, disposables, `ask target=` redirects and calls to `@default`.
- **0 bypasses:** a GUI qube other than dom0 was never offered, or sent the icon of, a qube it does not own. dom0 only took over a prompt in the allowed cases.
- **Unchanged cases:** outside redirects and calls to `@default`, v3.1 decides exactly like v2.
- **Redirects and calls to `@default` with a default target:** each one that could be compared (7,367) is decided like a direct call to its qube.
- **Calls to `@default` without a default target:** each one is decided as described above. Of the 5,000 extra ones:
  - 1,963 were asked on the GUI qube;
  - 139 were asked on dom0;
  - 1,876 were denied;
  - the rest have dom0 as the GUI qube and are not checked.
- **Never more permissive:** v3.1 never offers a GUI qube a qube that v2 did not offer it.
- **Compared with v3:** the only differences are 47 calls to `@default` without a default target that are now asked on dom0 instead of denied.
- **Self-check:** the same bypass check finds 1,184 bypasses in 1,909 cases on the unpatched upstream code.

**Whole qrexec Python suite:**
- Passing tests: main 217 → 233, r43 201 → 217.
- The only differences from upstream are the new tests.
- 4 modules cannot load on this host for any tree.

**What changes for users (compared with upstream):**
- **sys-gui-gpu:** a call to dom0 or to a qube without a GUI is denied, unless the default target is one of the qubes `sys-gui-gpu` shows (then only those are offered).
- **sys-gui or sys-gui-vnc:** such prompts appear on dom0's own screen. It was not checked live whether they are visible above the full-screen `sys-gui` window.
- **Any GUI qube other than dom0:** a call to a qube shown by dom0 or by another GUI qube is denied without a prompt. Upstream asked the GUI qube.

## 3. `h03`: microphone state after a qubesd restart

**What it does:**
- **On attach:** dom0 writes `/dom0-mic-attached/<qube>` into its own QubesDB. Nothing outside dom0 can write there. The record survives a qubesd restart and is gone after a reboot.
- **When the record is removed:**
  - when the microphone is detached;
  - when the qube shuts down;
  - when its AudioVM shuts down or starts again;
  - when qubesd starts and the qube or its AudioVM is not running.

  Removing it also sets dom0's own `/audio-input-config/<qube>` to "0" if it was "1".
- **After a qubesd restart:** the microphone is listed only from that record, and only while the qube is running. The listing never uses what an AudioVM's QubesDB says, dom0's included (only the one-time step below reads dom0's).
- **Before this update:** an attachment made with dom0 as the AudioVM has no record yet. It is recorded once, when qubesd loads the qube, if the qube is running and the microphone is not denied.
- **`audiovm` changes:** a recorded attachment moves to the new AudioVM, unless the microphone is denied for that qube. dom0 stops enabling it if dom0 was the old AudioVM.

**Evidence** (`logs/v3/h03-<b>.log`):

| Check | Upstream | v2 | v3 |
|---|---|---|---|
| Original h03 tests | 1/4 | 4/4 | 4/4 |
| Upstream `test_mic.py` (main only) | 9/9 | | 9/9 |
| lane7 `test_h03_mic_qubesd_restart.py`, **unchanged** | 2/2 (it trusts sys-audio) | 1/2 | **1/2** (item 4) |
| lane7 test with dom0 in `app.domains`, like qubesd | 2/2 | 2/2 | 2/2 |
| Record life cycle (`tests/repair/test_h03_v2_dom0_record.py`) | 4/9 | 9/9 | 9/9 |
| First review checks | 0/2 | 2/2 | 2/2 |
| Second review, assertion version (`test_gf_h03.py`, real qubes store) | 0/3 | 0/3 | 3/3 |

**What changes for users:**
- A microphone attached through `sys-audio` *before* this update has no dom0 record. After the qubesd restart that installs the update, dom0 shows it as not attached while `sys-audio` still has it enabled. This lasts until that qube or `sys-audio` restarts.
- Qubes that use dom0 as their AudioVM are not affected.

## 4. `11330c`: audio daemon when a stream fails

**What it does:**
- **Killed stream:** if PulseAudio kills a stream (`PA_ERR_KILLED`, for example "Terminate" in pavucontrol) while the connection is up:
  - the daemon drops that stream at once;
  - it stops watching the qube's vchans until the reconnect, so no command from the qube reaches a dead stream;
  - it reconnects to PulseAudio after 100 ms, and the vchans to the qube stay open.
- **Recording:** the recording state the qube asked for is kept, so recording resumes after the reconnect.
- **Any other stream error:** the daemon stops, as with the original patch.

**Smaller fixes:**
- a recording stream that fails to connect or to disconnect is freed (the next attach used to hit an `assert`);
- `pa_stream_readable_size()` is read correctly: it returns an unsigned value, `(size_t) -1` on error;
- data is only read from a stream that is ready;
- the read and write callbacks are cleared before the streams are freed;
- the drain callbacks ignore a stream that is no longer current instead of asserting;
- the pidfile path is freed.

All earlier fixes are kept.

**Evidence** (`logs/v3/11330c/`, `logs/v3/gemini-final-reproducers-v3.log`):
- **Builds:** fc41 (gcc 14.3.1) and fc44 (gcc 16.2.1) with `-Wall -Wextra -Werror -fsanitize=address,undefined`: 0 warnings. That covers the real `pacat-simple-vchan` with the upstream Makefile, plus 7 harnesses that include the real `.c` file.
- **Original tests:** the original 11330c test fails upstream (with 2 sanitizer reports) and passes on v3. The real-libpulse test passes on v3. 0 sanitizer reports on v3.
- **Each scenario below:** fc41 and fc44 × main and r43, with ASan, UBSan and LSan.

| Scenario | Upstream (measured in the v2 round) | v2 | v3 |
|---|---|---|---|
| Missing sink (`PULSE_SINK=nonexistent_sink`) | tight loop of restarts | stops after 1 try | **stops after 1 try, 0 reports** |
| Playback stream killed (3 runs each) | reconnects by reopening everything | reconnects to PulseAudio only | **the same, 12/12, vchans stay open, 0 reports** |
| Recording stream killed (3 runs each) | same as above | same as above | **the same, 12/12** |
| Qube was recording when its stream was killed (2 runs each) | recording resumes | recording resumes | **recording resumes, 8/8**; without the kept recording state it stays paused, 8/8 |
| Second review: dead stream used during the 100 ms (18 runs) | (no 100 ms window) | the daemon exits or crashes in 12 of 18 | **stays up in 18 of 18, 0 reports** |

**Not covered:**
- A transient stream error other than a kill, such as a timeout, stops the daemon, as with the original patch.
- The vchan is a stub in every test here; no test ran on Xen.

## Other checks

- **Upstream code:** every base is still the current upstream head (`git ls-remote` at 01:38 UTC on 4 December, `logs/00-upstream-heads-v3.1.txt`).
- **Export** (`scripts/export-r3.sh`, `logs/00-export-verify-r3.log`):
  - Only the 4 `11317c` and `h02` patch files were regenerated.
  - The other 6 files have the same SHA-256 as in version 3 (`history/v3/00-output-patch-sha256.txt`).
  - Each patch is one commit on `fix/security-hardening`, made with `GIT_MASTER=1` and the `Co-authored-by: sisyphus-dev-ai` line.
  - All 10 `.patch` files apply with `git am --whitespace=error` on the upstream bases.
  - The `verify/` trees built from them are identical to the commits.
- **Other verified patches** (`logs/v3/series-compat.log`, with the SHA-256 of every patch used): the patches apply together with the other verified patches of the same repositories, and the affected tests, including all three Gemini reviews, pass on every combined tree:
  - core-admin: `11318`, `11319` and `11317a`, plus the companion `qubes-core-admin.patch` first or last on main. That companion patch does not apply to release4.3 even on its own, which was already true before this work.
  - client: `11317b` and `h08-01`, in both orders.
  - qrexec: `11331a`, in both orders.
  - gui-daemon: `11316`, `11330a` and `w2-5-05`, in both orders.
- **Format and lint** (`logs/v3/lint-format.log`):
  - `black -l 80` is clean on the 18 changed Python files of core-admin, qrexec and gui-daemon.
  - The client is not black-formatted upstream (its CI runs only pylint). The 11317d lines in `app.py` are untouched by black. The new test in `qubesadmin/tests/app.py` uses the same style as the tests around it.
  - `pylint` gives the same messages as upstream for every changed module.
- **Secret scan** over the patches, this file, `delta/`, `history/`, `logs/`, `scripts/` and `tests/`: 0 matches (`logs/v3/secret-scan.log`).
- **A fix in my own scripts:** until this round, the `exit=` values in `logs/v3/run-all.log` were always 0, because `step()` read `$?` after `$(date)`. Print-only Gemini scripts had the same problem in `logs/v3/<patch>-<b>.log`, where the code of `grep` was shown instead. Both are fixed. The results themselves were always read from the logs.

## Files

- **Patches:** the 10 `*-{main,r43}.patch` files. SHA-256 sums are in `logs/00-output-patch-sha256.txt`.
- **Changes:**
  - `delta/` (original → v3.1)
  - `delta/v3-to-v3.1/` (v3 → v3.1, for `11317c` and `h02`)
  - `delta/v2-to-v3/` (v2 → v3)
  - `delta/v1-to-v2/` and `delta/vs-gemini/` are from version 2; they are also in `history/v2/delta/`.
- **Tests:**
  - `tests/gemini-r3/orig/`: the third review's files unchanged, with SHA-256 sums.
  - `tests/gemini-r3/test_r3_*.py`: assertion versions of its Python checks.
  - `tests/gemini-r3/adapted/`: the copy that goes on after a refusal, and its diff.
  - `tests/gemini-final/`: the same for the second review.
  - `tests/gemini/`: the first review's scripts and checks.
  - `tests/repair/`: new tests, including the h02 random check `h02_v3_vs_v2_diff.py`.
  - `tests/lane7/`, `tests/orig/`: copies of the lane7 and original tests.
- **Logs:**
  - `logs/v3/` for versions 3 and 3.1; `logs/v3/run-all.log` lists the final runs.
  - `logs/v2/`, `logs/` and `history/` for earlier versions.
- **Scripts:**
  - `scripts/run-all-v3.sh` runs every Python and combined-tree check in order, including both Gemini runners.
  - The C builds and runs are `scripts/build-pacat-in-container-v3.sh`, `run-pacat-unit-in-container-v3.sh`, `run-stream-kill-matrix-v3.sh`, `run-noentity-loop-v3.sh` and `run-rec-resume-v3.sh`.
  - Rerunning the reviews:
    - the second review: `run-gemini-final-reproducers.sh <label> <patch dir>`;
    - the third: `run-gemini-r3-verification.sh <label> <patch dir>`.
  - Editing steps:
    - this round: `edit_11317c_r3.py` and `edit_h02_r3.py`;
    - earlier rounds: the other `edit_*.py` files.
  - Export:
    - this round: `export-r3.sh`, which writes only the `11317c` and `h02` files;
    - all 10 files: `export-and-verify-trees-v3.sh`.
  - The secret scan is `secret-scan.sh`.
- **Trees:**
  - `wt/`, `wt2/`, `wtc/`: commits (tag `repair-v3` = version 3)
  - `verify/`: built from the exported patches
  - `v3tree/`, `v2tree/`: versions 3 and 2
  - `series-v3/`: combined with the other verified patches
  - `pretest-v3/`: new tests on old code
