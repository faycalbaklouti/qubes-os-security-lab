# qubes-video-companion#49: malformed webcam entries in a qube's QubesDB, tested in dom0 on Qubes OS 4.3.2

A malformed webcam entry in a qube's QubesDB makes `qvm-device webcam list` in dom0 fail for that qube. With this PR, the bad parent or format is ignored and the webcam is still listed.

The revision of https://github.com/QubesOS/qubes-video-companion/pull/49 has two commits on `main` `b9a06e94`. The fix is `49535aa0` and the test is `a281b9ff`. Their tree is `7d9f2b5ade4b8a0585ba6b6c333d21d9b583f9be`.

| Case, written alone by root in the backend qube | stock (`main` + test commit) | this branch |
|---|---|---|
| no parent (control) | listed | listed |
| parent `usb:2-1`, USB device present (control) | listed as "Logitech, Inc. Webcam C270" | listed as "Logitech, Inc. Webcam C270" |
| parent `webcam:dev-video0` (the webcam itself) | list fails, 46 `RecursionError` tracebacks | listed as plain "Camera" |
| parent `nocolon` | list fails, `ValueError` | listed as plain "Camera" |
| parent `usb:` and 60 digits | list fails, `qubesdb.Error` | listed as plain "Camera" |
| formats `640x480x30`, `\377\376640x480x30`, `320x240x15` | list fails, `UnicodeDecodeError` | listed, formats `640x480x30 320x240x15`, one "Invalid format" warning |
| the new test `test_023_webcam_malformed_qubesdb` | ERROR, `RecursionError` | PASS |

The listing cases and the test ran in three arms: stock, this branch, stock again. Both stock arms gave the same result.

## How it was run

I built the dom0 package from its RPM spec in a Fedora 41 container. One build is `main` plus the test commit (stock, release tag `rv3vc2base`). The other is this branch (`rv3vc2fix`). `t49.log` prints the hash of the installed extension for each arm.

The package wasn't installed before the test. Each arm installed it with `rpm -Uvh --nodeps` and restarted qubesd. The skipped dependencies are for the dom0 sender, not for the qubesd extension. The package was removed at the end.

The backend qube is a throwaway AppVM with no network. Root in it wrote one case at a time with `qubesdb-write`, as a broken or compromised webcam qube could. After each write, `t49.log` records the listing, the answer of qubesd to the device query and the qubesd journal.

The repository runs its integration tests through `qubes.tests` with qubesd stopped. That run couldn't boot its test qubes on this system: "Cannot connect to 'test-inst-view' qrexec agent for 600 seconds" (`integ-*.log`). So `run023.py` calls the shipped `test_023` method, imported unchanged from the installed test package. It runs with qubesd up and a thin stand-in for the test source qube, whose `run()` uses `qvm-run`. The setUp of the framework, which creates the qubes and checks the QVC feature, wasn't exercised.

CI runs two commands, shellcheck and pylint. Both pass on `main`, on the fix commit and on the test commit (shellcheck exit 0, pylint 10.00/10, see `ci-lint.log`). They ran in a Fedora 41 container with shellcheck 0.10.0 and pylint 3.3.7.

## Environment

Qubes OS 4.3.2 running inside a virtual machine, with `qubes-core-dom0` 4.3.53. The USB extension is 4.3.6, Xen is 4.19.6, the dom0 kernel is 6.18.64 and the template is `fedora-44-xfce`. KSM is off in this dom0.

## Not covered

- Attaching a webcam. The tests `test_021` and `test_022` ended in errors because their qubes didn't start (`integ-2-rv3vc2fix.log`). The change doesn't touch the attach path or the format check of attach options.
- A physical webcam.

## Files

| File | What it is |
|---|---|
| `t49.log` | listing cases, three arms |
| `test023.log` | `test_023`, three arms |
| `integ-1-rv3vc2base.log`, `integ-2-rv3vc2fix.log`, `integ-3-rv3vc2base.log` | the `qubes.tests` runs that didn't complete |
| `attempt-1-no-mirror.log`, `attempt-2-qrexec-timeout.log`, `attempt-3-qrexec-timeout.log` | earlier starts that stopped before the first listing |
| `ci-lint.log` | CI lint on each commit, and the package builds |
| `t49.sh`, `t49-023b.sh`, `integ-run.py`, `run023.py` | the scripts |
| `0001-*.patch`, `0002-*.patch` | the two commits |

Written with AI assistance: AI models found the bug, wrote the fix, the test and this page, and ran every test on Qubes OS 4.3.2, with nothing checked by hand.

<!-- models: QubesOS/qubes-video-companion#49 -->
## Models used for each step of QubesOS/qubes-video-companion#49

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (11 Dec; RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB, session ses_d9bc0b9bfffe78gFZE26r2gHX1) |
| verification | earlier: Claude Opus 5.5 (12 Dec bare-metal run of the old head, lane L2-e2e-gui; attribution.json); this revision: Claude Opus 5.5 (16 Dec, this lane: CI lint and package builds in containers, three-arm listing run and three-arm in-process test_023 run on Qubes OS 4.3.2) |
| code | Claude Opus 5.5 (16 Dec, this lane: fix and test written again from main, because DEEP-ATTRIB records Gemini 4 Carbon as the author of the original commit 8cc65e2; commit messages by Claude Opus 5.5). No code reused from RESUBMIT-CODE-video-companion-w2 (no readable transcript). |
| review | earlier: Claude Opus 5.5 (JQ4-L2b, 12 Dec; attribution.json), this lane: GPT 6.3 Astra (council round 1 plan, round 2 patch, round 3 shape: ship on tree 7d9f2b5a; body round 1 cuts and reader) |
| text | earlier: Gemini 4 Neon (original body) and Claude Opus 5.5 (12 Dec edit, JQ4-L2b) per attribution.json; this body: Claude Opus 5.5 (prose_writer.py draft in a clean context, MODEL.txt claude-opus-5-5; folds arranged, two facts restored after the cuts and the disclosure sentence by Claude Opus 5.5 in this lane), cuts by GPT 6.3 Astra |
| kind judgement | original tag: unknown (attribution.json has no record); [bug:low] kept by Claude Opus 5.5 in this lane (denial of service only, same tag as QubesOS/qubes-issues#11381, P: minor), agreed by the GPT 6.3 Astra critic in round 1 |
<!-- /models: QubesOS/qubes-video-companion#49 -->
