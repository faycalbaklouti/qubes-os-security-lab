# K1b: end-to-end tests for five community submission kits (12 Dec 2026)

All five kits were run end to end before and after the patch, with a normal-use regression check, and are READY. Nothing was posted. Upstream HEADs were re-checked at the end (`git ls-remote`, 11:40 UTC) and are still the commits the patches were built on.

| Kit | Status | Where it ran | Before | After | Proof |
|---|---|---|---|---|---|
| Rudd-O/qubes-shared-folders (`0a2fd60`) | READY | bare-metal Qubes OS 4.3.2 (perf2bm): dom0 package + 3 Fedora 44 qubes, RPMs built from the spec, real dom0 prompt (screenshots) | client with a grant for `shared` mounts `shared/link/private` with no prompt, reads and writes `~/outside`; same after renaming the symlink over a shared dir | both refused (exit 126, "reached through a symlink"); subfolder mount/read/write/remount, root remount, and prompt for an ungranted client all work | `proof/shared-folders/` |
| unman/shaker sys-git (`963a992`) | READY | perf2bm: real `git.install` / `git.install_client` Salt states via qubesctl, real qrexec, README-style per-repo policy | `public` grant clones `secret` (`key.txt`) and force-pushes over it; one-liner prints `secret` refs | refused; `secret` unchanged; clone/pull/push of `public` work; direct `secret` still "Request refused" | `proof/shaker-git/` |
| unman/shaker gh key (`963a992`) | READY | perf2bm qube with internet via SOCKS over `qubes.ConnectTCP`; real `qubes-doc.install` state via qubesctl; a second independent run (K1b2) also did `qubes-builder.install` | `Transaction failed: Signature verification failed` | `gh version 2.107.0` installed | `proof/shaker-gh-key/` |
| Rudd-O/qubes-pass (`528bff5`) | READY | perf2bm: vault + client Fedora 44 qubes, `make rpm` packages, real qrexec | `qvm-pass show broken/entry` exit 0, empty | exit 2; good entry, missing entry (8), list, insert unchanged | `proof/qubes-pass/` |
| v4l2loopback/v4l2loopback (`1023148`) | READY | throwaway Ubuntu 24.04 VM (kernel 6.8.0-147-generic, hardened usercopy) on AWS KVM, `make && make install`, one fresh boot per run | `poc.c`: `kernel BUG at mm/usercopy.c:102` (MJPEG and default format) | `read()` returns 1228800, no kernel message; MJPEG + YUYV streaming byte-identical before and after | `proof/v4l2loopback/` |

All paths are under `/srv/qubes-lab/runs/completion-20261212/K1b-e2e-community-kits/`. Each kit has `kits/<kit>/pr.md` (judge's changes applied, "Tested" paragraph, `<PROOF_URL>` placeholders, verbatim traces in `<details>`), `commit-msg.txt` and `patch/*.patch`; each proof dir has `README.md` (environment, versions, commands, before/after table, what was not covered) and `logs/`.

## Changes to the kits besides the test results

- qubes-pass: the old PR text and commit message said `qvm-pass get ENTRY`, but the client has no `get` subcommand (`get` is only the wire command); it's `qvm-pass show ENTRY`. Fixed in `pr.md`, `commit-msg.txt`, and the regenerated patch (code unchanged).
- shared-folders: issue text folded into the PR, `Fixes #ISSUE` dropped. Live, the rename variant works only when the client then asks for a folder *below* the renamed symlink; asking for the symlink itself fails on master too (`mount: bad option`). The PR table says exactly what was run; the 400-reconnect race from the old harness is not claimed.
- shaker-git: reproducer in the PR body, no issue, `Fixes #ISSUE` dropped.
- gh key: `[low priority]` dropped; keyring sha256 and both fingerprints added; dnf and qubesctl results replace the rpmkeys-only lines.
- v4l2loopback: SECURITY.md sentence added (`<ADVISORY_URL>` placeholder for the tracker advisory published 4 Dec), hardened-usercopy scope stated, `poc.c` and logs linked, streaming regression added. Also ran the same kernel with `hardened_usercopy=off`: master's `read()` returns EFAULT with no kernel message, patched returns 1228800. No kernel built without `CONFIG_HARDENED_USERCOPY` was tested.

## Things found along the way (not part of these PRs)

- shaker `git-qrexec` hangs on Fedora 44 clients: its background logging line `( echo ...; exec cat) | tee ... &` also reads git's stdin under bash 5.3.9 (Fedora 44's `/bin/sh`), so every clone hangs, on master too. dash and bash 5.2 don't do this. The test client used dash as `/bin/sh` to match the formula's Debian template. A separate small upstream bug; recorded in `proof/shaker-git/README.md` and `logs/fedora-client-hang-trace.log`.
- shaker `qubes-doc.install` / `qubes-builder.install` on Fedora 44 still report `nodejs` / `pacman-key` as failed after the key fix (package naming; formulas target Fedora 43, not tested).
- v4l2loopback main: GStreamer `v4l2sink` 1.24.2 and `v4l2-ctl --stream-out-mmap` fail as writers on master and patched alike ("buffer 0 was not queued", REQBUFS EINVAL); not investigated, so the streaming writer is the small `writer.c` in the proof.

## Evidence tiers and caveats

- Live bare metal (perf2bm, Qubes OS 4.3.2, Xen 4.19.6, Xen dom0 without KSM): shared-folders, sys-git, gh key, qubes-pass.
- Real-kernel VM (AWS KVM host with KSM on; functional test, not timing): v4l2loopback.
- shaker-git and gh key used `fedora-44-xfce` qubes; the formulas' own templates are Debian (sys-git) and Fedora 43 (gh), which were not used. The gh-key qube reached the internet through a SOCKS proxy (ssh reverse forward on dom0 loopback + `qubes.ConnectTCP`), standing in for the update proxy, because perf2bm qubes have no NetVM. The nested labs were unavailable (main lab not answering, e2e1 lab2/lab3 marked NOT-READY by INFRA).
- shared-folders: the dom0 package was installed and removed under `flock /root/e2e/LOCK` (held 11:17-11:33 UTC); the `.rpmsave` policy file and empty Python dir it left were removed and the removal verified. The screenshots are whole-screen captures and show other lanes' windows.
- qubesd on perf2bm was restarted by other lanes several times during the runs; one gh-key state run was cut off by that and re-run (both logs kept).

## Cleanup

All `e2e-k1b-*` qubes removed on perf2bm, nested lab2 (`e2e-k1b-gh` was gone when lab2 was reset), and none left on lab3. Temporary dom0 policy files and `/srv/salt/git`, `/srv/salt/qubes-doc` removed. The reverse ssh forward was stopped. The AWS VM disk images were deleted; the lane uses about 40 MB on AWS (build outputs and RPMs under `work/`; the large git clones were deleted).

## Files in this lane written by another session

A parallel session (its scripts say "K1b2") wrote into this lane's proof directories. They are not referenced by the K1b READMEs except where stated; review before publishing:
- `proof/shaker-gh-key/logs/`: `gh-perf2bm-run.sh`, `dom0-gh-proxy.py`, `state-qubes-{doc,builder}-{stock,patched}.log` (10:04-10:10 UTC). Consistent with K1b's results; the README cites them as the second, independent run.
- `proof/v4l2loopback/`: `guest-G-patched-video.log`, `v4l2loopback-streaming.{gif,mp4,png}` (11:27 UTC) and `logs/serial-F-patched-userspace-stream.log` (09:48 UTC). Not checked by K1b and not cited in the PR or README.
