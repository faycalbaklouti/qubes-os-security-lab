# EXP-U62-ver: verification of EXP-U62 (qubes-vm-update and Qubes Update output handling)

The lane's main claim holds: an updated qube can't inject terminal escapes into dom0 or make text or status appear under another qube's name, on 4.3.26 or on `main`. Two of its three bugs are confirmed live and stay tracker-only as non-security; the third is refuted. Nothing goes to the judge queue. Verifier: Claude Opus 5.5 for every step (finder: Gemini 4 Neon).

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| EXP-U62 lane claim: no security issue in qubes-vm-update, Qubes Update window and `updates-available` output handling | confirmed | live nested lab, stock 4.3.26 RPMs and `main` checkouts, own stand-in agent; source on `main` and `release4.3` | n/a | tracker only (coverage record) | none; raw: `results/cli_stand-in_results.json`, `captures/esc_*`, `logs/05-extra-checks.log` |
| EXP-U62-01: Qubes Update window (`main`) stops on a 64 KiB qube output line | confirmed, not security (`main` only, in no release; 4.3.26 fine) | live nested lab: real updater page code driven directly, real qubes and real `qubes-vm-update`, 4 arms; finder's bare-metal screenshots checked by eye | `bug:low` | tracker only (non-security stop, 14 Dec) | `proof-for-publish/QubesOS__qubes-desktop-linux-manager__updater-64k-line-stall/` |
| EXP-U62-02: `qubes-vm-update --no-progress --show-output` after a failed update drops stderr (4.3.26) or prints both streams twice (`main`) | confirmed, not security; also visible, unreported, in the output in QubesOS/qubes-issues#9449 | live nested lab: stand-in failure (exit 24) and the real agent failing without network (exit 23), 4.3.26 and `main` | `bug:low` | tracker only (non-security stop, 14 Dec) | `proof-for-publish/QubesOS__qubes-core-admin-linux__vmupdate-no-progress-lost-stderr/` |
| EXP-U62-03: tray mixes `QubesVM` objects and name strings | refuted | live harness against real qubesd with real qubesadmin objects and real feature changes, 4.3.26 and `main` tray modules; source | none (not a bug) | tracker: don't record as a bug | none; raw: `logs/05-extra-checks.log` |
| Tracker `audit/tcb/historical-qsb-gap-components.md` Finding 06(b), updater half (strict `.decode()` "on VM update stdout/stderr") | downgraded: no qube or UpdateVM trigger, dom0 output only | live (invalid UTF-8 from a qube: 0 high bytes in the window's input, 4.3.26 and `main`; `qvm-run --filter-escape-chars` live) and source | n/a | tracker correction in place | `tracker-notes/finding06-correction.md`, `tracker-notes/finding06-replacement.md` |
| EXP-U62 hardening note: agent-log lines land unprefixed in dom0's `update-<qube>.log` | confirmed, no security impact (own log only) | live | none | none | none; raw: `logs/esc_jpp_show_pipes__stock.{sa_log,main_log}` |
| EXP-U62 "already covered" list | confirmed as covered | live and source | n/a | none: duplicate of QubesOS/qubes-core-admin-linux#250 and QubesOS/qubes-desktop-linux-manager#363 (ours, open), commit 5072bfb (`main`), EXP-U36-05, QubesOS/qubes-issues#9449, EXP-U1b-ver | none |

Judge-queue items: none. No finding meets the security claim bar, and non-security findings get tracker notes only (user decision, 14 Dec). The tracker notes are in `tracker-notes/README.md`.

## Environment

- Nested Qubes OS 4.3.2 lab on aws3 (`lab1`, KVM; KSM on at L0, `0` in dom0; no timing or memory claim here). dom0 boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e`, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41. Not perf2bm, where the finder ran; perf3bm was skipped because EXP-U57 holds its lock for timing benchmarks.
- Stock dom0 RPMs, `rpm -V` clean before (`logs/01-setup.log`) and after (`logs/99-cleanup.log`): qubes-core-dom0-linux-4.3.26-1.fc41, qubes-desktop-linux-manager-4.3.26-1.fc41, qubes-core-dom0-4.3.53-1.fc41, qubes-core-admin-client-4.3.36-1.fc41, python3-tqdm-4.67.1-4.fc41, python3-gobject-3.48.2-3.fc41, python3-3.13.9-1.fc41.
- `main` from `PYTHONPATH` copies (`poc/SOURCES.txt`): qubes-core-admin-linux `f2120f69f8fa`, qubes-desktop-linux-manager `364dc8a94d3d`, qubes-core-admin-client `1fa992e94c71`. These were still the upstream heads on 15 Dec 03:2x UTC. qubes-core-admin `main` is now `fb2b66d8`, and `qubes/api/misc.py` and `qubes/ext/core_features.py` are unchanged since the `a9419362` the finder read.
- Throwaway qubes `e2e-exp-u62-ver-sa` (StandaloneVM) and `e2e-exp-u62-ver-tm` (TemplateVM) from fedora-44-xfce (Python 3.14.10), no netvm, `qubes.UpdatesProxy` denied by `29-e2e-exp-u62-ver.policy`. `/usr/bin/python3` in each was replaced by a wrapper that runs my own `poc/u62v_agent.py` instead of the transferred agent. Root in a template or standalone can do this. dom0 code was untouched.

## Lane claim (no security issue): what I checked

- Escape bytes. My probes, different from the finder's, were CSI incl. title report and alt screen, OSC 0/52/8, DCS, 8-bit C1, UTF-8-encoded C1, C0 incl. SO/SI, RLO/ZWSP/BOM/emoji, invalid UTF-8 and CR-hidden spoof prefixes. They went in both streams and the agent log, through 5 modes on both branches: default tqdm on a TTY, `--show-output` on a TTY, `--no-progress --show-output` on a TTY and on pipes, and `--just-print-progress --show-output` on pipes, which is what the window uses. Every run had `tagged_lines_with_nonprintable=0`, `esc_bytes_total=0` and `high_bytes_total=0` on the terminal, stdout, stderr and both per-qube dom0 logs (`results/cli_stand-in_results.json`).
- Cross-qube spoofing, in the window's stream (`captures/esc_jpp_show_pipes__{stock,main}.*`): all 12 spoof lines (`<template>:out: ...`, `dom0:out: ...`, CR-hidden prefixes) start with the standalone's own prefix. The template's status lines are only its own (`pending None`, `updating 5.0/60.0/100.0`, `done success`). The standalone's `<template> done error` and `<template> updating 42.0` never became status lines. In source, both window versions take the qube name from the first word of a line, which dom0 always writes.
- `print()` race on `main` (feeding thread and pool callback both print unbuffered in `--just-print-progress`): one qube's text can't land under another's prefix. That would need the victim itself to print a line over 8 KiB at the end. Source reasoning only.
- `qubes-dom0-update` (UpdateVM to dom0): the only unfiltered `--pass-io` call goes to `/dev/null` (`main` :314, `release4.3` :306, Demi's 3a41bbb). The others use `--filter-escape-chars`. Live, that filter over pipes printed `_` for ESC, `\302\233` and `\377`, and passed only BEL, CR, BS and TAB by design (`logs/05-extra-checks.log`). The full dom0-update flow wasn't run live, because that needs a change of the global UpdateVM.
- `qubes.NotifyUpdates` from the standalone: `1` sets the flag and `0` clears it. `abc`, `1\033[31m` and 4500 digits give rc=1 with the features unchanged (the last is EXP-U36-05).
- Logs: each qube has its own logger (`logging.getLogger(qname)`, `propagate = False`), so agent-log lines can't reach another qube's log. The shared `qubes-vm-update.log` got dom0 lines only.

## EXP-U62-01 (confirmed, `bug:low`, tracker only)

`logs/gui_G1_main_gui_main_cli_long64k.log`: `RESULT: EXCEPTION ValueError: Separator is found, but chunk is longer than limit`, from `progress_page.py` line 295 `read_stdouts`. Both rows still read `Updated successfully`; the standalone's details text is 0 characters and the template's is 19. G2 (short lines) is `OK retcode=0`. G3 (4.3.26 window and command) is `OK`, with `longest_line=65536` shown. G4 (`main` window, 4.3.26 command) gives the same `ValueError`. The command emits 65,561-byte lines on both branches (`long64k_jpp_show_pipes`: `max_stdout_line_bytes=65561`). In source, `perform_update()` awaits `update_selected()`, which catches only `CalledProcessError`, and no done-callback exists. So the page keeps "Update in progress...", Next stays disabled, and `after_update_callback()` never runs. The finder's full-screen `05-gui-main-longline-64k-before.png` shows exactly that: 75%, both rows ticked, Next greyed out. Introduced by 5bcf944; `git tag --contains 5bcf944 | grep -c '^v'` = 0. Not security: DoS of the window only, and a qube being updated can already stall it. Duplicates: none (GitHub search for the error text finds only qubes-core-admin#1022, a different reader; our #363 and #368 touch other lines). For a future fix: in the separator-not-found case `readline()` leaves the rest of the line in the pipe. A plain `except ValueError: continue` would let a qube start a fake `<other qube>:out:` line, so it must not be used.

## EXP-U62-02 (confirmed, `bug:low`, tracker only)

| Run | 4.3.26 | `main` |
|---|---|---|
| stand-in exit 24, `--no-progress --show-output` (`captures/fail_noprog_show_pipes__*.stdout`) | stdout line under `:out:` and `:err:`, stderr line missing | both lines under `:out:` and again under `:err:` |
| real agent, no network, exit 23, same options (`captures/real_noprog_show_pipes__*.stdout`) | `Failed to download metadata` missing | every line twice |
| same failures, `--show-output` only (`captures/fail_show_pipes__*`, `captures/real_show_pipes__*`) | each line once, error shown | each line once, error shown |

Cause in source: `_run_command_and_wait_for_output()` uses `from_untrusted_out_err(err.output, err.output)`. On `release4.3` stderr is left in `err.stderr`; on `main` it is first joined into `err.output`. The finder's "not previously reported" is only half right: the pasted output in QubesOS/qubes-issues#9449 (R4.2.2, 4.2.28) shows the `cfm-d12:err:` block repeating `cfm-d12:out:` line for line, but no one reported it as a bug. dom0's per-qube log keeps `Refreshing failed with code: 1` but not the dnf error (`logs/real_noprog_show_pipes__stock.sa_log`).

## EXP-U62-03 (refuted)

qubesadmin's `QubesVM.__eq__` returns `self.name == other` for a `str`, and `__hash__` is `hash(self.name)`, on `main` and `release4.3` (`qubesadmin/vm/__init__.py`, since 2017). So a name and its `QubesVM` match in sets both ways. Live (`logs/05-extra-checks.log`, installed 4.3.26 and `main` modules, real handlers): `name in {vm}: True | vm in {name}: True`. `feature_change` adds and later removes both entries (step 2: both sets empty). `domain_removed(vm=<name>)` removes `QubesVM` entries (step 4 and step 6: both sets empty). marmarek's merged qubes-desktop-linux-manager#210 relies on this comparison.

## Other corrections to the finder's text

- covered-clean.md gives the VM name rule as `[a-zA-Z0-9_-]`. It is `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` (dot allowed), which changes nothing for markup.
- Tracker Finding 06(b) claims an updater crash from "VM update stdout/stderr". No qube can trigger it (see the table). The correction is in `tracker-notes/`, and the `qvm-template-gui` half wasn't re-checked.

## Not covered

No new screenshots (EXP-U62-01 rests on the real page code plus the finder's captures). No live run of `qubes-dom0-update`. `--quiet` and the progress-value cases weren't re-run: our open #250 and #363 cover the progress cases, and I read their diffs. `qvm-template-gui` wasn't checked.

## Model record, style-check, cleanup

- All analysis, lab runs, verdicts, proof READMEs and tracker notes: `anthropic/claude-opus-5-5` (max). Every model record in the session file (69 of 69) names it, so no refusal fallback ran; no subagents. Fable was down at lane start (`family.note`).
- style-check `--kind issue`: both proof READMEs exit 0 (`style-check/readme-0{1,2}.txt`). The two W11 warnings in README 01 are kept on purpose. One lists the three upstream commit IDs needed to reproduce; the other names the entry point called on each branch. `finding06-replacement.md` fails only `title` and `models-line`, because it is a fragment of an existing file. The docs lane must run the check on the whole file after applying it.
- Cleanup (`logs/99-cleanup.log`): both qubes removed, policy file removed, the 32 `/tmp/tmp*/agent.tar.gz` dirs my runs leaked removed (EXP-U1b-ver's leak, one per qube update), `/var/tmp/exp-u62-ver` and `/root/e2e/EXP-U62-ver` removed, `rpm -V` clean, 0 suspended dm devices, 0 `u62` qubes or policy files left. The lab LOCK was never taken, because nothing was swapped.
