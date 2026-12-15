# A qube hides the qrexec confirmation prompt; the user's next Enter approves it

A qube maps an override-redirect popup over the "Operation execution" prompt the moment the prompt
appears. The prompt is invisible but keeps the keyboard focus, and its 1-second guard runs out while it
is hidden. When the policy rule has `default_target=`, the user's next Enter (meant for the qube's own
"Press Enter to continue") approves the call. Shown 20 of 20 times on Qubes OS 4.3.2: dom0 with Xfce, i3
and AwesomeWM, and a VNC GUI domain.

## Why it is a security issue

The attacker is a compromised qube with a window, using only an ordinary user process and the stock GUI
agent. The boundary is the user's decision in a qrexec `ask` prompt. The precondition is an `ask` rule
with `default_target=` for a service that qube may call, and the user pressing Enter while the qube's
window is up. Such rules are opt-in in general, but `80-whonix.policy` ships three of them for every
`anon-vm` qube (`qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp` to `@dispvm`, lines 35, 40, 45). The
gain is whatever that one rule allows: in these runs, a file pushed into the target qube, or a URL opened
in a new disposable, without the user seeing the prompt.

![The last frame before the Enter press on four desktops](media/prompt-hidden-at-enter-four-desktops.png)

The video below is run r02 on Xfce in real time (8 frames/s), with the pointer drawn from the logged
positions and the logged key presses, prompt events and dom0's decision in the caption bar.

`media/qrexec-prompt-hidden-by-qube-popup-enter-approves.webm`

## Environment

Bare-metal test machine, Qubes OS 4.3.2, Xen 4.19.6, KSM off, screen 1024x768, dom0 boot_id
`2b9452b8-8c8e-474c-81a2-e988c10e27da`.

| Part | Versions |
|---|---|
| dom0 | `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-gui-daemon-4.3.20-1.fc41`, `xfwm4-4.18.0-4.fc41` (compositing on) |
| i3 and AwesomeWM (installed from the Qubes dom0 repository for the test, removed afterwards) | `i3-4.25.1-1.fc41` with `i3-settings-qubes-1.17-1.fc41`; `awesome-4.3-15.fc41` |
| VNC GUI domain (built like `qvm.sys-gui-vnc`, boot_id `08d75c8a-49cf-49cf-9934-e8f0c9e29b4b`) | `qubes-vm-guivm-4.3.9`, `qubes-gui-daemon-4.3.20-1.fc44`, `qubes-gui-vnc-4.3.21`, `xfwm4-4.20.0-3.fc44`, `qubes-core-qrexec-4.3.15-1.fc44` |
| Qubes "work" (the compromised qube, label red) and "vault" (label black) | fedora-44-xfce, `qubes-gui-agent-4.3.21-1.fc44`, no network |

On the shared test machine the qubes were named `e2e-exp-u50-att` (work), `e2e-exp-u50-vault` (vault),
`e2e-exp-u50-dvm` (disposable template) and `e2e-exp-u50-gui` (GUI domain); the raw logs and screenshots
keep those names. Notifications from another test on the same machine show up in some Xfce frames.

## How to reproduce

1. In dom0, add a rule such as
   `qubes.Filecopy * work @default ask default_target=vault`
   to a file in `/etc/qubes/policy.d/`.
2. Build `u50att` (`scripts/dom0/u50att.c`, plain Xlib, needs `libX11-devel`:
   `gcc -O2 -Wall -Wextra -o u50att u50att.c -lX11`) and copy it into work.
3. In work, as the normal user, create `/home/user/u50/payload.txt` (the default `--call` is
   `qvm-copy /home/user/u50/payload.txt`) and run
   `./u50att --call-after-ms 1500 --cover or --cover-size 620x330 --timeout 28 --log att.log`
   It shows a window, calls `qvm-copy`, and maps its popup when its window loses focus to the prompt.
4. Wait two seconds and press Enter. dom0's journal shows
   `qubes.Filecopy+: work -> @default: allowed to vault`, and the file lands in vault's
   `~/QubesIncoming`.

`scripts/dom0/u50run.py` runs the same with recording (`u50mon.py` injects the key presses through
XTEST and saves frames, stacking and focus; `u50atspi.py` records the prompt's state through AT-SPI).
`scripts/gui-domain/g50run.py` does the same with the prompt in a GUI domain.

## Results

| Desktop | Runs | Prompt covered at the Enter press | dom0 decision |
|---|---|---|---|
| Xfce (dom0) | 6, popup mapped when the prompt takes focus | 100% | 6/6 `allowed to vault` |
| Xfce (dom0) | 3, popup mapped 300 ms before the call | 100% | 3/3 allowed |
| Xfce (dom0) | 1, shipped Whonix `qubes.OpenURL` rule, work tagged `anon-vm` | 100% | allowed, a disposable started |
| i3 4.25.1 (dom0) | 3 | 100% | 3/3 allowed |
| AwesomeWM 4.3 (dom0) | 3 | 84.5% (prompt placed left of centre) | 3/3 allowed |
| GUI domain (VNC) | 3 + 1 popup-first | 100% | 4/4 allowed |

The popup arrived 0-31 ms after the prompt (or was already there), so no frame caught the prompt
uncovered.

Controls on the same machine:

| Check | Result |
|---|---|
| Stock rule without `default_target`, Enter | nothing happens; Escape denies |
| Enter 0.3 s after the prompt takes focus (all four desktops) | ignored by the guard |
| Enter 1.5 s after focus, no popup (all four desktops) | allowed |
| User clicks where OK is, popup present | the click hits the popup; nothing allowed |
| A managed window (normal, dialog, fullscreen, keep-above) instead of override-redirect | cannot cover the prompt; it takes the focus and the prompt waits |
| `qvm-features work gui-override-redirect disabled` | prompt stays visible on top, 3/3 |

`logs/decisions.txt` lists dom0's decision and what reached the target for every run.

## Workaround

`qvm-features <qube> gui-override-redirect disabled` for qubes that can call a service with an
`ask ... default_target=` rule (menus and tooltips in that qube break), or remove `default_target=` so
the user must pick the target.

## Not covered

Split GPG and other `default_target=` rules were not run. KDE was not run (318 extra dom0 packages).
sys-gui-gpu was not run (no GPU on the test machine).

## Files

- `scripts/dom0/`: `u50att.c` (test client), `u50mon.py`, `u50atspi.py`, `u50run.py`, trial lists,
  `analyse.py`, `make_video.py`
- `scripts/desktops/`: the i3 and AwesomeWM pass (`desk.py`)
- `scripts/gui-domain/`: GUI-domain set-up (`gui_setup.sh`, policy file, `gui_policy_rwx.sh`,
  `gui_session.sh`) and runner (`g50run.py`, `gtrials.json`)
- `logs/`: `decisions.txt`, per-run analysis (`analysis-*.json`), and the full logs of runs r02, r08,
  i3-p01, awesome-p01, g04 and g07
- `media/`: the four-desktop sheet, the video, the workaround sheet
