# qubes-core-admin-client#544: no GUI checks in an audio-only qube

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/544, branch `fix/qvm-start-daemon-audio-only-spawn`, rebased on `main` e0746d6 and split into three commits (a test that passes before and after, the fix, a test that needs the fix):

- `c4ecc44` tests: start stubdomain GUI for a spawned HVM
- `a4b255e` qvm-start-daemon: skip GUI checks in audio-only qubes
- `ef8a939` tests: check that audio-only qubes skip GUI checks

Tree of the final branch: `9b6534d2e73bbbe617ddc56a038ec62ce7d42058`. The fix (`qubesadmin/tools/qvm_start_daemon.py`, two changed lines) is byte-identical to the commit tested live on 12 Dec.

## What breaks

With a separate audio qube (sys-audio from the `qvm.sys-audio` formula, `audiovm` service only), each start of a watched HVM qube that uses it makes `qvm-start-daemon` in the audio qube call `admin.vm.feature.CheckWithTemplate+gui`. The sys-audio policy denies it: dom0 logs the denial and Qubes OS 4.3 shows a "Denied" notification. QubesOS/qubes-issues#10534; marmarek agreed with this diagnosis there.

## Live test (12 Dec, same code)

Bare-metal Qubes OS 4.3.2 (`logs/environment.txt`), an audio qube set up like `qvm.sys-audio` (Fedora 44, `audiovm` only, the formula's policy), an HVM qube using it. Stock `python3-qubesadmin` 4.3.36 in the audio qube against 4.3.36 with the fix (cherry-picked onto `release4.3`, code hunk unchanged, Fedora 44 RPM).

| one start of the HVM | 4.3.36 | 4.3.36 + fix |
|---|---|---|
| dom0 log `CheckWithTemplate+gui ... denied` | 1 | 0 |
| "Denied: admin.vm.feature.CheckWithTemplate+gui" notification | shown | not shown |
| `CheckWithTemplate+audio`, `+audio-model` | allowed | allowed |
| `pacat-simple-vchan` for the HVM, "Connected to device qubes-sink" | yes | yes |

The notification is on the full-screen screenshot `544-stock-denied-notification.png` of the earlier record (the trace's own notification counter printed 0 in both runs: it did not catch this notification, which the screenshot shows). Record, traces, screenshots and the screen recording: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e392257d67b81fdb0526be7d68ebc96d0f5c3e0b/proofs/QubesOS__qubes-core-admin-client__544/README.md

The PR body quotes the dom0 policy log with role names (`sys-audio` for the audio qube, `test-hvm` for the HVM). The raw logs use throwaway qube names with a lane prefix; this page uses role names.

## Unit tests and CI on this branch (16 Dec)

Container: GitLab's `qubesos-ci` image plus the CI jobs' packages (`logs/Containerfile.ci`), run as `gitlab-runner` with `ENABLE_SLOW_TESTS=1` (`logs/ci_job.sh`).

Three arms (`logs/unit-arms-544.log`): `test_043_domain_spawn_audiovm_only` fails on main e0746d6, passes on the branch, fails with the fix reverted; `test_044_domain_spawn_guivm` (the GUI qube schedules the stubdomain qubes-guid) passes in all three.

| run | commit | pylint exit | tests run | errors (same on main) |
|---|---|---|---|---|
| base-e0746d6 | `e0746d6fe3` Merge remote-tracking branch 'origin/pr/549' | 0 (10.00/10) | 893 | test_071_validators, test_300_r4_no_space |
| 544-c1 | `c4ecc44565` tests: start stubdomain GUI for a spawned HVM | 0 (10.00/10) | 894 | test_300_r4_no_space |
| 544-c2 | `a4b255ee53` qvm-start-daemon: skip GUI checks in audio-only qubes | 0 (10.00/10) | 894 | test_300_r4_no_space |
| 544-c3 | `ef8a9393ab` tests: check that audio-only qubes skip GUI checks | 0 (10.00/10) | 895 | test_300_r4_no_space |

`test_300_r4_no_space` needs a tmpfs mount the container does not allow; `test_071_validators` fails intermittently on an Xlib connection reset under xvfb (also on main).

## Not covered

- A real sys-audio with a PCI sound card (the audio qube had no device and played to its `qubes-sink`).
- A combined GUI and audio qube live (that code path is unchanged).

Written with AI assistance: AI models ran these tests and wrote this page, and nothing on it was checked by hand.
