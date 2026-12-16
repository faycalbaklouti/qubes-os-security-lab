# qubes-gui-daemon#197: with the PR build, qubes-guid took no event-channel interrupts for pointer moves

The GUI daemon in dom0 takes about one event-channel interrupt for every pointer move that it sends to a qube, with a build of the main branch. With the PR build it took none for pointer moves and about a tenth as many for key presses, and the input still reached the qube.

Both builds ran as installed RPMs in dom0 of Qubes OS 4.3.2 on physical hardware. Each build ran once, so the numbers are a check of direction, not a benchmark. The full log is [`t197.log`](t197.log).

Pull request: [QubesOS/qubes-gui-daemon#197](https://github.com/QubesOS/qubes-gui-daemon/pull/197). The test used its head `aa2cd1409908` unchanged. Its base is `main` at `4d8c2519`.

## Result

The counts are for `qubes-guid` in dom0 with one PVH qube. The builds are RPMs of `main` at 4d8c251 and of the PR head aa2cd140.

| Measured | `main` | PR |
|---|---|---|
| 3000 pointer moves, 3 rounds: event-channel interrupts | 3073, 3100, 2997 | 0, 0, 0 |
| 3000 pointer moves: voluntary context switches | 3801, 3750, 3507 | 2769, 2786, 2788 |
| 500 key presses: event-channel interrupts | 1060 | 113 |
| 500 key presses: voluntary context switches | 1055 | 213 |
| All 500 `a` keys arrive in the qube's xterm | yes | yes |

The context switches are those of `qubes-guid`. The screenshots [`197-gdmain-typed.png`](197-gdmain-typed.png) and [`197-gd197-typed.png`](197-gd197-typed.png) show the typed keys. The lines are in [`trace-1-before.txt`](trace-1-before.txt) and [`trace-2-after.txt`](trace-2-after.txt).

The table in the PR body comes from rebuilds of 4.3.20 and gives 0 interrupts for 500 key presses. In this run the PR build, which is based on `main`, took 113, against 1060 with unmodified `main`.

## How the test was run

1. The builds are RPMs made from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories. Their versions are `4.4.0-1.gdmain` and `4.4.0-1.gd197`. Each was installed over the stock 4.3.20 set.
2. For each build, the qube's `qubes-guid` was restarted with `qvm-start-daemon`.
3. Before and after each batch, two counters were read. One is the event-channel IRQ line of the daemon in `/proc/interrupts`, named `evtchn:qubes-guid`. The other is the count of voluntary context switches in `/proc/<pid>/status`.
4. [`xtest_input.py`](xtest_input.py) sent the input with XTEST to a focused xterm in the qube. It sent 3000 pointer moves inside the window, then 500 `a` key presses into `xterm -e cat`.
5. Afterwards the official RPMs were reinstalled: the header SHA-256 matches and `rpm -V` is clean.

## Environment

- Qubes OS 4.3.2 on physical hardware, with Xen 4.19.6 and dom0 kernel `6.18.64-1.qubes.fc41`. The boot id is `2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- Kernel samepage merging (KSM) was off in dom0, so it had no effect on these counts.
- Other tests were idle on the display but may have been running qubes, so the context-switch numbers include some noise.

## Files

- [`t197.log`](t197.log): the full log, with the script [`t197.sh`](t197.sh).
- [`xtest_input.py`](xtest_input.py): the program that sends the input.
- `trace-*.txt` in [this folder](./): the parts of that log for each build. [`traces.md`](traces.md) holds the same parts.
- [`197-gdmain-typed.png`](197-gdmain-typed.png) and [`197-gd197-typed.png`](197-gd197-typed.png): the full dom0 screen after the key presses.

## Not covered

- HVM qubes with a stubdomain.
- An interface qube other than dom0, such as `sys-gui`.
- CPU time. No saving is claimed.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.

<!-- models: QubesOS/qubes-gui-daemon#197 -->
## Models used for each step of QubesOS/qubes-gui-daemon#197

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/DEEP-ATTRIB: the finder is earlier than session ses_dabe71675ffepHId8W2fymFh4e and not identified) |
| code | none ships (the PR's patch: Claude Opus 5.5, session ses_dabe71675ffepHId8W2fymFh4e; the reduced revision kept in the tracker: Claude Opus 5.5, this lane) |
| verification | Claude Opus 5.5 (L2-e2e-gui: the 12 Dec hardware measurements; this lane: builds, binary identity, out-of-tree model run) |
| review | 15 Dec council of lane w2a: GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out), 16 Dec council of this lane: GPT 6.3 Astra (plan rounds 1-2, cut-only comment round 1) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, model=claude-opus-5-5); disclosure by Claude Opus 5.5 (this lane); cut-only round GPT 6.3 Astra |
| kind judgement | perf:low kept; withdrawal decided by Claude Opus 5.5 (this lane), chosen by GPT 6.3 Astra in rounds 1-2 and by lane w2a's critics (GPT 6.3 Astra, Gemini 4 Neon) |
<!-- /models: QubesOS/qubes-gui-daemon#197 -->
