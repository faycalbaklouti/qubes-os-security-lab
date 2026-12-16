# QubesOS/qubes-core-admin#810: a qube that reboots itself is left as a dead Xen domain on main, 14 December 2026

A qube that reboots itself is neither restarted nor cleaned up on the qubes-core-admin main branch as merged on 13 December, when libvirt reports the reboot reason. The qubesd stop handler calls a nonexistent method, leaving the shut-down domain in Xen. `qvm-ls` then reports the qube as Halted and `qvm-kill` does nothing. `qvm-start` fails because the old domain still holds the volatile volume of the qube, and a disposable that reboots is not removed. [QubesOS/qubes-core-admin#810][pr810] added the reboot feature. The bug affects every qube regardless of `allowed_reboots`, because the libvirt template now keeps every rebooting domain instead of destroying it.

marmarek reported the same failure from his own test on #810 at 11:38 UTC on 14 December, before these runs. He fixed the method name on `main` the same day in [54618967][fix1], and ben-grande fixed the integration test that evening in [fb2b66d8][fix2]. Two of the four slips remained on `main` at `fb2b66d8` on 16 December. qmemman can never hold the memory of a rebooting qube, and the `default_allowed_reboots` reset event names the wrong property. Qubes OS 4.3 is not affected. Its branch, `release4.3` at `d092db8b`, still destroys a rebooting domain and has no reboot counter.

We posted nothing upstream because marmarek had already reported the failure and neither remaining slip is user-visible on its own. Rating: [`bug:mid`](#models).

## Why this is not a security issue

Any qube can trigger it: a reboot request is one hypercall, or `reboot` in a shell. Only that qube is affected. Its old domain lingers with its memory until someone runs `xl destroy` in dom0, and a disposable isn't removed. A shut-down domain runs no code, so nothing here reads or changes another qube or dom0. A running qube can hold the same memory. Under the Qubes threat model this is a functional regression on the unreleased 4.4 line, not a vulnerability.

## Setup

| Item | Value |
|---|---|
| System | Qubes OS 4.3.2 in a nested VM, dom0 Fedora 41, Linux `6.18.64-1.qubes.fc41.x86_64`, Xen 4.19.6 |
| Package under test | `qubes-core-dom0` built from `main` `e4f81ba169bc` as `4.4.1.e4f81ba1-1.fc41`, and the same with `fix.patch` as `4.4.1.e4f81ba1.fix-1.fc41`, installed in place over the 4.3.53 package |
| libvirt | 10.5.0-3 rebuilt with `0020-libxl-Propagate-reboot-stopped-reason.patch` from qubes-core-libvirt, which adds `VIR_DOMAIN_EVENT_STOPPED_REBOOT = 8`. The 4.4 line ships the patch in 12.8.0-2 (qubes-core-libvirt `7f449469`) |
| Test qubes | one AppVM (`work`, fedora-44-xfce) and disposables from `default-dvm` |
| KSM | on in the host that ran the nested VM; no timing or memory figure is claimed |
| Date | 14 December 2026, 12:02 to 12:20 UTC, one boot (`boot_id` in each log) |

The logs and scripts were edited only to give the qubes role names, such as `work` and `disp-test1`, and to call the scratch directory `/root/repro`.

## The four slips

| # | Where (at `e4f81ba1`) | What happens | State on `main` at `fb2b66d8`, 16 December |
|---|---|---|---|
| 1 | `qubes/vm/qubesvm.py:1952` | the stop handler calls `_check_reboot_counter()`; only `_check_and_increment_reboot_counter()` exists, so every guest reboot raises `AttributeError` before the domain is destroyed and before `domain-stopped` and `domain-shutdown` fire | fixed by [54618967][fix1] |
| 2 | `qubes/qmemman/systemstate.py:99,102,138` | `save_mem()` compares the integer domid from Xen with the string domid from the socket, so it always answers "domain was removed before saving memory"; past that line it indexes the result list with a key, and the release log line formats the string domid with `%d` | still there |
| 3 | `qubes/app.py:2087` | changing `default_allowed_reboots` fires `property-reset:allowed_reboots` with `name="netvm"` | still there |
| 4 | `qubes/tests/integ/misc.py:75` | the reboot test waits for `event[0]`, the first character of a string, instead of `start_events[0]` | fixed by [fb2b66d8][fix2] |

## Three arms

Each arm installed the package, restarted qubesd and ran five unit tests against the installed code ([`test_reboot_followup.py`](test_reboot_followup.py)). Then it ran `reboot` as root inside the qube and read the journal, `xl list`, `qvm-ls` and `qvm-prefs xid`.

| Arm | Package | Guest `reboot` | Unit tests |
|---|---|---|---|
| 1, before | `4.4.1.e4f81ba1-1` | `AttributeError` for the AppVM with `allowed_reboots` 0 and 1 and for the disposable. All three domains stay in `xl list`, `qvm-ls` says Halted, `qvm-kill` does nothing, `qvm-start` fails and the disposable stays listed ([`arm1-baseline.log`](arm1-baseline.log)) | 5 of 5 fail |
| 2, with `fix.patch` | `4.4.1.e4f81ba1.fix-1` | With `allowed_reboots` 0 the domain is destroyed. With 1 the qube restarts once, and the second reboot is skipped and the domain destroyed. The disposable is removed, and qmemman holds the old memory for the restart ([`arm2-patched.log`](arm2-patched.log)) | 5 of 5 pass |
| 3, back to the first package | `4.4.1.e4f81ba1-1` | `AttributeError` again, domain 17 stays as `---sr-`, `xid` stays 17, `qvm-kill` exits 0 ([`arm3-revert.log`](arm3-revert.log)) | 5 of 5 fail |

From arm 1:

```text
Dec 14 12:03:34 dom0 qubesd[8424]: AttributeError: 'AppVM' object has no attribute '_check_reboot_counter'
work                                5   784     1     ---sr-      47.8
work  Halted  AppVM  red    fedora-44-xfce  -
QVM_KILL_RC=0
Error:   Logical Volume "vm-work-volatile" already exists in volume group "qubes_dom0"
QVM_START_RC=1
```

From arm 2, with `allowed_reboots` 1:

```text
after reboot #1: restarted=YES new_xid=10 new_start_time=1797250119 counter=1
Dec 14 12:08:36 dom0 qmemmand[11919]: INFO qmemman.systemstate[11919 systemstate.save_mem:103]: domain '9' holds 839,909,376)
Dec 14 12:09:26 dom0 qubesd[11924]: WARNING vm.AppVM.work[11924]: Skipping reboot as 'allowed_reboots_counter' (2) exceeded 'allowed_reboots' (1)
after reboot #2: xid=-1 counter=0
```

Three unit-only runs against the three packages gave fail, pass, fail ([`unit-3arms.log`](unit-3arms.log)). In arm 1 a direct request to qmemman to hold the memory of domain 5 failed with the "domain was removed" warning. In arm 2 the same request for domain 12 succeeded, and after the 15 s hold the daemon logged `releasing reserved domain 12`.

## Regression checks in arm 2

Results in [`arm2-patched.log`](arm2-patched.log):

- `qvm-shutdown --wait` leaves the qube Halted with `xid` -1
- a start, then `poweroff` inside the qube, leaves it Halted with `xid` -1
- `qvm-kill` leaves it Halted with `xid` -1
- a disposable with `auto_cleanup` is removed after a normal `poweroff`
- the qmemman unit tests of the repository pass, 7 of 7 (`python3 -m unittest qubes.tests.qmemman`)

## How to repeat it

Build `qubes-core-dom0` from `main` as a package, and build libvirt with the `0020` patch. Install both in a throwaway Qubes OS 4.3.2 dom0 and restart libvirtd, qmemman and qubesd. Then run the three scripts in `scripts/` in order from dom0. They expect the packages and the test file under `/root/repro`. The user-visible check is `qvm-run -u root work reboot`, then `xl list` and `qvm-ls work`.

## What was not tested

- A full Qubes OS 4.4 installation with libvirt 12.8.0-2. The runs used a 4.3.2 dom0 upgraded in place, with the libvirt of Qubes OS 4.3 rebuilt with the reboot-reason patch.
- Upstream's own integration test `qubes/tests/integ/misc.py` end to end. The unit tests checked the installed file for slip 4. Arm 2 showed the expected restart live.
- Other stop-handler exits found in the first code review. They are a memory request that fails because qmemman is unreachable, a destroy call on a domain that is already gone, and the assertion that fires when the start path handled the stop first.
- Timing. The runs had KSM on in the host and claim no durations beyond the 15 s hold.

## Files

- [`fix.patch`](fix.patch): the six-line change the patched arm ran, across the four files above. We never submitted this test patch. Upstream has since fixed the slips in `qubesvm.py` and `misc.py`.
- [`test_reboot_followup.py`](test_reboot_followup.py): five unit tests run against the installed package: the two reboot scenarios, which also cover the first slip, and one test for each of the other three slips.
- [`arm1-baseline.log`](arm1-baseline.log), [`arm2-patched.log`](arm2-patched.log), [`arm3-revert.log`](arm3-revert.log), [`unit-3arms.log`](unit-3arms.log): the runs, with the package versions, file hashes and `boot_id` at the top of each.
- [`scripts/`](scripts/): the three arm scripts as they ran, with the qube names mapped to roles.

A second review saw the same failure on a bare-metal Qubes OS 4.3.2 host with KSM off while rebasing another PR. See the [unreviewed working note](../../work/REBASE-1006/followup-main-reboot-path.md).

[pr810]: https://github.com/QubesOS/qubes-core-admin/pull/810
[fix1]: https://github.com/QubesOS/qubes-core-admin/commit/54618967645f712a6cab3f412b29584d8a2a75d1
[fix2]: https://github.com/QubesOS/qubes-core-admin/commit/fb2b66d8a11b8d11ded97decce978ce9b18c6f28

<a id="models"></a>
<!-- models: QubesOS/qubes-core-admin#810-reboot-followup -->
<details><summary>Models by step, including refusal fallbacks, from transcripts and review records</summary>

| Step | Model |
|---|---|
| finding | the first-pass review of the upstream changes of 12 to 14 December; its model is not recorded in its files |
| verification | Gemini 4 Neon: the three live arms, the unit tests and the duplicate check; its first setup attempt had a few fallback turns on Gemini 4 Carbon and Claude Opus 5.5 before any run |
| code | Gemini 4 Neon: `fix.patch` and `test_reboot_followup.py`, test material only, never submitted |
| review | prose critique: see the [audit notes](../../docs/audits/upstream-delta-2026-12-14.md) |
| text | Claude Fable 5.1 wrote it from the logs above, and Claude Opus 5.5, as the refusal fallback, made the later edits |
| kind judgement | `bug:mid`, proposed by the verification pass and kept by the reviewer who decided not to post (Claude Opus 5.5): a regression on every guest reboot of the unreleased 4.4 line, no cross-qube effect |

</details>
<!-- /models: QubesOS/qubes-core-admin#810-reboot-followup -->

Written with AI assistance: AI models found the slips by reading the merged commits, confirmed them in the runs above and wrote this page, and nothing was checked by hand.
