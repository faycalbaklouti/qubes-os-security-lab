# EXP-U50: GUI domains, other desktops and the ask prompt on a real X session

| Field | Value |
|---|---|
| Rank | 20 |
| Category | `unspecified-high` |
| Hosts | perf2bm (real X session, display lock), aws4 private lab `u50` |
| Effort | 8 to 10 hours |
| Depends on | nothing. Must not hold perf2bm at the same time as EXP-U33 |
| Coverage table rows | 17, 38, 39 |

## Why it matters

Three related things were read but never run with a hostile qube in front of them.

First, the dom0 prompt that asks the user to confirm a qrexec call. Its target list is tested (EXP-U7, ADV20-REMOTEVM). What a qube can do on screen around it is not: put a window over it, take the focus as it appears, or time a key press.

Second, desktops other than Xfce. KDE, i3 and AwesomeWM carry Qubes patches for coloured borders and qube names in titles (`qubes-desktop-linux-i3` `0001-Show-qubes-domain-in-configurable-colored-borders.patch`; `qubes-desktop-linux-awesome` `0003-Show-qubes-color-borders.patch`, `0004-Show-domain-name-in-titles.patch`, `qubes.lua.in`). Ledger s4 and advisory 43 are source reviews. The override-redirect findings in the QSB folder (advisories 02 and 08) were shown on Xfce only.

Third, GUI domains. `sys-gui` was tested for its Admin API scope (EXP-U23) and `sys-gui-vnc` for its listener (UNBLOCK-VNC). Nobody tested what an ordinary qube can do to a GUI domain, where `qubes-guid`, the window manager and the screen locker run in a qube and not in dom0.

The attacker is any qube with a window. The boundaries are qube to the user's view of which qube a window belongs to, qube to the user's decision in a prompt, and qube to GUI domain.

## Already covered (read first, don't repeat)

- EXP-U5 (screen locker), EXP-U22 (protocol fuzzing of `qubes-guid` with a model of xfwm4), L2-e2e-gui (bare-metal proofs of our gui-daemon pull requests), IF9 (lock screen), advisories 43 and 47, QSB-folder advisories 02 and 08.
- By design, not findings: the GUI-domain prompt shows every policy-allowed target (qubes-issues#11367), and a GUI domain in its default `rwx` mode has global admin write (qubes-issues#11323, tracker retraction 19).

## Scope

`QubesOS/qubes-core-qrexec` `qrexec/tools/qrexec_policy_agent.py` and `qrexec/glade/RPCConfirmationWindow.glade` (the delay before the confirm button works, focus handling, how names and icons are drawn). `QubesOS/qubes-desktop-linux-kde`, `-i3`, `-i3-settings-qubes`, `-awesome`. The window-manager hints `qubes-gui-daemon` sets. The Salt states `qvm.sys-gui` and `qvm.sys-gui-vnc`.

## Method

1. Prompt, on perf2bm under the display lock: a test qube maps and raises windows of several kinds (normal, override-redirect, fullscreen request, menu and tooltip types) timed around a call that triggers a prompt. Take a series of whole-screen frames and show whether the prompt is ever covered, loses focus, or takes input meant for another window. Measure the guard delay against keys the user is already typing.
2. i3 and AwesomeWM, installed from the Qubes repository on the same host (package change under the lock, reverted afterwards): rerun the override-redirect proof of `qubes-gui-daemon#193` and check borders and titles with long titles, right-to-left and mixed Unicode titles, undecorated windows, tabbed and stacked containers in i3, and fullscreen. KDE only if it installs cleanly on X11.
3. GUI domain, in the nested lab: `sys-gui` or `sys-gui-vnc` without a GPU. From an ordinary qube, repeat a set of EXP-U22's malformed messages against the `qubes-guid` that runs in the GUI domain, run the clipboard flow through it, and test the lock screen there. Record what a crash of `qubes-guid` or the window manager in the GUI domain means for the user.
4. `sys-gui-gpu` needs a GPU to pass through. There is none, so list it as not covered.

## Expected proof

Frame series (a video only where the sequence matters, with visible input as the media rules require), logs, and a table per desktop: check, result on Xfce, result on this desktop.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u50-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U50/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
