# qubes-gui-daemon#190, revision: pasting a large image into a qube

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/190. Tested: tree `c1befca76decfd4527265f5349873d4be543a8ee`, one commit on `main` `4d8c2519ec70`. The pushed commit is `a1ecf0e9`; the test RPMs were built from commit `b26eb40c`, which has the same tree. It replaces the PR's first commit, whose record is [QubesOS__qubes-gui-daemon__190](../QubesOS__qubes-gui-daemon__190/README.md).

On `main`, pasting an image of more than about 10 MB of RGBA into a qube makes its `qubes-guid` exit, and all windows of that qube disappear. With the revision the image arrives, and `qubes-guid` keeps running.

## Results (16 Dec 2026, `logs/t190v3e.log`)

| Case | `main` | revision | `main` again |
|---|---|---|---|
| Paste a 2560x1600 image (16,384,000 bytes) into the target qube | `qubes-guid` exits, the target window disappears | the image arrives, `qubes-guid` keeps running | `qubes-guid` exits |
| The target qube stops reading; 1600x1000 images (6,400,000 bytes each) are pasted until `qubes-guid` exits | exits on paste 2 (12,800,000 bytes in all) | exits on paste 13 (83,200,000 bytes in all) | not run |

Also with the revision: text (26 bytes), a 400x300 image (480,000 bytes) and a 4096x4096 image (67,108,864 bytes, the protocol maximum) arrive, and `qubes-guid` keeps running. For the 4096x4096 image the source qube's `qubes-guid` was started with `--max-clipboard-image-size=67108864`. In every case of every build the copy from the source qube to dom0 worked (`"successful":1` in dom0's clipboard metadata).

Screenshots of the whole dom0 screen right after the 2560x1600 paste:

