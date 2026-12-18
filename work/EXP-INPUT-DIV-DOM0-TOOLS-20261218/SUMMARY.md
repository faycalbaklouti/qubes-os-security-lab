# EXP-INPUT-DIV-DOM0-TOOLS-20261218: dom0 input diversion without overlays

Finder lane, Claude Opus 5.5. The verifier lane is `EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver` (Gemini 4 Neon).

skills loaded: qubes-description-quality, qubes-code-quality 2026-12-18T08:29Z; guide read: qubes-desktop-linux-manager 2026-12-18T08:29Z

## Result

No security finding. One `bug:low` finding (tracker note, nothing queued), plus a covered-clean inventory for the four areas in the brief.

| ID | Kind | What | Evidence tier | Duplicate check |
|---|---|---|---|---|
| INPDIV-01 | `bug:low` | The "Device attachment" prompt (`qubes-device-agent`) passes the backend-set device name to `set_markup()`. A name with `&`, such as the real usb.ids name of 046a:002a "CHERRY Wireless Mouse & Keyboard", fails to parse, and the Device row shows the glade placeholder `qubes.MyOperation` instead of the device. | Live on bare-metal 4.3.2, shipped build vs a one-line `set_text` edit (screenshots, Gtk warning in the agent's stderr) | Not covered by our open QubesOS/qubes-desktop-linux-manager#366 (its diff touches `actionable_widgets.py` and `device_widget.py` only). EXP-U14 covered-clean wrongly lists this prompt as `set_text()`, and EXP-U2 says #366 tracks it. No other issue or PR found in docs/submissions.md. |

Why INPDIV-01 is not `sec`: the attacker would be sys-usb or a USB device that picks its vendor and product IDs. It can hide the device's name in a prompt that appears only when the user gave two or more qubes an assignment for that device. It can't change the target list or the decision, and the device's name was already its own choice. No boundary is crossed. Markup tags in the name were not shown to render in the prompt: dom0 built the test device's description from other fields.

Note: `tracker-note-device-agent-label.md`. Patch: `0001-devices-show-attach-prompt-device-names-as-text.patch` (1 line, on main `5c645d0`). Style check on the commit message: 0 failures, 1 warning (`devices:` is not in the checker's prefix list, but the last three commits to `qui/devices` use it). Style check on the note (`--kind issue`): 0 failures, 1 warning, for the program name `qubes-device-agent` in the first sentence, kept because it tells a maintainer which prompt this is. Suggestion for the orchestrator: if #366 gets another revision, this line belongs there (same cause, and marmarek agreed to escaping device names). Nothing was queued, because non-security submissions are stopped.

## Answers to the brief's questions

1. qrexec-policy-agent, no overlay. (a) The prompt takes the keyboard focus 0.26 to 0.42 s after the qube's call, and every approve or deny path waits 1 s after each focus change. Enter at +0.3 s was ignored. (b) After the guard, Enter, keypad Enter and Alt+O approve a preselected default target; Space, a letter, Tab+Enter and Tab+Space don't. Without a default target, a qube name typed into the prompt, even during the guard, or a prefix that inline completion fills in, is approved by the next Enter after the guard. (c) Keystrokes typed when the prompt appears split: 22 of 54 reached the dom0 terminal, the rest stayed in the prompt's Target field in dom0. The qube learns only allow or deny. A second genuine prompt opens exactly over the first and gets its own guard, so an Enter meant for A within 1 s does nothing. Later Enters approve B and then A, each showing its own source and operation. Six concurrent prompts from one qube all open (a nuisance; DoS is outside the model). None of this crosses a boundary without the user's own approval of a prompt that names the source.
2. Other dom0 tools: only the device-attach prompt is triggered by another qube's action and takes the focus (INPDIV-01 is about its text). The other dialogs follow user actions. Notifications carry escaped text, apart from the qui-devices ones fixed by #366.
3. input-proxy `--mouse`: live, the dom0 device exposed only SYN, KEY (BTN_LEFT, BTN_SIDE) and REL. Key, scan, switch and LED events from the qube were dropped, and no character reached the focused terminal.
4. Wayland agent, gui-rust, virtgpu-host: no cross-qube input routing in this code (details in covered-clean.md).

## Files (lab lane dir)

- `SUMMARY.md`, `covered-clean.md`, `tracker-note-device-agent-label.md`, `0001-devices-show-attach-prompt-device-names-as-text.patch`, `commit-msg.txt`
- `evidence/run.log` (complete live run), `evidence/run1-aborted.log` (first run, stopped after a script quoting bug; its cleanup ran)
- `evidence/shots/` (full dom0 screens; the `-crop` files are the device prompt), `evidence/logs/` (policy daemon and qubesd journal lines, input-proxy raw events and libinput view, device agent stderr per build)
- `evidence/run.sh`, `svc.sh`, `gen_mouse.py`, `rawev.py`, `focuslog.py` (reproduction scripts)

No proof-for-publish folder, because nothing is meant for submission.

## Host hygiene

All live work held `/root/e2e/LOCK` and `LOCK.display` on perf2bm, and every step is in `/root/e2e/SWAP.log` with the boot_id. The temporary policy file `10-e2e-inpdiv.policy` was removed. The device agent file was edited for one step, restored with `cp -p`, and `rpm -V qubes-desktop-linux-manager qubes-core-qrexec qubes-input-proxy-receiver` is clean. The three throwaway qubes were removed (`qvm-ls` shows none). The device agent runs again, detached and holding no lock. The other lane's `e2e-wmdiv-*` qubes were not touched.

## Models

| Step | Model |
|---|---|
| Source review, live test design and runs, finding | anthropic/claude-opus-5-5 |
| Patch (1 line) and commit message | anthropic/claude-opus-5-5 |
| Notes (SUMMARY, covered-clean, tracker note) | anthropic/claude-opus-5-5 |
| Adversarial verification | pending: EXP-INPUT-DIV-DOM0-TOOLS-20261218-ver |

All 63 assistant messages in this lane's transcript ran on `anthropic/claude-opus-5-5`; no refusal fallback answered.
