# codewhitesec/qubes-keepass#14: the dom0 script does nothing on Xfce (end-to-end proof)

On Qubes OS 4.3.2 with the default Xfce desktop, the upstream dom0 script of qubes-keepass reads the focused window id as 0x0 and never calls the vault. The script was `qubes-keepass-dom0.sh` at `cd22a38`. With patch `1be6093`, the vault opens the rofi prompt. Return copies the password to the focused app qube's clipboard, and `qubes-keepass.py` clears it after the configured timeout. The test ran on real hardware on 12 Dec 2026.

The pull request is open on 18 Dec 2026. On 16 Dec the commit message changed, but the tested tree stayed the same. [The re-check](../codewhitesec__qubes-keepass__xfce-window-id-recheck/README.md) shows the tree comparison and a repeat with the current Fedora 44 packages.

## Result

| | upstream | patched |
|---|---|---|
| `get_id` | `0x0` (`xprop: error: Invalid window id format: 0x0.`) | the id of the focused window |
| `qvm-run ... qubes-keepass.py e2e-k1a-kpapp --trust-level 4` | never called | called |
| rofi window from the vault | none within 15 s | appears, lists "Test Login" |
| clipboard of the app qube after Return | `clipboard-before-test` (unchanged) | `e2e-secret-pw-4711` |
| 12 s later (ini `timeout = 10`) | unchanged | empty (cleared) |
| dom0 notification | none | "Allowed: custom.QubesKeepass from e2e-k1a-kpvault to e2e-k1a-kpapp" |

Full dom0 screen after starting the script with the app qube's xterm focused. With the upstream script nothing happens, and only KeePassXC is open in the vault:

![Whole dom0 screen with the upstream script: only the KeePassXC window of the vault qube is open, no rofi prompt](out/stock-1-after-trigger.png)

With the patched script, the rofi prompt from the vault lists "Test Login" and says the credential goes to the app qube:

![Whole dom0 screen with the patched script: the rofi prompt from the vault qube lists Test Login](out/patched-1-after-trigger.png)

In the patched run, the `qvm-run` of the dom0 script did not return within the 120 s timeout of the harness after the copy (exit 124 in the log). It waits for `qubes-keepass.py` in the vault. The patch doesn't change that wait. A keyboard shortcut runs the script in the background.

## Setup

- Real hardware, Qubes OS 4.3.2, a dom0 Xfce session with xfwm4 4.18.0, xprop 1.2.7 and xdotool 3.20211022 (`kp-run.log`). i3 was not tested live because it wasn't installed in dom0.
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0). Nothing here depends on timing or memory.
- A throwaway template, a clone of `fedora-44-xfce` with rofi 2.0.0 and xclip added from Fedora 44 (signatures checked). It already ships KeePassXC 2.8.0.
- The vault qube got `qubes-keepass.py` and `qubes-keepass.ini` from `cd22a38`, installed as the README says (`~/.local/bin`, `~/.config`). `vault-setup.sh` built the test database with `keepassxc-cli`: one entry, "Test Login", with user `alice`. The database exposes its root group to the Secret Service as the README requires. KeePassXC was started unlocked, with the Secret Service on.
- Two differences from the README. On this Fedora 44 template `gnome-keyring-daemon` runs as a systemd user unit and is D-Bus activated, so that unit was stopped and masked in the vault instead of hiding its autostart file. KeePassXC auto-lock on idle and screen lock was disabled so the database stayed open during the run.
- The app qube got the `custom.QubesKeepass` service from the README (`xclip -selection clipboard`) in `/usr/local/etc/qubes-rpc/`.
- The dom0 policy is the README rule, narrowed to the test qubes: `custom.QubesKeepass * e2e-k1a-kpvault e2e-k1a-kpapp allow notify=yes`. `VAULT=` in the dom0 script was set to the name of the vault, as the README tells users to do.
- Trigger: with an xterm of the app qube focused, `bash -x qubes-keepass-dom0.sh` ran, which is the `sleep 5 && qubes-keepass-dom0.sh` of the README FAQ without a keyboard shortcut. Then `xdotool` pressed Return in the rofi window.

## Recording

`gm import -window root` captured the whole dom0 screen. For the recording, `grab.sh` took root-window frames about twice a second and logged the pointer position for each frame. Each scripted input (window focus, the start of the script, the Return key) was logged with a timestamp in `events.log`.

`qubes-keepass-xfce-before-and-after-patch.webm` (VP9, real time, 4 fps) is built from all frames, with the cursor drawn at the logged position and the logged inputs as captions. There are no mouse clicks. Notifications from concurrent sessions may appear. GitHub doesn't play a video from a repository inline, so the link downloads the file.

## Files

- [`kp-run.sh`](kp-run.sh): the driver, run as root under `flock /root/e2e/LOCK`. [`kp-shot.sh`](kp-shot.sh): takes the captures as the dom0 user. [`vault-setup.sh`](vault-setup.sh) and [`grab.sh`](grab.sh): described above.
- [`kp-run.log`](kp-run.log) and [`events.log`](events.log): the run and its timestamped inputs.
- [`out/`](out/): the full-screen PNGs and both `bash -x` traces.
- [`qubes-keepass-xfce-before-and-after-patch.webm`](qubes-keepass-xfce-before-and-after-patch.webm): the recording.
- [`setup-attempts/`](setup-attempts/): earlier runs. In one the database auto-locked, so rofi listed nothing. In two KeePassXC didn't own the Secret Service, because gnome-keyring was activated again. Another is a complete successful run at 11:15 without the event log, with the same results as the final run.
- [`patch/0001-Find-the-focused-window-on-Xfce.patch`](patch/0001-Find-the-focused-window-on-Xfce.patch): the patch exactly as tested (applies with `git am`).
- [`traces.md`](traces.md): the full traces of the runs, as quoted in the submission.

The throwaway qubes, template and policy file were removed afterwards.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
