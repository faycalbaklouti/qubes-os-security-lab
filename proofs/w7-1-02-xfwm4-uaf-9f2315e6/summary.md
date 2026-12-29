# FIX-PR27-UPSTREAM-9F2315E6-SONNET-20261229 - summary

Replaces the custom patch of `QubesOS/qubes-desktop-linux-xfce4-xfwm4#27` with an exact copy of Xfce's own fix (xfwm4 commit `9f2315e6df348a2c7a66f9231fb964cfaf2b9359`, in `xfwm4-4.21.0`). Nothing was pushed, posted or signed.

## Result

| Item | Value |
|---|---|
| Repo, branch | `/tmp/deep-races-20261227/fix-pr27-upstream/repo`, `fix/xfwm4-terminate-dialog-uaf`, one commit on `origin/main` `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f` |
| `HEAD` | `92af8da8291626df697f034526015f6a64679524` |
| `HEAD^{tree}` | `1f151e5761b8d6e3b1abe2e0543f427d54d712de` |
| Author, committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no `Co-authored-by`, no `Signed-off-by` |
| Subject | `Backport upstream fix for terminate dialog use-after-free` (names upstream commit `9f2315e6df34`, `xfwm4-4.21.0`, Xfce issue 822) |
| Files | `0010-client-Fix-use-after-free-in-terminateCloseDialog.patch` (the upstream mail as fetched from `https://github.com/xfce-mirror/xfwm4/commit/9f2315e6df348a2c7a66f9231fb964cfaf2b9359.patch`, upstream author correctmost kept, copy in `upstream-9f2315e6df34.mbox`), `xfwm4.spec.in` (+1, `Patch9:`), `series-debian.conf` (+1, before the stale `0009-XXX` entry as before) |
| Apply check | `patch -p1 --fuzz=0` on `xfwm4-4.18.0` after 0001..0009: all hunks apply, offsets 171 and 127 in `client.c`, 2 in `client.h`, none fuzz |
| Slot | `0010`/`Patch9`, the same slot as `#26` and `#28` (both open PRs also add a `0010-*.patch` and touch both lists, one line each). Whichever merges later renames its patch to `0011` with `Patch10:` and keeps both lines; the tree changes with a rename, so it needs a fresh shape review |
| `style-check` | `--kind commit-msg`: 0 failures, 0 warnings. `--kind shape --base 4ff19c6e...`: 0 failures, 0 warnings |

## Build and ASan results

Container `pr27-xfwm4-build` (image `localhost/w7-1-02-xfwm4-build:f41`, Fedora 41, lane directory mounted as `/work`). Tests are the unchanged harness of `fix-w7-1-02-xfwm4-uaf` (`tests/`, 5 scenarios: `destroy`, `unmap`, `dialog-actions`, `responsive`, `churn`; Xvfb, real `helper-dialog`, XTest key presses). Round script `tests/run-round.sh`, log `round.log`, per-run logs in `out/`.

| Item | Value |
|---|---|
| RPM build | `rpmbuild -bb` with `xfwm4.spec.in` of this branch: `%prep` applies `0010-client-...patch` with `--fuzz=0`; rc 0 |
| Compiler warnings | 11 in the base build, 11 in the patched build (ASan builds and both RPM builds), warning lists identical after removing line numbers: 0 new |
| Rebuilt shipped `xfwm4` (RPM) | `e4335c89bd4acb3d703c21a35e706e1bb020e9da100d07677a6960e6cd2c01a2` (`xfwm4-patched-fc41`); unpatched `1e00d3e22b632cbd0135c01d0ba6c8eef192431ea129cc7d17e865808dea7d97` (`xfwm4-base-fc41`) |
| RPM files | patched `2386e168f018f535831c609dc660e146f244b8fa2925fc546ac1148a501da767`, unpatched `c2ddfd4798f706d704589214459e1b186d9b6cbb88454ef7a3edcf882e0e972d` (file hash changes with build time, the binary does not) |
| ASan binaries | unpatched `a41af11052a7b20d79eab497e0a0aa04e437a481137ce702097426ab3380ce0a`, patched `00c06d947a28e04683a8a8befc74331eb953754e8b65c0290413d14549b06eec` |

