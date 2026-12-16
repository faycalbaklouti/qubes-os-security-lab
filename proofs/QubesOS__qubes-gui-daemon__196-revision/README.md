# qubes-gui-daemon#196, 16 Dec 2026: which work area qubes-guid uses on a nonzero desktop

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/196. The tested branch is one commit on `main` 4d8c2519 in `gui-daemon/xside.c`, tree `be36f272f4bca0e947555bb4b0b7cc5b51994b6c`, the same tree as the earlier proof tested.

The earlier proof showed that `main` exits when the current desktop points past the end of `_NET_WORKAREA`, and that the PR keeps running: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__196/README.md

This run adds what that one didn't show: with several different work areas, the PR reads the entry of the current desktop, and it keeps that entry when the property later becomes too short.

## Result

Root properties of a nested X server: `_NET_WORKAREA` = `0,0,800,560`, `0,20,800,540`, `0,40,700,500` (desktops 0, 1, 2), current desktop 0. Then:

| Step | `main` 4d8c2519 | this PR | `main` again |
|---|---|---|---|
| `_NET_CURRENT_DESKTOP` set to 2 | keeps running | keeps running | keeps running |
| `_NET_WORKAREA` cut to one entry, current desktop still 2 | exits: `ErrorHandler: BadValue (integer parameter out of range for operation)`, `Major opcode: 20 (X_GetProperty)`; the qube's window is gone | keeps running, logs `nitems 4 (expected 12)` and `Using old values: x: 0 y: 40 width: 700 height: 500`; the window stays | exits as on `main` |

The old values the PR keeps are desktop 2's entry (`0,40,700,500`), so at the first step it read the third of the three entries.

## How it was run

- [`kit/t196v3b.sh`](kit/t196v3b.sh) ran as root in dom0 while holding the host's display lock. It made no dom0 package change: `qubes-guid` came from the RPMs `qubes-gui-daemon-4.4.0-1.main.fc41` and `qubes-gui-daemon-4.4.0-1.c196.fc41` (built from `rpm_spec/gui-daemon.spec.in` with `-Werror`, 0 warnings, [`kit/rpmb.sh`](kit/rpmb.sh)), unpacked to `/var/tmp` and run from there. Xephyr came from `xorg-x11-server-Xephyr-21.1.23-3.fc41`, unpacked the same way. The installed `qubes-gui-daemon` stayed 4.3.20-1 (`rpm -V` clean), and `shmoverride.so` came from it.
- `Xephyr :17` (800x560, no window manager) ran as the desktop user on dom0's screen with `shmoverride.so` preloaded. The root properties were set with `xprop -root -f ... 32c -set ...`.
- `qubes-guid` for a throwaway qube (fedora-44-xfce, no network) ran on `:17` with the arguments `qvm-start-daemon` uses plus `-f`; an xterm in the qube gave it a window.
- The qube and the unpacked files were removed at the end.

The script greps for qubes-guid's `work area` log line after the first step; that line isn't printed with `-q`, so it is empty in the log. The kept values at the second step show the entry instead.

## Environment

Qubes OS 4.3.2 on real hardware, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.

## Not covered

A window manager that produces this state; none is known. qubes-guid at start-up, when it has no previous work area yet (a short property still ends it there; source reading).

## Files

- [`logs/t196v3b.log`](logs/t196v3b.log): the whole run.
- `logs/196b-guid-<build>.log` and `logs/196b-xephyr-<build>.log`: the output of qubes-guid and Xephyr; the second `main` run overwrote the first `main` files.

Written with AI assistance: AI agents ran these tests and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-gui-daemon#196 -->
## Models used for each step of QubesOS/qubes-gui-daemon#196

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution: found in the 9-12 Dec expansion passes) |
| verification | Claude Opus 5.5: bare-metal run of 12 Dec of this tree (lane L2-e2e-gui; published proof proofs/QubesOS__qubes-gui-daemon__196) and the issue record (lane TR2a); entry-selection run of 16 Dec on real hardware (this lane); advisory reviewers Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon (document) |
| code | Claude Opus 5.5 (this lane, RESUBMIT-V3-gui-daemon-2; every changed line written in this session with the edit tool; transcript /srv/lanes/RESUBMIT-V3-gui-daemon-2/out.jsonl on aws2); the PR's code: Claude Opus 5.5 (attribution), same tree |
| review | GPT 6.3 Astra (actual model gpt-6.3-astra): this lane's plan round 1 and shape round 2 (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-196), Gemini 4 Carbon and Claude Opus 5.5: branch reviews of 9-10 Dec (attribution) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, from FACTS.md, the final diff and three merged maintainer PR bodies); cuts and reader test by GPT 6.3 Astra (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-196-body round 1); the disclosure sentence and the edits listed in that round's RESPONSES.md by Claude Opus 5.5 (this lane); the old body (Claude Opus 5.5, attribution) is replaced |
| kind judgement | [bug:low] from the orchestrator's brief (16 Dec); this lane's critics (GPT 6.3 Astra) agreed |
<!-- /models: QubesOS/qubes-gui-daemon#196 -->
