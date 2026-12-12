# qubes-keepass: the dom0 script does nothing on Xfce (end-to-end proof)

On Qubes OS 4.3.2 with the default Xfce desktop, `qubes-keepass-dom0.sh` from upstream `cd22a38` reads the focused window id as `0x0` and never calls the vault. With the patch (`1be6093`) the whole flow works: the rofi prompt opens from the vault, Return copies the password into the focused app qube's clipboard, and `qubes-keepass.py` clears it again after the configured timeout.

## Environment

- Real hardware, Qubes OS 4.3.2, dom0 Xfce session, xfwm4 4.18.0, xprop 1.2.7, xdotool 3.20211022 (`kp-run.log`). i3 is not installed in this dom0, so i3 was not run live.
- KSM: off in dom0 (`/sys/kernel/mm/ksm/run` = 0); nothing here depends on it.
- Throwaway template (clone of `fedora-44-xfce`) with rofi 2.0.0 and xclip added from Fedora 44 (signatures checked); it already ships KeePassXC 2.8.0.
- Vault qube `e2e-k1a-kpvault`: `qubes-keepass.py` and `qubes-keepass.ini` from `cd22a38` installed as the README says (`~/.local/bin`, `~/.config`). Test database built by `vault-setup.sh` with `keepassxc-cli` (one entry "Test Login", user `alice`), root group exposed to the Secret Service (the database setting the README asks for), KeePassXC started unlocked with Secret Service on. Differences from the README: on this Fedora 44 template `gnome-keyring-daemon` runs as a systemd user unit (and is D-Bus activated), so that unit was stopped and masked in the vault instead of hiding its autostart file, and KeePassXC's idle/screen-lock auto-lock was turned off so the database stayed open during the run.
- App qube `e2e-k1a-kpapp`: `custom.QubesKeepass` service from the README (`xclip -selection clipboard`) in `/usr/local/etc/qubes-rpc/`.
- dom0 policy: `custom.QubesKeepass * e2e-k1a-kpvault e2e-k1a-kpapp allow notify=yes` (README rule, narrowed to the test qubes). `VAULT=` in the dom0 script set to the vault's name, as the README tells users to do.
- Trigger: with an xterm of the app qube focused, `bash -x qubes-keepass-dom0.sh` (the README FAQ's `sleep 5 && qubes-keepass-dom0.sh`, without a keyboard shortcut), then Return pressed in the rofi window with `xdotool`.
- Screen captures: `gm import -window root` (whole dom0 screen). Recording: `grab.sh` took root-window frames about twice a second and logged the pointer position per frame; each scripted input (window focus, the script started, the Return key) was logged with a timestamp in `events.log`. `qubes-keepass-xfce-before-and-after-patch.webm` (VP9, real time, 4 fps) is built from all frames with the cursor drawn at the logged position and the logged inputs as captions. There are no mouse clicks. Other sessions used the machine at the same time, so their notifications can appear.

## Result

| | upstream | patched |
|---|---|---|
| `get_id` | `0x0` (`xprop: error: Invalid window id format: 0x0.`) | the focused window's id |
| `qvm-run ... qubes-keepass.py e2e-k1a-kpapp --trust-level 4` | never called | called |
| rofi window from the vault | none within 15 s | appears, lists "Test Login" |
| app qube clipboard after Return | `clipboard-before-test` (unchanged) | `e2e-secret-pw-4711` |
| 12 s later (ini `timeout = 10`) | unchanged | empty (cleared) |
| dom0 notification | none | "Allowed: custom.QubesKeepass from e2e-k1a-kpvault to e2e-k1a-kpapp" |

Note: in the patched run the dom0 script's `qvm-run` did not return within the harness's 120 s timeout after the copy (exit 124 in the log); it waits for the vault-side `qubes-keepass.py`. That happens after the bug is fixed and is not changed by the patch; from a keyboard shortcut it runs in the background.

## Files

`kp-run.sh` (driver, root, under `flock /root/e2e/LOCK`), `kp-shot.sh` (dom0 user), `vault-setup.sh`, `grab.sh`, `kp-run.log`, `events.log`, `out/` (full-screen PNGs and both `bash -x` traces), `qubes-keepass-xfce-before-and-after-patch.webm`, `setup-attempts/` (earlier runs: database auto-locked so rofi listed nothing; KeePassXC not owning the Secret Service twice because gnome-keyring was re-activated; and a complete successful run at 11:15 without the event log, same results as the final run).

The throwaway qubes, template and policy file were removed afterwards.

`patch/0001-Find-the-focused-window-on-Xfce.patch`: the patch exactly as tested (applies with `git am`). `traces.md`: the full traces of the runs, as quoted in the submission.