| Arm | `destroy` | `unmap` | `dialog-actions` | `responsive` | `churn` |
|---|---|---|---|---|---|
| unpatched, ASan build | heap-use-after-free, `terminate.c:42` (xfwm4 exit 1, 2 sanitizer reports) | same | clean | clean | clean |
| **patched, ASan build** | **clean** | **clean** | **clean** | **clean** | **clean** |
| unpatched, installed RPM | clean (silent bug) | clean | clean | clean | clean |
| **patched, installed RPM** | **clean** | **clean** | **clean** | **clean** | **clean** |

"Clean": test exit 0, xfwm4 exit 0, 0 sanitizer reports, 0 GLib criticals. The unpatched trace: `READ of size 4 ... 1620 bytes inside of 1704-byte region`, `#0 terminateCloseDialog terminate.c:42`, `#1 terminateProcessIO terminate.c:91`, freed by `clientFree client.c:1560`, allocated in `clientFrame client.c:1801`. Patched ASan run: 0 sanitizer reports in all 5 scenarios.

strace on the installed RPMs (`kill` and failing `close` of xfwm4's own process, `destroy`): unpatched `kill(27274, SIGKILL) = 0`, `kill(27274, SIGKILL) = 0`, `close(12) = -1 EBADF`; patched `kill(29527, SIGKILL) = 0` only. `unmap` gives the same pattern (`out/*-strace-summary.txt`).

## Live Qubes OS 4.3.2 evidence (not re-run here)

`live-qube-stall-4.3.2.log` (earlier run by another lane): unmodified dom0 `xfwm4-4.18.0-4.fc41` (stock `/usr/bin/xfwm4`), a throwaway qube whose GUI agent sends a window-name message header and withholds the payload for 7 s. After the close request, `helper-dialog` for that qube's window ran in dom0, was gone after the window was destroyed, and xfwm4 kept running. The log names the test qube `untrusted-test`; the prose says `untrusted-test`.

## Not verified here

- No live dom0 run of the rebuilt `9f2315e6df34` binary: this host has no dom0 transport (`/srv/qubes-lab/scripts` is absent). The live regression fold in the PR therefore uses the earlier live `xfce4-terminal` check (a `vault` window with frame extents `4, 4, 24, 4`) that ran the other, own-written patch, and the PR text says so. The rebuilt binary's normal-use coverage is the `responsive` and `dialog-actions` scenarios.
- The live stall run was on stock xfwm4 without a sanitizer, so it shows the trigger, not the use-after-free. Heap reuse by a qube and any worse effect were not tried. No strace was taken during the live run.
- Fedora 40, Debian builds, and xfwm4 4.20.0 (the earlier lane applied the equivalent diff on the `xfce-4.20` branch stack with `--fuzz=0`; this patch is a different file and was not re-applied there).

## Models

All Claude (`claude-sonnet-5-6` and `claude-sonnet-5-5`; the session transcript has the exact mix). No cross-family review ran in this lane: the diff is Xfce's own commit unchanged, and the shape review of the exact tree (`1f151e5761b8...`) is left to the judge.

## Prose and review

Drafts are in `prose/` (`issue-11505-title.txt`, `issue-11505-body.md`, `pr27-title.txt`, `pr27-body.md`, `pr27-ready-comment.md`), `style-check` of all three kinds in `prose/style-check.log`: 0 failures, 0 warnings each.

- Cross-family review: `openai/gpt-6.3-astra` (category `deep`, read-only, child task `st_01a2c1a2`) found the patch byte-identical to the upstream mail and the packaging and numbers correct. It asked to qualify the live-versus-ASan claim, drop test narration from the visible PR text, make the slot-collision sentence work for three PRs, label the anonymized names and shortened paths, and replace the `PROOF_COMMIT_SHA` placeholders. The first five are applied. The style checker requires a reviewer of another family on a PR, which is why this review ran here.
- Open for the judge: replace `PROOF_COMMIT_SHA` in the issue and PR bodies once the proof folder is committed (it must also hold this lane's `out/`, `tests/run-round.sh` and `live-qube-stall-4.3.2.log`; the anonymized `untrusted-test` name is in the posted traces, the log keeps `untrusted-test`), repeat the duplicate search with an authenticated GitHub client, and confirm the `[sec:low]` regrade and `P: minor` request before posting (Opus 5.5's `VER-OPUS-W2-B1` recommended both once the live trigger reproduced).
- The PR's regression fold is the earlier live `xfce4-terminal` run of a different patch, labelled so in its summary. A live run of the rebuilt binary on a dom0 was not possible from this host.
