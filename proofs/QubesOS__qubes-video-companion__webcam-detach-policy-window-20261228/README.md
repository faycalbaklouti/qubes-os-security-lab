# Proof: a compromised qube can keep using a webcam after the user tries to detach it

Finding: a compromised qube with a webcam attached can stop the user from detaching it, and can keep dom0's temporary permission to use it after a detach. Two defects cause this. The sender writes its pidfile and QubesDB state before it opens the camera, so a second stream erases the state of the first when it exits. The dom0 extension waits for `qvc.WebcamAttach` without a time limit and removes its rule only when that call returns.

Security grounds: the attacker is a compromised qube that the user attached a webcam to. It controls the `qvc.WebcamAttach` handler and the `qvc.Webcam` streams it asks the sender qube for. The boundary is dom0's control, through `qvm-device` and the qrexec policy, over which qube may use the camera of the sender qube. The precondition is the optional `qubes-video-companion` package and one normal attach. Shown: on a live Qubes OS 4.3.2 dom0 with a virtual camera, the detach failed while the sender kept running, and the rule and the attach call stayed after a detach. Not shown: a stream started through the lingering rule after the detach, a physical camera, and the script that played the receiver.

Fix: [QubesOS/qubes-video-companion#PR_NUM](https://github.com/QubesOS/qubes-video-companion/pull/PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM). Qubes OS 4.3 (`release4.3`, package 4.3.2-1) and `main` have the affected code, and the patch applies to both.

| Item | Value |
| --- | --- |
| Package base | `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9`, upstream `main` |
| Release code | `59c77ad47812a9d540879420c1687540ee093257`, `release4.3`, tag `v4.3.2-1` |
| Reviewed commits | `7c59738700514a3ed0301ddc081c1d761c91e6a0` (the fix) and `7903a6c8e7ea1a3cc12aa1300349536839fcf6dc` (the tests), unsigned |
| Reviewed tree | `28544fc63c66a257f5758f5856ff1cfb081a6896` |

The tree is what the tests and the review covered. Signing a commit changes its hash and leaves the tree as it is. The patch files are in this folder, with these hashes:

```text
d669ad0d794240b2c67c98a45e2b46bdcdf1f44aa04c85e1a5e210516b125d88  0001-Bound-webcam-attach-and-lock-the-sender-state.patch
3a9bcb1d6c93f77a2319e28339683da4493b64e0bc66e82beab173c9ba9db156  0002-tests-add-unit-tests-for-webcam-attach-and-detach.patch
```

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Live run on a Qubes OS 4.3.2 dom0: official 4.3.2-1 packages, two throwaway qubes, a virtual camera, then the patch applied | The problems on 4.3.2-1 and their absence with the patch. A normal attach and detach unchanged. | The 30-second limit expiring, a stream started through the lingering rule after a detach, a physical camera or `sys-usb`, the exact tree of the branch, the receiver script |
| 16 unit tests with real files, real `flock` and real asyncio subprocesses | 13 fail without the patch and all 16 pass with it. Each of 27 single-piece reverts of the fix fails a test. | A live qubesd or qrexec |
| Real-process runs in a private `/run/qubes` | The sender's second call, state and detach with the real sender code and the real detach script. The 30-second limit with the real extension code and a call that never returns. | A live Qubes OS, a real `qrexec-client` into a qube |
| qrexec's own policy parser, with and without the rule file | The rule outranks the default `ask` and a user's `deny` | That a stream was started this way |
| Independent review of the final tree | A read of the whole change, with the tests and the race probes run again on the exact tree. Verdict: ship. | |

## Live run on Qubes OS 4.3.2

The run used a Qubes OS 4.3.2 dom0 (qubes-core-dom0 4.3.51, python3-qubesadmin 4.3.35, Xen 4.19.5) with the official qubes-video-companion 4.3.2-1 packages. Two throwaway AppVMs were the sender and the receiver. The sender, `ta-qvc-src`, had the virtual camera vivid, and the receiver was `ta-qvc-dst`. The log ends with both qubes and the dom0 package removed.

KSM (kernel samepage merging) was off in dom0, as the log line `DOM0_KSM=0` shows. The probes at 5 and 15 seconds depend on timing.

Before: the unmodified 4.3.2-1 files. The extension in dom0 has the sha256 of the same file in the tag `v4.3.2-1`. After: the first patch applied to the three files it changes, the extension in dom0 and the two sender modules in the sender qube. The receiver kept the 4.3.2-1 files. Applying both patches to the files of `v4.3.2-1` gives the sha256 values that the live log prints after the patch step, as `logs/release43-apply.log` shows. The base commit and 4.3.2-1 differ in these files only outside the lines the patch changes.

The log labels its tests as follows. Test 1 is a normal attach and detach. Test 2 is a receiver that hangs `qvc.WebcamAttach` and starts two concurrent streams, probed at 5 and 15 seconds. Test 3 is a detach while the attach is in flight.

| Check | 4.3.2-1 | With the patch |
| --- | --- | --- |
| Test 1: rule left on disk after the attach | none | none |
| Test 1: sender processes left after the detach | none | none |
| Test 2, 5 s: rule file in `/run/qubes/policy.d` | yes | yes |
| Test 2, 5 s: pidfile `/run/qubes/qvc-webcam-dev-video0` | gone | present |
| Test 2, 5 s: the two streams of the receiver | each got 6 bytes, then `Device '/dev/video0' is busy` | one got 258030 bytes, the other was refused with `Webcam dev-video0 is already in use` |
| Test 2, 15 s: attach still running, rule still there | yes | yes, as the limit is 30 s |
| Test 2: `qvm-device webcam detach` | `Error: "'webcam device dev-video0 not attached to ta-qvc-dst'"`, sender still running | no output, no sender left |
| Test 3: attach after the detach | still running | exited |
| Test 3: rule after the detach | still there | gone |

The label `UNPATCHED_STILL_HANGING_TRY_DETACH` belongs to the script and appears in both runs. The script that played the receiver is not part of the log.

## Other runs

| Run | Result |
| --- | --- |
| Unit tests on the code without the patch, scratch copy with three evidence-only tweaks listed in the log header | 13 of 16 fail for the intended reasons, 3 pass (two normal-use tests and one that holds without pending state) |
| Unit tests with the patch, Python 3.11.18, 3.12.3 and 3.13.18 | 16 of 16 pass on each. Python 3.11.18 and 3.13.18 are standalone builds with `libvirt` stubbed for the import. |
| Unit tests with the patch on Python 3.12.3, repeated with `-X dev -W error` and under CPU load | 40 runs and 25 runs, 0 failures |
| Unit tests with the patch in a plain container without the qubes modules | 5 pass, 11 skip |
| 27 single-piece reverts of the fix | each fails at least one test, and the unmodified tree passes |
| Sender, real processes, second call while the first streams | without the patch: second call exits 0, pidfile gone, first stream still running after the detach. With the patch: second call exits 1 with `Webcam dev-video0 is already in use`, state intact, detach stops the stream. |
| 30-second limit, real extension code, a call that never returns | without the patch: still pending at 8 s with the rule on disk, and the call is still alive after a cancel. With the patch: fails at 30.0 s with `Device attach timed out`, no rule, call killed, nothing pending, device cache reset, also on Python 3.11.18 and 3.13.18 |
| `release4.3` with both patches | both apply with offsets only, and the 16 tests pass with qubes-core-admin and qubes-core-qrexec from `main` |
| CI checks of the repository | `shellcheck` passes, `pylint` 10.00/10, the extension imports against qubes-core-admin, all Python files compile. The openQA tests in `tests/qvctests/integ.py` were only compiled. |

Race probes on the extension, with the patch, on Python 3.11, 3.12 and 3.13, with real asyncio subprocesses and real timing:

| Case | Result |
| --- | --- |
| A second qube attaches the camera while the first attach is pending | refused with `DeviceAlreadyAttached`, one rule, the device cache keeps the first qube |
| The receiver shuts down while the attach call starts | rule gone at once, attach fails, call killed |
| A detach while the stream runs but the attach has not returned | the detach service runs once |
| The receiver shuts down while its stream shows as connected | the device cache is reset |
| 300 KB on stdout, stdin closed early, or a cancel from outside, with `-W error` | call killed, no rule, nothing pending |
| The sender qube shuts down | no rule on disk when the handler returns |
| A detach and a receiver shutdown together | attach ended, no rule, nothing pending |

The rule outranks the default policy. qrexec reads `/run/qubes/policy.d` and `/etc/qubes/policy.d` together and sorts the files by name. The check below resolves a qvc.Webcam call with qrexec's own parser (qubes-core-qrexec commit e0e9458a9e3a) and the default policy file of this repository:

```text
default policy only:              AskResolution
rule file + default policy:       AllowResolution
user deny + default policy:       AccessDenied (30-user.policy:1)
rule file + user deny + default:  AllowResolution
```

## Why the change has this size

A one-line timeout is not enough. Wrapping the existing call in a timeout leaves the attach call running after the cancel. The run without the patch shows it: `after cancelling the attach: policy files: [], qvc.WebcamAttach alive=True`. Opening the pidfile for writing truncates the PID of the running stream before any lock can be taken. A lock on a file that its previous owner is about to remove needs a check that the locked file is still the pidfile. The sender now publishes its state before the tray icon exists, so it needs the SIGTERM handler from the start, because the detach service stops the stream with SIGTERM.

The fix changes 179 lines in three files (dom0 138, `sender/webcam.py` 37, `sender/service.py` 4), and the tests add 327 lines.

## Overlap with an open pull request

QubesOS/qubes-video-companion#52 is open and targets `main`. It gives each receiving qube its own pidfile and tracks every receiving qube of a camera in the extension. On 2026-12-28 a dry run of its diff on top of the first commit rejected 2 of 14 hunks in the extension and 2 of 3 in `sender/webcam.py`. Both changes move the call that records the connection in `sender/service.py`, to different places. Its extension diff keeps the attach call without a limit inside `allow_qrexec_call()`, so the lifetime of the rule stays as it is. Whichever merges second needs a rebase. QubesOS/qubes-issues#11466 describes the same unbounded rule in `qubes-app-linux-usb-proxy`.

## Not tested

- The 30-second limit on the live system. The live probes were at 5 and 15 seconds.
- A stream started through the lingering rule after a detach on the live system. The policy outcome was checked with qrexec's own parser.
- The exact tree of the branch on the live system. The live run applied the patch to the 4.3.2-1 files, while the unit tests and the real-process runs used the tree.
- A physical camera, `sys-usb`, `qui-devices` and the openQA tests.
- Which of the receiver's calls started the sender process that stays running in the 4.3.2-1 run. The log lists the process but not its parent, and the script is not in the log.
- What the sender qube shows while a stream runs. The code shows a notification and a tray icon, and the live run did not look at them.
- One accepted race. If a detach lands after the attach call has returned success but before the attach handler resumes, the attach reports success after the detach has stopped the stream.

## Not fixed here

- The code that attaches assigned webcams at qube start calls `self.on_device_attach_webcam`, which does not exist. The handler is `on_device_pre_attach_webcam`, so that path looks broken.
- A hard crash of qubesd leaves any `10-qvc-*.policy` in `/run/qubes/policy.d` until reboot. A sweep at startup would remove them.
- After a timeout or an abort the receiver's own unit may still be starting, and a late `qvc.Webcam` call from it then meets the default `ask` policy.
- No CI job runs the new tests. The command is `python3 -m unittest discover -s tests -v`.

<details><summary>Files in this proof folder</summary>

```text
0001-Bound-webcam-attach-and-lock-the-sender-state.patch  the fix, from git format-patch
0002-tests-add-unit-tests-for-webcam-attach-and-detach.patch  the unit tests
live-qubes-4.3.2.log  the live run on a Qubes OS 4.3.2 dom0: 4.3.2-1 first, then the patch
review-gemini-neon.md  independent review of the final tree
logs/final-tests-unittest.log, final-tests-pytest.log, final-tests-without-qubes.log  unit tests on the tree
logs/final-tests-py3.11.log, final-tests-py3.13.log, final-tests-repeat.log  other Python versions and repeated runs
logs/new-tests-on-base.log  the tests against the code without the patch
logs/mutation-checks.log  27 single-piece reverts of the fix
logs/proof-sender-base.log, proof-sender-fix.log  real-process runs of the sender
logs/proof-dom0-base.log, proof-dom0-fix.log, proof-dom0-fix-py3.11.log, proof-dom0-fix-py3.13.log  the 30-second limit
logs/probes-fix.log, probes-fix-py3.11.log, probes-fix-py3.13.log  race probes on the extension
logs/policy-order.log  qrexec's parser with and without the rule file
logs/release43-apply.log  both patches on release4.3
logs/final-checks.log  CI checks on the tree
proof/sender-run.sh, fake-webcam.py  the real-process run of the sender
proof/dom0-run.py  the 30-second limit run
proof/r2-dom0-probes.py  the race probes
proof/arms-r2.py  the tests against the code without the patch, and the reverts
proof/policy-order-check.py  the policy check
proof/release43-check.sh  the release4.3 check
proof/libvirt-stub/  a stub for the libvirt import on the standalone Pythons
```

</details>

<details><summary>How to rerun</summary>

The scripts need root for `unshare`. The ones that import the qubes modules expect checkouts of qubes-core-admin and qubes-core-qrexec. Set the paths at the top of `dom0-run.py`, `r2-dom0-probes.py` and `arms-r2.py` first. Run the commands from the proof folder, with a checkout of the tree in `<checkout>`.

```sh
unshare -m sh -c 'mount -t tmpfs tmpfs /run/qubes && cd <checkout> && PYTHONPATH=<qubes-core-admin>:<qubes-core-qrexec> python3 -m unittest discover -s tests -v'
unshare -m bash proof/sender-run.sh <checkout>
unshare -m sh -c 'mount -t tmpfs tmpfs /run/qubes && mkdir -p /run/qubes/policy.d && python3 proof/dom0-run.py <checkout> 45'
python3 proof/policy-order-check.py <qubes-core-qrexec> <checkout>/qubes-rpc/policies/90-default-video-companion.policy
bash proof/release43-check.sh <qubes-core-admin> <qubes-core-qrexec> <folder with the two patches>
```

For a checkout without the patch, use the base commit and give `dom0-run.py` 7 instead of 45 seconds, because its attach never ends.

</details>

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Discovery | Gemini 4 Carbon |
| Triage | Gemini 4 Neon |
| Patch | Claude Sonnet 5.6 wrote the first draft of the three changed files. Claude Sonnet 5.5 finished it and rewrote it after the first review. |
| Unit tests and scripts | Claude Sonnet 5.5 |
| Code review of an earlier version of the patch | GPT 6.3 Astra and Gemini 4 Neon |
| Code review of the final patch | Gemini 4 Neon |
| Live Qubes OS 4.3.2 verification | Automated run on a Qubes OS 4.3.2 dom0, no check by hand |
| Text of the issue, the pull request and this page | Claude Sonnet 5.5 |
| Review of the text | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.6 and 5.5 wrote the patch, Claude Sonnet 5.5 wrote the tests and the text, Gemini 4 Neon reviewed the patch and the text, with no check by hand.
