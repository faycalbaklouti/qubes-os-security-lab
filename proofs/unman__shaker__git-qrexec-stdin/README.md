# unman/shaker#38: sys-git clones and pushes hang on clients whose `/bin/sh` is bash

Clone, pull and push through shaker's sys-git can hang or fail on client qubes whose system shell is bash, which includes every Fedora template. `git-qrexec` starts a background logging pipeline with its own `exec cat`. Under dash, that `cat` reads `/dev/null`, so Debian clients work. Under bash it reads the same input as the forwarding line, and the bytes it takes never reach the server. The fix drops the `cat` from the logging line, which then logs only the request line, as it already does under dash.

[unman/shaker#38](https://github.com/unman/shaker/pull/38) is open on 18 December 2026, and its description links this page. The run below tested commit `3f3ae124fe583fb54d4c7583b944bd31585c921f` (tree `3ba53389`). The PR head is now the signed commit `b02cb29e`, pushed on 16 Dec with the same tree.

Upstream base: `https://github.com/unman/shaker` `main` `963a992539822518245dfb40533f909e33cac51e`. Patch: [`0001-Sys-git-fix-clone-and-push-hanging-on-Fedora-clients.patch`](0001-Sys-git-fix-clone-and-push-hanging-on-Fedora-clients.patch)

```diff
-( echo $GIT_EXT_SERVICE $2 $3; exec cat)| tee -a  /home/user/log > /home/user/log2 &
+echo $GIT_EXT_SERVICE $2 $3 | tee -a  /home/user/log > /home/user/log2 &
```

## Results

The run of 16 Dec 2026 used Qubes OS 4.3.2 on bare metal and three versions of shaker's `git/` directory: main, this patch, and this patch reverted (`git revert`, byte-identical to main). Logs are in [`rerun-d516f94/logs/`](rerun-d516f94/logs/).

| Fedora 44 client | main | patched | reverted |
|---|---|---|---|
| clone `big`, 5 runs | 0 ok, 5 hung | 5 ok | 0 ok, 5 hung |
| clone `small`, 5 runs | 0 ok, 5 hung | 5 ok | 1 ok, 4 hung |
| push 4 MB, 5 runs | 0 ok | 5 ok | 0 ok |
| README flow | hung | ok | ok |
| 30 clones of `big` | 4 ok | 30 ok | 1 ok, rerun 0 ok |

The patched clones of `big` were `git fsck` clean. The README flow is `git pull sg master` into a new repository.

On main the pushes failed with `remote end hung up` and left no refs on the server. With the patch all 5 refs reached the server. The reverted arm left no refs on the server either. Its 30-clone loop ran twice, because an unrelated policy failure spoiled three calls of the first loop. The rerun got 0 of 30 (see [What was not covered](#what-was-not-covered)).

The Debian 13 client (`/bin/sh` is dash) passed all 16 operations on main, patched and reverted.

Files: `test-stock.log`, `test-fixed.log`, `test-reverted.log`, `loop-*.log`.

After 30 patched clones, `~/log` still has exactly 30 lines, all `git-upload-pack 3 big` (`loop-fixed.log`). That is what a Debian client logs on main too.

## What the logging pipeline took

Five seconds into a clone of `small` on main, the logging pipeline had read git's `want` and `done` lines, which the server never got (`anatomy-stock.log`):

```
$ cat ~/log2     # what the logging pipeline read from git's stdin
git-upload-pack 3 small
00a2want 9d91d12721bf21f9dbd7d3b2f448e9ea07e46b58 multi_ack_detailed side-band-64k thin-pack no-progress ofs-delta deepen-since deepen-not agent=git/2.56.1-Linux
0032want 9d91d12721bf21f9dbd7d3b2f448e9ea07e46b58
00000009done
```

With the patch (`anatomy-fixed.log`), `~/log2` holds only `git-upload-pack 3 small`, and the clone has already finished when the snapshot is taken. The reverted arm looks like main again (`anatomy-reverted.log`).

## Environment

- Host: Qubes OS 4.3.2 on bare metal, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen page sharing off (`sharing_used_memory: 0`).
- dom0 packages: `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-4.3.15-1.fc41`, `qubes-mgmt-salt-dom0-4.2.4-1.fc41`, `salt-3007.15-2.fc41`.
- Server qube: an AppVM on `debian-13-xfce`, with the prefs that `git/create.sls` sets (no netvm, 400/800 MB, 2 vcpus, cups off). `git.install` was applied with `qubesctl`.
- Fedora client: an AppVM on stock `fedora-44-xfce`, `/bin/sh` -> bash 5.3.9, `git-core` 2.56.1 (installed from the Fedora 44 RPM, the template has no git). `git.install_client` was applied with `qubesctl`.
- Debian client: an AppVM on `debian-13-xfce`, `/bin/sh` -> dash, git 2.47.3. `git.install_client` was applied with `qubesctl`.
- Policy: `qubes.Git * CLIENT @anyvm allow target=SERVER` (the README rule, with `allow` instead of `ask`).

SHA-256 of `git-qrexec`:

- main and reverted: `d5dea509c0dbb99275e592c536ceae9e8111cc11c6aed0f0ff97fc2a0c451be5`
- patched: `9297a8ecbe5543c14079e6fb67418c88369d94a289840ecc2ba8a070c948aca5`

The three throwaway qube names in the logs end in `-git`, `-fc` and `-deb`.

Details: `rerun-d516f94/logs/env.log`, `setup.log`, `apply-*.log`. qubesd kept the same start time through the whole run (`qubesd.log`).

## How it was run

[`rerun-d516f94/scripts/run-all.sh`](rerun-d516f94/scripts/run-all.sh) drives [`sg.sh`](rerun-d516f94/scripts/sg.sh) in dom0. [`client-test.sh`](rerun-d516f94/scripts/client-test.sh), [`loop.sh`](rerun-d516f94/scripts/loop.sh) and [`anatomy.sh`](rerun-d516f94/scripts/anatomy.sh) run in the Fedora client as `user`.

1. For each arm, shaker's `git/` directory was copied to `/srv/salt/git` in dom0 and the real states were applied: `qubesctl --skip-dom0 --targets=SERVER state.apply git.install` (main only) and `qubesctl --skip-dom0 --targets=CLIENTS state.apply git.install_client`. The directory was removed after each apply.
2. In the server: bare repositories `big` (5 commits of 20 random 100 kB files), `small` (one README) and `push` (empty) under `/home/user/repos` (`repos.log`).
3. In each client, 5 times each with a 60 s timeout: `git clone -q "ext::git-qrexec SERVER 3 big"`, the same for `small`, and `git push` of a new 4 MB commit into `push` from a repository set up like the README. Then the README's flow for an existing repository on `small` (`git init`, remote, `git pull sg master`). After each operation the script prints how many bytes the logging pipeline wrote to `~/log2`.
4. `loop.sh`: 30 clones of `big` in the Fedora client, 15 s timeout each, each checked with `git fsck`.
5. `anatomy.sh`: one clone of `small`, then the process tree and `~/log2` after 5 s.

## The same lines without Qubes

[`rerun-d516f94/logs/stdin-three-arms.log`](rerun-d516f94/logs/stdin-three-arms.log) runs the real `git-qrexec` of each arm, with `wc -c` in place of `qrexec-client-vm`, 20 times per shell on 108,917 bytes of input (Ubuntu 24.04, bash 5.2.21, dash 0.5.12). It is supporting evidence, not a live run.

| Arm | bash | `bash --posix` | dash |
|---|---|---|---|
| main | 0 of 20 got every byte | 3 of 20 | 20 of 20 |
| patched | 20 of 20 | 20 of 20 | 20 of 20 |
| reverted | 1 of 20 | 0 of 20 | 20 of 20 |

## What was not covered

- The server was a throwaway qube with the prefs of `git/create.sls`, not a qube named `sys-git` created by `git.create`. Because `add-remote` hard-codes `sys-git`, the client remotes were written by hand in the format `add-remote` uses: `ext::git-qrexec QUBE 3 REPO`.
- The policy used `allow` instead of the README's `ask`, so no confirmation dialog was clicked.
- No Fedora 43 or Whonix client, and no client with a network connection. Only the client side changes, so `qubes.Git` in the server was main's in every arm.
- During the reverted arm's 30-clone loop, another test on the same host left a broken policy file for 30 s. dom0 couldn't load its policy then and refused three of the 30 calls (`policy-refusals.log`). Those three don't count as results. The loop was run again right after, still on the reverted file: 0 of 30 (`loop-reverted-rerun.log`).
- All test qubes, `/srv/salt/git` and the policy file were removed afterwards (`cleanup.log`).

## Earlier run

`logs/`, `scripts/`, `container-matrix/` and [`0001-git-keep-git-qrexec-s-logging-line-off-git-s-stdin.patch`](0001-git-keep-git-qrexec-s-logging-line-off-git-s-stdin.patch) are from the run of 12 Dec on the same host. The first PR version tested there fed the logging line `</dev/null` instead of dropping its `cat`. On the Fedora 44 client, 2 of 30 clones worked on main and 30 of 30 with that version. The Debian 13 client passed all 16 operations on both. The container matrix there ran that version on Fedora 42, 43 and 44 and Debian 12 and 13.

<!-- models: unman/shaker#38 -->
## Models used for each step of unman/shaker#38

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB: no lane or record names the finder of unman/shaker#38) |
| code | Claude Opus 5.5: commit 3f3ae124 (tree 3ba53389) written in lane RESUBMIT-V3-unman-shaker-2 on 16 Dec (transcript /srv/lanes/RESUBMIT-V3-unman-shaker-2/out.jsonl, 354 of 354 assistant messages claude-opus-5-5); it replaces abb38d44, whose line was written by Claude Opus 5.5 on 12 Dec (session ses_d95ca0105ffeaQQombDVGOzjwd, per DEEP-ATTRIB) |
| verification | Claude Opus 5.5: live three-arm run on Qubes OS 4.3.2 bare metal (main, patched, reverted; Fedora 44 and Debian 13 clients, formula states via qubesctl) and the shell reproducer on all three arms, 16 Dec, this lane. Earlier, for abb38d4: the 12 Dec live run and container matrix (models not recorded), reviewed by Claude Fable 5.2 and Gemini 4 Carbon (tracker advisory 56) |
| review | plan round 1, 16 Dec: GPT 6.3 Astra (3 blocking points, all answered), shape round 2, 16 Dec, tree 2e22e0cf: Gemini 4 Neon (shrink: drop the dead exec cat; applied). GPT 6.3 Astra failed after 9 s, not counted, shape round 3, 16 Dec, tree 3ba53389: GPT 6.3 Astra (ship, 0 blocking), prose round 1, 16 Dec: GPT 6.3 Astra (cut and reader, clean), before posting on 12 Dec: unknown (DEEP-ATTRIB) |
| text | PR body by Claude Opus 5.5 through prose_writer.py (model claude-opus-5-5), cut by GPT 6.3 Astra in prose round 1; fact sheet, one corrected clause, two style rewordings before the round, the disclosure sentence, the commit message, the title and the proof README by Claude Opus 5.5 |
| kind judgement | bug:mid as set when the PR was opened on 12 Dec (model not recorded) and named by the orchestrator; kept by Claude Opus 5.5 in this lane: a client-side hang with no security claim |
<!-- /models: unman/shaker#38 -->

Models used: the table above gives the model of each step of the PR, and this page's text was rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
