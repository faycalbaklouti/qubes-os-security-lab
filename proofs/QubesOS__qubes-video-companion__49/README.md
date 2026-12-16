# qubes-video-companion#49: core3ext with malformed webcam QubesDB entries, live in qubesd on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-video-companion/pull/49, head `8cc65e2e89a6a01e84e127f322589a84a7e7016d`.

A qube that offers webcams writes their description into its own QubesDB. With the `release4.3` qubesd extension, three malformed entries make every `qvm-device webcam list` fail with an unhandled exception in qubesd (`RecursionError`, `ValueError`, `UnicodeDecodeError`). With the PR the bad entries are skipped with a warning and the list works.

| Entry written by root in the backend qube `e2e-l2-cam2` | `release4.3` (`59c77ad4`) | `release4.3` + PR |
|---|---|---|
| valid: `parent=usb:2-1`, format `640x480x30` | listed | listed |
| `video0/parent = webcam:video0` (points to itself) | `Error: Failed to list 'webcam' devices`, 23 tracebacks, `RecursionError: maximum recursion depth exceeded` | listed, `WARNING: Device video0 has invalid parent property` |
| `video1/parent = nocolon` | list fails, `ValueError` | listed, same warning |
| `video2/formats/0` with bytes `\xff\xfe` before `640x480x30` | list fails, `UnicodeDecodeError: 'ascii' codec can't decode` | listed, `WARNING: Invalid format` |

## How the test was run

- `qubes-video-companion-dom0` built from `rpm_spec/qubes-video-companion-dom0.spec.in` (Fedora 41 container) for `release4.3` and for the PR commit cherry-picked onto it (`1e21b185`, applies cleanly). It wasn't installed on this dom0 before; each build was installed with `rpm -Uvh --nodeps` (its tray-icon and GStreamer dependencies `libayatana-appindicator-gtk3`, `gstreamer1-plugins-good`, `v4l-utils` are for the dom0 viewer, not for the qubesd extension under test), qubesd was restarted, and the package was removed again at the end (with a final qubesd restart). `dmsetup` showed no suspended devices before or after each restart.
- The backend qube is a throwaway AppVM; root in it writes `/webcam-devices/...` with `qubesdb-write`, as a compromised webcam backend can. Each entry was tested alone (`qubesdb-rm /webcam-devices/` in between).
- `qvm-device webcam list` and the qubesd journal were read after each write.

## Environment

Bare-metal Qubes OS 4.3.2, `qubes-core-dom0-4.3.53`, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0.

## Files

`t49.log` (full run), `qubesd-journal-stock-excerpt.txt` (tracebacks from the `release4.3` run), `trace-*.txt`, `traces.md`, `t49.sh`.

## Not covered

Attaching such a device to a qube (the attach attempt in the log targets a halted qube and says so); a real webcam backend.

<!-- models: QubesOS/qubes-issues#11381 -->
## Models used for each step of QubesOS/qubes-issues#11381

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Claude Opus 5.5 (attribution.json; the #49 bare-metal proof by Claude Opus 5.5) |
| review | earlier review: unknown (attribution.json); this lane's council: GPT 6.3 Astra (round 1 plan critic; round 2 cut and reader on body and title), Gemini 4 Neon through ai-gateway (round 3 cut and reader, council.py's fallback critic) |
| text | earlier: Claude Opus 5.5 and Gemini 4 Neon (attribution.json); this rewrite: Claude Opus 5.5 (prose_writer.py draft from FACTS.md; fact sheet, plan, restorations and wording fixes by Claude Opus 5.5 in this lane), cuts by GPT 6.3 Astra (round 2); Gemini 4 Neon's two round-3 cuts were both reverted, so no Gemini wording is in the body |
| kind judgement | unknown (original tag); kept unchanged by Claude Opus 5.5 in this lane, no SEC-KIND-XFAM verdict exists for this issue |
<!-- /models: QubesOS/qubes-issues#11381 -->
