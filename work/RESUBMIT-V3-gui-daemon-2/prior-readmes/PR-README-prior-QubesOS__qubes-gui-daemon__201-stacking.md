# qubes-gui-daemon#201: popups and a screensaver window on main, 15 Dec 2026

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/201. The tested branch is the PR's two commits on `main` 4d8c2519, with tree `6ec1c6d21e4030be79a64b3b4a2a2d4c894bf5a3`.

With packages built from `main`, a qube's popup is above the screensaver window in every sample in which the popup is mapped. With the PR branch it never is. Giving `main` the screensaver name on the command line fixes about half of the samples, which is why the PR has a second commit.

## Result

| Build installed in dom0 | samples | popup mapped | popup above the screensaver window |
|---|---|---|---|
| `main` 4d8c2519 | 66,326 | 32,581 | 32,581 |
| `main` with `--screensaver-name xfce4-screensaver` | 61,632 | 30,068 | 14,922 |
| PR branch | 61,482 | 30,235 | 0 |
| `main` again | 59,990 | 29,408 | 29,408 |

The first row is the missing default name. `qubes-guid` on `main` doesn't treat the xfce4-screensaver window as a screensaver, so every popup is shown above it.

The second row is the search in `restack_windows()`. With the name given, the first map moves the popup below the screensaver window. At the next map the popup is already below, the search stops at the popup before it reaches the screensaver window, and `handle_map()` raises the popup again. So the popup is above on every other map.

The PR branch shows the popup below the screensaver window at every map. `main` again behaves as `main`.

## How it was run

- A nested X server (`Xephyr :18`, 960x700) runs as the desktop user in dom0, with `shmoverride.so` preloaded as `qubes-guid` needs it.
- [`kit/standin.py`](kit/standin.py) maps a full-screen override-redirect window on it with the class of xfce4-screensaver's lock window (`xfce4-screensaver`, `Xfce4-screensaver`) and raises it. It stands in for the lock screen, so the real screen locker of the host isn't used.
- `qubes-guid` for a throwaway qube (fedora-44-xfce, no network) runs on `:18` with the arguments `qvm-start-daemon` uses, and the qube runs [`kit/vm-popup.py`](kit/vm-popup.py): one 480x160 popup window, mapped for 50 ms every 100 ms.
- [`kit/stackmon.py`](kit/stackmon.py) reads the stacking order of `:18` for 20 s, as fast as the X server answers. For each sample it records whether an override-redirect window other than the stand-in is mapped and whether it is above the stand-in.
- [`kit/t201x.sh`](kit/t201x.sh) with [`kit/w2b-lib.sh`](kit/w2b-lib.sh) runs the four arms as root under the host's package and display locks. The RPMs of each build replace the installed set, and the recorded set comes back at the end (header SHA-256 match, `rpm -V` clean). Xephyr is installed for the test and removed afterwards.
- Builds: [`kit/rpmb.sh`](kit/rpmb.sh) builds the RPMs of each ref from the repository's spec file, in the container from [`kit/Containerfile`](kit/Containerfile) and [`kit/Containerfile.builddeps`](kit/Containerfile.builddeps). The full build with `-Werror` makes 12 compiler calls with 0 warnings on `main` and on each commit (`build/`). The man page is generated with the new `--help` text, and the branch merges with the queued revision of #193 without a conflict and builds.

The run has no screenshots. The popup is shown for 50 ms at a time, so a screenshot can't show where it is in the stacking order. Also, an unrelated dialog of the host's desktop covered the nested X server in the screenshots that were taken. The earlier proof has frame captures of the real lock screen: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dff2dc43ef22e1e41af797f2f3702dfa9b8ccb81/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md

That proof used qubes-gui-daemon 4.3.20. The three functions the PR changes in the stacking path are the same in 4.3.20 and `main` (`build/functions-v4.3.20-vs-main.txt`).

## Environment

Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2.qubes.fc41, Xen 4.19.6, Xephyr 21.1.23. Installed before and after the test: qubes-gui-daemon 4.3.20-1.fc41 and its subpackages. The qube runs qubes-gui-agent 4.3.21-1.fc44.

## Not covered

- The real xfce4-screensaver lock screen in this run. The earlier proof covers it, on 4.3.20 in a nested Qubes OS.
- xscreensaver, which R4.3 doesn't install, and a GUI domain such as sys-gui.

## Files

The whole run is in `logs/t201x.log`, with the logs of the nested X server, the stand-in window and `qubes-guid` of each arm beside it. Build logs are in `build/`, scripts in `kit/`, checksums in `SHA256SUMS`.

Models used: verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
