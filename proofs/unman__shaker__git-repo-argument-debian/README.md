# unman/shaker `sys-git`: per-repository policy and the default `ask` rule, end-to-end test on Debian

A compromised client qube that dom0 policy allows one repository in sys-git can read another repository there and replace its history. The client only needs control of what it writes to the git service on stdin. It names the other repository there, and the service serves that name without comparing it with the repository that policy allowed. This affects sys-git set up with the formula, both under the per-repository rules from its README and under its default `ask` rule. Both cases were shown on Qubes OS 4.3.2, in tables A and B below.

With [unman/shaker#36](https://github.com/unman/shaker/pull/36) the service refuses these requests, and with its commit reverted they work again. Clone, push and pull of the allowed repository work in all three cases.

Under the default rule, the dom0 prompt names the repository `public`. Allowing it served `secret` on `main` and with the revert, and nothing with the PR.

This run uses the template of the formula, `debian-13-xfce`, where `/bin/sh` is dash. The run of 12 Dec used Fedora 44 qubes ([its proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/792630e9e6395b8177d225c928aeb55a3bad7ca4/proofs/unman__shaker__git-repo-argument/README.md)).

## Environment

| | Tables A and C | Table B |
|---|---|---|
| System | Qubes OS 4.3.2 in a KVM virtual machine, KSM on in the host (nothing here depends on timing or memory) | Qubes OS 4.3.2 on bare metal, KSM off |
| Xen, dom0 kernel | 4.19.6, `6.18.66-2.qubes.fc41.x86_64` | 4.19.6, `6.18.64-1.qubes.fc41.x86_64` |
| dom0 packages | `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-4.3.15-1.fc41`, `qubes-mgmt-salt-dom0-4.2.4-1.fc41`, `salt-3007.15-2.fc41` | `qubes-core-dom0-4.3.53-1.fc41` (`scripts/ask.sh` stops on any other), `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-desktop-linux-common-4.3.1-1.fc41` |
| Throwaway qubes on `debian-13-xfce`, no net qube | `sys-git` with the prefs that `git/create.sls` sets (400 MB, maxmem 800 MB, 2 vcpus), and `client` | `test-sys-git` with the same prefs, and `test-client` |
| Trees | `main` `963a992`; the PR head `45a0870` (tree `bf2de57`); the PR reverted, `f98ec80`, with the same `git/` as `main` | the same |
| How `qubes.Git` got into the sys-git qube | the states `git.install` and `git.install_client` from each tree | the file `git/qubes.Git` from each tree, copied to `/etc/qubes-rpc/qubes.Git` |
| Installed `qubes.Git`, SHA-256 | `c00fa0b9...` for `main` and the revert, `b9dc3002...` for the PR (`logs/apply-*.log`) | the same two hashes (`logs/ask-run.log`) |

Tables A and C ran on a shared test system that needs unique qube names. This page calls those qubes `sys-git` and `client`, and the logs show the original names.

## How it was run

The commands for tables A and C are in `scripts/run.sh`. Two small wrappers in the same folder run it, one per pass. For each tree:

1. Copy the `git/` directory of the tree to `/srv/salt/git` in dom0, then apply the states of the formula:

   ```sh
   qubesctl --skip-dom0 --show-output --targets=sys-git state.apply git.install
   qubesctl --skip-dom0 --show-output --targets=client state.apply git.install_client
   ```

2. Create two bare repositories, `public` and `secret`, in the sys-git qube. The second one holds a file `key.txt` with a test token.
3. Allow the client only `public`, with the per-repository rule from the README. Here the rule says `allow` instead of `ask` and covers only the test client:

   ```text
   qubes.Git  +public  client  @anyvm  allow target=sys-git
   qubes.Git  *        client  @anyvm  deny
   ```

4. Run the checks from the client. The helper `evil-qrexec` is the shipped `git-qrexec` with two names swapped. It names `secret` on stdin and `public` in the qrexec call:

   ```sh
   (echo $GIT_EXT_SERVICE 3 secret; exec cat) | qrexec-client-vm sys-git qubes.Git+public
   ```

Table B ran on bare metal with `scripts/ask.sh`. The script sets the default rule of the formula for the test client, `qubes.Git * test-client @anyvm ask default_target=test-sys-git`. Then the client calls the service as in A1, once per tree. A helper, `scripts/click_ask.py`, does what the user would do at the dom0 screen. It waits for the prompt and saves the whole screen. Then it allows the call with Enter, or with a click on OK when Enter doesn't close the prompt. The dom0 screensaver was active and held the keyboard and pointer. So the script deactivated it for the run and activated it again at the end.

## Results

**A. Through the grant for `public`.** Logs: `logs/test-*.log`.

| | Client action | `main` | PR | PR reverted |
|---|---|---|---|---|
| A1 | `printf 'git-upload-pack 3 secret\n0000' \| qrexec-client-vm sys-git qubes.Git+public \| head -c 200` | the ref advertisement of `secret`, `0105ded496de... HEAD` (`secret` is at `ded496d`) | nothing | the ref advertisement of `secret`, `0105319e1de2... HEAD` (`secret` is at `319e1de`) |
| A2 | `git clone ext::evil-qrexec stolen` | `stolen/key.txt` holds `TOKEN=only-for-trusted-qubes` | refused, no `key.txt` | `key.txt` read |
| A3 | `git push --force ext::evil-qrexec master:master` | `secret` holds only `304d882 overwritten by client` | refused, `secret` keeps `02f14b8 secret initial` | `secret` holds only `b23d0de overwritten by client` |

**B. Under the default `ask` rule, with the prompt allowed.** Logs: `logs/ask-run.log`.

| | The client asks for `qubes.Git+public` and names `secret` on stdin | `main` | PR | PR reverted |
|---|---|---|---|---|
| B1 | dom0 policy log | `allowed to test-sys-git` | `allowed to test-sys-git` | `allowed to test-sys-git` |
| B2 | What the client received (`head -c 200`) | `010594713d5d... HEAD` (`secret` is at `94713d5`) | nothing | `010594713d5d... HEAD` |
| B3 | Log of `qubes.Git` in the sys-git qube | `starting git-upload-pack /home/user/repos/secret` | `Params: git-upload-pack 3 secret`, nothing started | `starting git-upload-pack /home/user/repos/secret` |

This is the prompt on `main`, captured as a whole screen just before it was allowed. The PR and revert runs showed the same prompt (`shots/ask-dialog-pr.png`, `shots/ask-dialog-reverted.png`).

![dom0 prompt: allow qubes.Git+public from test-client to test-sys-git](shots/ask-dialog-main.png)

**C. Must keep working.** Logs: `logs/test-*.log` and `logs/anyrepo2-*.log`.

| | Check | `main` | PR | PR reverted |
|---|---|---|---|---|
| C1 | Clone, commit and push `public` with the shipped `git-qrexec` | works | works | works |
| C2 | `git init`, `git remote add` and `git pull` of `public`, as the README shows | works | works | works |
| C3 | Clone `secret` with the shipped `git-qrexec`, which calls `qubes.Git+secret` (denied) | `Request refused` | `Request refused` | `Request refused` |
| C4 | The any-repository rule from the README (`qubes.Git * client @anyvm allow target=sys-git`): clone `secret` with the shipped `git-qrexec` | works, `key.txt` read | works, `key.txt` read | works, `key.txt` read |
| C5 | Same rule, a plain `qubes.Git` call with no argument and `secret` on stdin | served | refused | served |

C5 is the one change beyond the fix. The shipped `git-qrexec` always names the repository in the call, so it never calls the service without one.

The file `logs/dash-unit.txt` comes from `scripts/dash-unit.sh`. It runs `qubes.Git` of each tree under dash 0.5.12, with a stub that prints the path it would serve. With `main` and the revert, the service serves the name from stdin whether the argument matches, differs, is unset or is empty. With the PR it serves only the matching call, and the other three exit 1.

## What was not covered

The state `git.create` was not run. On a shared test system it would create a sys-git qube and add a rule to `30-user.policy`, which other tests use. The test qubes got the prefs it sets instead. The `3isec-qubes-git` RPM wasn't installed either. Its `%post` scriptlet applies the same two states.

The any-repository checks first ran right after A3 had replaced `secret`. So the file with the token was missing on `main` (`logs/first-pass/`). They ran again on fresh repositories, in the second-pass logs listed below.

The scripts remove the test qubes, `/srv/salt/git` and the temporary policy files at the end.

## Files

| Path | What it holds |
|---|---|
| `logs/env.log`, `logs/setup.log` | versions, qube prefs, the per-repository policy |
| `logs/apply-*.log`, `logs/repos-*.log`, `logs/test-*.log` | Salt runs, repository setup and checks A1-A3 and C1-C3, one file per tree |
| `logs/apply2-*.log`, `logs/repos2-*.log`, `logs/anyrepo2-*.log` | the second pass on fresh repositories, checks C4 and C5 |
| `logs/first-pass/` | the first any-repository pass, after A3 had replaced `secret` |
| `logs/ask-run.log`, `logs/click-*.log` | table B, with the log of the helper for each tree |
| `logs/dash-unit.txt` | the script-level check under dash |
| `shots/ask-dialog-*.png` | the dom0 prompt for each tree, whole screen |
| `scripts/` | every script these logs came from |

Models used: finding and patch (commit `45a0870`, 12 Dec) by models that weren't recorded. Claude Opus 5.5 wrote the same check again from `main` on 15 Dec and kept the posted commit. Tests of 12 Dec and on this page by Claude Opus 5.5. Review on 12 Dec by Claude Fable 5.2 and Gemini 4 Carbon. Review of the plan on 15 Dec by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5. Review of the final tree on 15 Dec by GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.1 and Claude Opus 5.5. Review of the same tree on 16 Dec by GPT 6.3 Astra. Text of the PR description by Claude Opus 5.5, with three rounds of cut and reader review by GPT 6.3 Astra. Text of this page by Claude Opus 5.5.

Written with AI assistance.

<!-- models: unman/shaker#36 -->
## Models used for each step of unman/shaker#36

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not recorded (RESUBMIT-ATTRIB/attribution.json, entry unman/shaker#36) |
| code | commit 45a0870 by an unrecorded model (12 Dec); written again from main with the same line by Claude Opus 5.5 on 15 Dec and kept unchanged by Claude Opus 5.5 on 16 Dec |
| verification | tests of 12 Dec (earlier proof page) and of 15 Dec (this proof page) by Claude Opus 5.5; reviews by Claude Fable 5.2 and Gemini 4 Carbon (12 Dec, advisory 56) |
| text | PR body by Claude Opus 5.5 through prose_writer.py (MODEL.txt and writer session: claude-opus-5-5), cut and reader review by GPT 6.3 Astra in three rounds; fact sheet, disclosure sentence, proof README, the per-run fold split and the changes recorded in each round's RESPONSES.md by Claude Opus 5.5 |
| review | shape round 16 Dec on tree bf2de574: GPT 6.3 Astra (ship, 0 blocking), prose rounds 1 to 3: GPT 6.3 Astra (cut and reader, all clean), 15 Dec plan and shape rounds: GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.1, Claude Opus 5.5, 12 Dec: Claude Fable 5.2 and Gemini 4 Carbon (advisory 56) |
<!-- /models: unman/shaker#36 -->