![main: only the source qube's window is left](shots/190-main-2560x1600.png)

`main`: only the source qube's window is left, while dom0's notification says it copied the 16,384,000 bytes to the target qube.

![revision: the target qube's window shows the pasted image](shots/190-rev190-2560x1600.png)

Revision: the target qube's window shows `IMAGE 2560x1600` and the image.

The other shots are `shots/190-main-again-2560x1600.png` (as on `main`), `shots/190-rev190-text.png`, `shots/190-rev190-400x300.png` and `shots/190-rev190-4096x4096.png`.

The numbers behind the stop-reading case, apart from the results: `qubes-guid` gives up when the queued data, the new message and 8,192 bytes of slack exceed the limit. On `main` the second paste needs 6,396,352 + 6,400,000 + 8,192 = 12,804,544 bytes, over 10,000,000. With the revision the thirteenth needs 76,799,320 + 6,400,000 + 8,192 = 83,207,512 bytes, over 77,108,864 (67,108,864 + 10,000,000). Both queued counts are from `qubes-guid`'s own log line.

Decisive lines, copied from `logs/t190v3e.log`:

```
######## main (4d8c2519)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in paste-target: qubes-guid of paste-target (pid 1746623) running: NO
     double_buffer_append: req_size=16384000
-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)
   round 2: pasted 12800000 bytes of images in all; qubes-guid of paste-target (pid 1747696) running: NO
     double_buffer_append: offset=3920, data_count=6396352, req_size=6400000
######## revision (a1ecf0e9, tree c1befca7)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in paste-target: qubes-guid of paste-target (pid 1748788) running: yes
     DST clipboard now: IMAGE 2560x1600 targets=image/png
-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)
   round 12: pasted 76800000 bytes of images in all; qubes-guid of paste-target (pid 1754534) running: yes
   round 13: pasted 83200000 bytes of images in all; qubes-guid of paste-target (pid 1754534) running: NO
     double_buffer_append: offset=0, data_count=76799320, req_size=6400000
######## main again (4d8c2519)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in paste-target: qubes-guid of paste-target (pid 1757780) running: NO
```

## Must keep working

Checked with the revision in the same run:

| Behaviour the changed code also serves | Result |
|---|---|
| Text paste | arrives (`TEXT 'hello-from-the-source-qube'`) |
| A small image paste | arrives (400x300) |
| Copying from a qube to dom0 | works in every case |
| Normal window use | both test qubes' windows stay on screen and show the pasted data (screenshots) |
| `qubes-guid` still gives up on a qube that stops reading | yes, on paste 13 instead of paste 2 |

## How the test works

- dom0 RPMs were built from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with `qubes-gui-common-devel` 4.4.0, which brings protocol 1.9 (`kit/rpmb.sh`). The logs call them `main` (commit `4d8c2519`) and `rev190` (commit `b26eb40c`, tree `c1befca7`, the same tree as the commit that is pushed). They were installed with `rpm -Uvh --oldpackage` over the official 4.3.20 packages, one after the other.
- Two test qubes, `paste-source` (green) and `paste-target` (blue), ran on a clone of the Fedora 44 template without network, with `qubes-gui-agent` 4.4.2 built from qubes-gui-agent-linux `main`, because the image clipboard needs protocol 1.9 on both sides (`kit/setup-v3.sh`). They were started once for the whole run. The PR calls them `source` and `target`.
- Before each case, the script stops every `qubes-guid` of both qubes, restarts the GUI agent inside them, starts `qubes-guid` again with `qvm-start-daemon` once the agent's X server is up (and once more if it doesn't stay up, which happened once, before the revision's stop-reading case), and logs whether the running `qubes-guid` is byte for byte the installed binary (`same` in the log). Restarting the agent is needed because it exits when its `qubes-guid` does, and its service doesn't restart it (`logs/target-agent-journal.txt`).
- In the source qube, `kit/l2e_clip.py` owns the clipboard with an image of the given size and shows the window `L2E-SRC`. In the target qube the same program shows `L2E-DST` and prints what its clipboard holds. `xdotool` presses Ctrl+Shift+C on `L2E-SRC` and Ctrl+Shift+V on `L2E-DST`, after checking that the window is active (`kit/t190v3e.sh`).
- For the 64 MiB case, the source qube's `qubes-guid` was started again with `--max-clipboard-image-size=67108864`: copying from a qube is limited by that qube's setting (32 MiB by default), while pasting checks only the protocol maximum.
- For the qube that stops reading, the GUI agent in the target qube was stopped with SIGSTOP, and the same 1600x1000 image (6,400,000 bytes) was copied and pasted again and again until its `qubes-guid` exited.
- The screenshots are of the whole dom0 screen, taken with `xfce4-screenshooter -f` right after the paste.
- At the end the official 4.3.20 packages went back; their header hashes match and `rpm -V` is clean.

## Environment

Qubes OS 4.3.2 in a KVM virtual machine, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41. KSM was off, which matters only for memory measurements, and the results here are byte counts that `qubes-guid` reports itself. The other dom0 packages were not re-checked against `current` and `security-testing` for this run. Runs of 16 Dec 2026. Installing the test builds' SELinux subpackage prints `semodule: Failed!` on this system; the module count stays 0, as with the official packages, for every build.

## Runs that are not used

- `logs/t190v3.log`: stopped after its first case, because the test qubes were restarted for each build and weren't usable within the script's waits.
- `logs/t190v3b.log`: its `main` part is valid, but its revision part is not. Its paste ended with `double_buffer_append: req_size=16384000`, which only a binary with the old limit prints for this size, while the installed revision binary has the new limit: its `qubes-guid` (sha256 `de7ce3d30044c53c`) compares against `0x4989680` (77,108,864), and the `main` one (`85ee6614866ed76f`) against `0x989680` (10,000,000), in `objdump -d`. The script had found no `qubes-guid` for the target qube at that point: on an agent disconnect `qubes-guid` executes itself again as `qubes-guid -f ...`, and the script's process match didn't cover that form. So the paste was probably handled by a `qubes-guid` started before the package swap. `t190v3d.sh` matches both forms, restarts the agents and checks the running binary before each case.
- `logs/t190v3d.log`: stopped before its first paste, because it started `qubes-guid` before the restarted GUI agent was up (`Failed to connect to gui-agent`). `t190v3e.sh` waits for the agent and checks that `qubes-guid` stays up; its results are the ones above.

## Files

- `logs/t190v3e.log`: the run these results come from. `logs/guid-paste-target-*.log`: the target qube's `qubes-guid` log after each case. `logs/setup.log`, `logs/rpm-output.log`: setup and package swaps. `logs/target-agent-journal.txt`: the target qube's GUI agent exiting with its `qubes-guid`.
- `logs/t190v3.log`, `logs/t190v3b.log`, `logs/t190v3d.log`: the runs that are not used (see above).
- `logs/2026-12-15-traces.md`: the 15 Dec runs of the same tree.
- `shots/`: the full-screen screenshots.
- `kit/`: the scripts, the test program and the RPM build script. `patches/`: the commit as a patch.

## Not covered

- A GUI domain other than dom0, and the Debian and Arch packages: only the Fedora 41 dom0 RPMs were built and installed.
- Qubes whose GUI agent is older than protocol 1.9: they never get images, so only their text traffic runs under the raised limit; not tested here.

No step was checked by hand.

Models used: finding by an earlier AI audit session whose model is not recorded, the PR's first version (code by an unrecorded model, text by Gemini 4 Carbon) replaced by this revision, code and commit message of the revision by Claude Opus 5.5 (chosen and tested on 15 Dec, commit and message redone on 16 Dec), verification by Claude Opus 5.5 (the bare-metal record of 12 Dec and the runs of 15 and 16 Dec), reviews by GPT 6.3 Astra (plan, patch and shape rounds of 16 Dec), text of this page by Claude Opus 5.5, PR description by Claude Opus 5.5 in a clean writer context with cuts by GPT 6.3 Astra (three cut-only rounds, the last on the second draft).

Written with AI assistance.

<!-- models: QubesOS/qubes-gui-daemon#190 -->
## Models used for each step of QubesOS/qubes-gui-daemon#190

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | an earlier AI audit session; the attribution record has no entry, so its model is not recorded |
| patch and commit message | Claude Opus 5.5 (option chosen and lab-tested on 15 Dec in lane RESUBMIT-CODE-gui-daemon-w2a; commit recreated and message rewritten on 16 Dec in this lane) |
| verification | Claude Opus 5.5 (bare-metal record of 12 Dec in lane L2-e2e-gui, runs of 15 Dec, end-to-end run t190v3e.sh of 16 Dec in this lane) |
| review | GPT 6.3 Astra (plan, patch and shape rounds, 16 Dec) |
| text | Claude Opus 5.5 (prose_writer.py, clean context, two drafts), cuts and reader tests by GPT 6.3 Astra (three rounds), one reader-skimmed sentence deleted and the disclosure sentence added by Claude Opus 5.5 (this lane) |
| decision facts push item proof readme | Claude Opus 5.5 (this lane) |
| earlier pr version | code by an unrecorded model, original title and body by Gemini 4 Carbon (attribution record); both replaced |
<!-- /models: QubesOS/qubes-gui-daemon#190 -->
