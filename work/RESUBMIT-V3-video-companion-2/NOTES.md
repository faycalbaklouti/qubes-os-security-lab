# RESUBMIT-V3-video-companion-2 lane notes

Host: aws2 (`qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Lane dir on the lab host: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-video-companion-2/
Model: Claude Opus 5.5 (`lane.conf`: `anthropic/claude-opus-5-5 high`; `family.note`: "Fable unavailable at start ... writer=anthropic/claude-opus-5-5"), the writer gate's choice while Fable 5.2 access is constrained.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T07:05:00Z
guide read: qubes-video-companion 2026-12-16T07:05:00Z (references/repos/qubes-video-companion.md)

## PR 49: state read 2026-12-16 07:05 UTC

GITHUB-SNAPSHOT taken 2026-12-16T06:16:18Z: head `8cc65e2e89a6a01e84e127f322589a84a7e7016d`, base `main` `b9a06e94a758964304aa1cdee7e821c888cecc3b` (also `git fetch` of `pull/49/head` and `origin/main` at 07:10 UTC), one commit, no review, no comment, no label. QubesOS/qubes-issues#11381 has labels only. No reply is owed.

Duplicate check: docs/submissions.md lists only our #48, #49 and qubes-issues#11380/#11381 for this repository. JUDGE-QUEUE has no item for #49 (items: issue-edits for #11380/#11381 and the PR-48 revision). The earlier rework RESUBMIT-CODE-video-companion-w2 queued nothing for #49, stopped after plan round 1 (incomplete) and has no transcript on aws2 (`/srv/lanes/RESUBMIT-CODE-video-companion-w2` doesn't exist on this boot), so its commit `dc1cc656` counts as unverified code and isn't reused. This lane works on the existing PR.

Code authorship (DEEP-ATTRIB, RESUBMIT-ATTRIB/attribution.json): `8cc65e2` was written by Gemini 4 Carbon (session ses_d9bc0b9bfffe78gFZE26r2gHX1, 10 of 11 added lines). So every changed line is written again here by Claude Opus 5.5 with the edit tool.

## Owner note (C1.2)

1. Owner: `WebcamDevice._get_parent_device()` (parent value) and `WebcamDevice.formats` (format values), both untrusted QubesDB input from the backend qube.
2. Existing pieces: full-match bytes regex then decode (`attachment` with `connected_to_re`); `format_re` with its warning branch; the USB extension's `usb_device_re` (qubes-app-linux-usb-proxy `core3ext.py:109`) for the USB port grammar.
3. Siblings: `scripts/udev-handler` writes only `usb:<busnum>-<devpath>`; the USB extension says "A USB device has no parents" and turns the identifier into `/qubes-usb-devices/<ident>`, limited by `QDB_MAX_PATH` 64 in the QubesDB client.
4. Places changed: `parent_re` (new, next to the other regexes), `_get_parent_device`, `formats`; `_sanitize` and `import string` deleted (no user left).

## Duplication (C3.7)

| Expression | main | PR head 8cc65e2 | this branch |
|---|---|---|---|
| `log.warning("Invalid format")` | 1 | 2 | 1 |
| `_sanitize` (definition + calls) | 2 | 1 (definition only, dead) | 0 |
| module-level validation regexes | 4 | 5 | 5 |
| `.decode("ascii"` in core3ext | 3 | 4 | 3 |

The fifth regex is for a new field, which the guide says reuses this pattern.

## Size (C3.1)

`git diff --shortstat origin/main`: PR head `1 file changed, 15 insertions(+), 5 deletions(-)`; this branch `2 files changed, 28 insertions(+), 20 deletions(-)`, of which the fix commit `1 file changed, 8 insertions(+), 20 deletions(-)` and the test commit `1 file changed, 20 insertions(+)`. Non-test code: 28 changed lines (8 added, 20 removed), under 30. The revision answers no size comment (there is none), and the non-test part is smaller than the PR head's (+8 against +15).

## Must keep working (C1.5)

A webcam with a valid USB parent shows the parent's details; a webcam with no parent is listed; valid formats stay listed; attach and attach with a format option through `qvm-device` (test_021, test_022); `on_device_pre_attach_webcam` and `on_device_assign_webcam` still check the user's format with `format_re` (unchanged).

## CI

Fedora 41 container, shellcheck 0.10.0, pylint 3.3.7 (`work/ci-build*.log`): CI's two commands on `main` `b9a06e9`, on `64ee484` and on `01f07ac`: shellcheck exit 0, pylint 10.00/10; py_compile of `core3ext/qvc/__init__.py` and `tests/qvctests/integ.py` ok on each. (Earlier commits `f2ad487`/`e0a0435`, with the first regex, also clean.)

## Lab

e2e1-lab3-dom0 (Qubes OS 4.3.2, `qubes-core-dom0-4.3.53`, Xen runtime 4.19.6-7, dom0 kernel 6.18.64, KSM run=0). aws3 and aws4 didn't answer SSH (connection timed out, 07:15 UTC), perf2bm and perf3bm had their LOCK held, so this standing lab, quiet since 03:46 UTC with its LOCK free, was used with throwaway qubes under its LOCK. Run started 07:22:51Z (`/root/e2e/RV3VC2/logs/run.log`). A first start attempt at 07:21Z did nothing: `&` backgrounded the whole copy-and-start chain and it died with the SSH session; nothing was copied or changed.

### Lab outcome (16 Dec)

- Attempt 1 (07:22Z): the template clone couldn't reach the Fedora mirrors (`Curl error (56)`), so the QVC VM package didn't install; stopped at the feature check, cleaned up. Fixed by shipping `v4l-utils` and its three libraries and installing offline.
- Attempts 2 and 3 (07:54Z, 08:28Z): the backend qube booted but its qrexec agent didn't connect in 120 s. On this lab a new AppVM defaults to 120 even with the template at 600, so `qrexec_timeout=600` is now set on the qube itself and, in the harness only, on the test framework's qubes.
- Run 4 (08:59Z to 11:58Z): the listing cases in three arms, all as expected (stock: four failures with `RecursionError` x46, `ValueError`, `qubesdb.Error`, `UnicodeDecodeError`; branch: all list, 0 tracebacks, USB-parent control intact, formats `640x480x30 320x240x15`). The `qubes.tests` runs didn't complete: arm 1 hit a harness bug (test instances built wrongly, fixed), arm 2's `test_021`/`test_022` errored because the view qube's qrexec agent didn't connect in 600 s and the arm hit its 3600 s timeout, and arm 3's `test_023` hung because qmemman couldn't free memory (`sys-firewall` "did not react to memory request", about 4 GB held). Keeping qubesd stopped also made another lane's qrexec calls fail (policy daemon `qubesd_call` errors 11:18Z, 11:26Z), so I stopped the run at 11:57Z.
- In-process `test_023` (11:59Z to 12:06Z): the shipped test method, imported from the installed package, run against the installed extension with qubesd up: stock ERROR `RecursionError`, branch PASS, stock ERROR `RecursionError`. The leftover `test-inst-*` volumes from the stopped framework run were removed. Cleanup: 0 qubes, 0 volumes of this lane left, `rpm -V qubes-core-dom0` 1 line before and after, LOCK released. Every step is in SWAP.log.
