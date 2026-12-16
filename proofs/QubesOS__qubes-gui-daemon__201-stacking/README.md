# qubes-gui-daemon#201: qube popups and a screensaver window, on `main`

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/201. This run tested the PR's two commits on `main` 4d8c2519 (tree `6ec1c6d21e4030be79a64b3b4a2a2d4c894bf5a3`). The branch that is pushed, tree `ad887d7d2464b44082eb40e3e6312a4f45a7b07f`, differs from it only in the wording of three code comments, with the same line count; its built `qubes-guid` has the same machine code (see below).

With packages built from `main`, a qube's popup is above the screensaver window in every sample in which the popup is mapped. With the PR branch it never is. Giving `main` the screensaver name on the command line leaves the popup above the screensaver window in 14,922 of 30,068 mapped samples, which is why the PR has a second commit.

## Result

| Build installed in dom0 | samples | popup mapped | popup above the screensaver window |
|---|---|---|---|
| `main` 4d8c2519 | 66,326 | 32,581 | 32,581 |
| `main` with `--screensaver-name xfce4-screensaver` | 61,632 | 30,068 | 14,922 |
| PR branch | 61,482 | 30,235 | 0 |
| `main` again | 59,990 | 29,408 | 29,408 |

The first row is the missing default name: `qubes-guid` on `main` doesn't treat the xfce4-screensaver window as a screensaver, so every popup is shown above it.

The second row is the search in `restack_windows()`. With the name given, the first map moves the popup below the screensaver window. At the next map the popup is already below, the search stops at the popup before it reaches the screensaver window, and `handle_map()` raises the popup again.

## How it was run

- A nested X server (`Xephyr :18`, 960x700) runs as the desktop user in dom0, with `shmoverride.so` preloaded as `qubes-guid` needs it.
- [`kit/standin.py`](kit/standin.py) maps a full-screen override-redirect window on it with the class of xfce4-screensaver's lock window (`xfce4-screensaver`, `Xfce4-screensaver`) and raises it. It stands in for the lock screen, so the host's real screen locker isn't used.
- `qubes-guid` for a throwaway qube (fedora-44-xfce, no network) runs on `:18` with the arguments `qvm-start-daemon` uses, and the qube runs [`kit/vm-popup.py`](kit/vm-popup.py): one 480x160 popup window, mapped for 50 ms every 100 ms.
- [`kit/stackmon.py`](kit/stackmon.py) reads the stacking order of `:18` for 20 s, as fast as the X server answers, and records for each sample whether an override-redirect window other than the stand-in is mapped and whether it is above the stand-in.
- [`kit/t201x.sh`](kit/t201x.sh) with [`kit/w2b-lib.sh`](kit/w2b-lib.sh) runs the four arms as root under the host's package and display locks. The RPMs of each build replace the installed set, and the recorded set comes back at the end (header SHA-256 match, `rpm -V` clean). Xephyr is installed for the test and removed afterwards.
- Builds: [`kit/rpmb.sh`](kit/rpmb.sh), in the container from [`kit/Containerfile`](kit/Containerfile) and [`kit/Containerfile.builddeps`](kit/Containerfile.builddeps). The full build with `-Werror` makes 12 compiler calls with 0 warnings on `main` and on each commit (`build/`).

The run has no screenshots: the popup is shown for 50 ms at a time, so a screenshot can't show where it is in the stacking order. The earlier proof has frame captures of the real lock screen, with the unlocked control and the normal-use checks: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md

That proof used qubes-gui-daemon 4.3.20. The three functions the PR changes in the stacking path are the same in 4.3.20 and `main` (`build/functions-v4.3.20-vs-main.txt`).

## The pushed tree has the same machine code

After this run, three code comments of the PR were reworded (same line count). `qubes-guid` built from each tree, `.text` section SHA-256:

```
PR head deb2196a (tree 6ec1c6d2, tested here):  .text 701e9e09f7c69cad
pushed branch (tree ad887d7d):                   .text 701e9e09f7c69cad
```

The whole files differ between any two builds, also of the same tree, because each build embeds its own build ID.

## Environment

Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2.qubes.fc41, Xen 4.19.6, Xephyr 21.1.23. Installed before and after the test: qubes-gui-daemon 4.3.20-1.fc41 and its subpackages. The qube runs qubes-gui-agent 4.3.21-1.fc44.

## Not covered

- The real xfce4-screensaver lock screen in this run (the earlier proof covers it, on 4.3.20 in a nested Qubes OS).
- xscreensaver, which R4.3 doesn't install, and a GUI domain such as sys-gui.

## Files

The whole run is in `logs/t201x.log`, with the logs of the nested X server, the stand-in window and `qubes-guid` of each arm beside it. Build logs are in `build/`, scripts in `kit/`, checksums in `SHA256SUMS`.

Written with AI assistance: AI agents ran these tests and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-gui-daemon#201 -->
## Models used for each step of QubesOS/qubes-gui-daemon#201

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | none (problem reported by a person: QubesOS/qubes-issues#10465) |
| verification | Claude Opus 5.5: lock-screen frame captures on 4.3.20 (lane IF9, self-report, no transcript on aws2; published proof at tracker 135db2a4); stacking run on main on real hardware, 15 Dec (lane w2b, Claude Opus 5.5 by its notes); .text identity of the final tree with the tested head, 16 Dec (this lane) |
| code | Claude Opus 5.5 (this lane, RESUBMIT-V3-gui-daemon-2; every changed line written in this session with the edit tool; transcript /srv/lanes/RESUBMIT-V3-gui-daemon-2/out.jsonl on aws2); the PR's code: Claude Opus 5.5 (lane IF9, self-report), same machine code |
| review | GPT 6.3 Astra (actual model gpt-6.3-astra): this lane's plan, patch and shape rounds 1-3 (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-201), GPT 6.3 Astra and Gemini 4 Neon: lane w2b's councils of 15 Dec (by its proof README), Claude Opus 5.5: judge JQ-IF9, 13 Dec |
| text | Claude Opus 5.5 (prose_writer.py, clean context, from FACTS.md, the final diff and three merged maintainer PR bodies); cuts and reader test by GPT 6.3 Astra (COUNCIL/RESUBMIT-V3-gui-daemon-2-PR-201-body round 1); the disclosure sentence and the edits listed in that round's RESPONSES.md by Claude Opus 5.5 (this lane); the old body (Claude Opus 5.5, lane IF9 and judge JQ-IF9) is replaced |
| kind judgement | [bug:mid]: the 14 Dec kind check SEC-KIND-SWEEP-20261214 refused a retitle to sec (held); this lane's plan critic (GPT 6.3 Astra) agreed; the orchestrator's brief says [bug:mid] |
<!-- /models: QubesOS/qubes-gui-daemon#201 -->
