# qubes-guid aborts on a `-p` cardinal list with an empty element or 1000 values (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11330](https://github.com/QubesOS/qubes-issues/issues/11330). The fix is [QubesOS/qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191), and its own before and after runs are on [its proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-gui-daemon__191/README.md).

The commands in [run.txt](run.txt) ran once on 14 Dec 2026, as the desktop user in the dom0 desktop session of Qubes OS 4.3.2 in a virtual machine, with the stock package `qubes-gui-daemon-4.3.20-1.fc41` installed. Each one starts the GUI daemon in the foreground (`-f`) for domain ID 9999, which no qube uses.

| `-p` argument | Result |
|---|---|
| `_TEST=c:1,,2` (empty element) | `Assertion 'i == nelements' failed`, exit status 134 |
| `_TEST=c:1,2,3` (control) | the list is read, then `Failed to connect to gui-agent`, exit status 1 |
| `_TEST=c:1,...,1000` (1000 values) | `Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed`, exit status 134 |

The exit status 1 of the control is expected, because domain 9999 doesn't exist. KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0); nothing here depends on it. [run.txt](run.txt) is the complete output.

<!-- models: QubesOS/qubes-issues#11330 -->
## Models used for each step of QubesOS/qubes-issues#11330

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon (fourth-pass hunt lanes, 2 Dec; attribution.json) |
| verification | Gemini 4 Neon (fourth-pass hostile verifiers, 2 Dec; attribution.json); stock 4.3.20 dom0 re-run in the proof folder by Claude Opus 5.5 (lane RESUBMIT-ISSUES-qi-1, 14 Dec) |
| review | earlier review: unknown (attribution.json); this rework: GPT 6.3 Astra (this lane's council: round 1 plan critic, rounds 2-4 cuts and readers; hold-fix plan critic and title cut and reader), Gemini 4 Neon (hold-fix round 2 body cut and reader) |
| text | earlier text: Claude Opus 5.5 and Gemini 4 Argon (attribution.json); this rework: Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained; hold-fix release-line edit and two whitespace fixes), cuts by GPT 6.3 Astra (rounds 2-4) and Gemini 4 Neon (hold-fix round 2, deletions only) |
| kind judgement | [bug:low] kept from the filed issue (earlier judge model unknown, attribution.json); unchanged by this lane (Claude Opus 5.5) |
<!-- /models: QubesOS/qubes-issues#11330 -->
