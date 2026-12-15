# Qube Settings: error dialog when searching for "[" or "(", and a save error after "Prohibit start" with an empty rationale

Typing `[` or `(` into the device search box of Qube Settings raises the "Houston, we have a problem" error dialog on every keystroke, and the list isn't filtered. PCI device names often contain both, as in `[AHCI mode]` or `(ICH9 Family)`. The application search box uses the same code. In the Advanced tab, ticking "Prohibit start" with an emptied rationale on a qube that doesn't have the feature makes the save fail, and the settings saved after it in the same window are lost.

Found by reading the code; no user has reported either problem. They stay in this tracker, as marmarek asked on qubes-devel for problems that only code analysis found. Neither has a security impact.

## How to see it

On Qubes OS 4.3.2 with `qubes-manager-4.3.25-1`:

1. Open Qube Settings of an HVM qube, Devices tab, and type `[` into the search box. An error dialog says `PatternError: unterminated character set at position 0`.
2. In the Advanced tab of a qube without `prohibit-start`, tick "Prohibit start", delete the rationale text (the box unticks itself), tick it again, change "Allow fullscreen", and press OK. A warning says "Feature not set for domain ...: prohibit-start", and `qvm-features <qube> gui-allow-fullscreen` shows that the fullscreen change was not saved.

## Still in current code

`QubesOS/qubes-manager` `main` at `55a87fe7ae5d` (14 Dec 2026), the same in the shipped 4.3.25-1:

| Problem | Where |
|---|---|
| Each typed word is passed to `re.search()` as a pattern | `qubesmanager/settings.py:1733-1734`, `1758-1759` (`filter_devices()`), `1800-1801`, `1811-1812` (`filter_apps()`) |
| `del self.vm.features["prohibit-start"]` runs although the feature isn't set | `settings.py:1354-1358` |

## Fix

Two commits on `main`, in the proof folder's `patches/`: escape the typed words with `re.escape()`, and remove `prohibit-start` only when it is set. One thing changes for users with the first commit: a search such as `sata|smbus` used to match either word and now looks for that literal text. The search boxes were added as plain word filters, and the upstream tests use plain words only.

## Test results

Three runs in a nested Qubes OS 4.3.2 lab, in this order: the official `qubes-manager-4.3.25-1`, a build of the same version with the commits, and the official package again (KSM was on at the outer host; nothing here depends on it). Qube Settings ran in the real XFCE session against the real qubesd; a script set the search text (which fires the same signal as typing), sent a real Backspace key event to the rationale field, and pressed the window's buttons through Qt.

| Case | Official 4.3.25-1 | With the commits | Official again |
|---|---|---|---|
| type `[` in the device search | error dialog, list not filtered | no dialog, the `[AHCI mode]` device is shown | as in the first run |
| type `82801I (ICH9` | error dialog | no dialog, the two matching devices are shown | as in the first run |
| "Prohibit start" with emptied rationale, then change "Allow fullscreen", OK | warning, `gui-allow-fullscreen` not saved | no warning, `gui-allow-fullscreen` saved, `prohibit-start` stays unset | as in the first run |

Plain searches give the same lists in all runs (`smbus`: 1 device, `intel`: 3), and ticking "Prohibit start" and pressing OK stores the default rationale. Unit tests of the settings window: 291 passed on `main`, 293 with the series of three commits (two tests belong to another record); the two regression tests written for these cases fail on `main` and pass with the commits.

Full record with logs, screenshots, scripts and patches: [README.md](README.md)
