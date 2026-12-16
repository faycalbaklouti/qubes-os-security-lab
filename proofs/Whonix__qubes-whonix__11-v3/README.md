# Whonix/qubes-whonix#11: replace-ips and files under /home

A Whonix-Workstation qube rewrites IP addresses as root at boot, including in the XChat and HexChat config files in `/home/user`. On master the script follows a symlink that the user puts there, so it rewrites a root-owned file. A FIFO there makes it hang at boot. With the fix it skips both and still updates ordinary config files.

PR: [Whonix/qubes-whonix#11](https://github.com/Whonix/qubes-whonix/pull/11), fixing [#10](https://github.com/Whonix/qubes-whonix/issues/10).

## What was tested

| Revision | Commit | `.deb` sha256 | `replace-ips` sha256 |
|---|---|---|---|
| master | `f4176a737239723554c20089e2cd3ddba7174264` | `c7c9427a...a025d` | `83b9f878...d8d9` |
| PR branch (tree `6efcc31fecac4e21c7bf01bad19945a2970cfa6e`) | `cf4342e772b16a6b2a9d6ed24faeade8c4b34d4b` | `5cc1582e...6d56` | `9ea2b8cc...4021` |
| PR branch with the fix reverted | `git revert` of the fix | `c7c9427a...a025d` (same bytes as master) | `83b9f878...d8d9` |

All three were built with `dpkg-buildpackage -b -us -uc` in a `debian:trixie` container (`logs/build-lint.log`). pylint rates master and the branch 10.00/10. bandit reports the same 25 Low findings on both, so none are new.

## Live boot test

This ran on Qubes OS 4.3.2 with Xen 4.19.6 and `qubes-core-dom0` 4.3.53, in a lab nested under KVM. Kernel samepage merging was on at the outer host. These are functional checks only, with no timing or memory claims.

The test qube is a throwaway AppVM, shown as `test-ws` in the logs. Its template, `test-ws-template`, is a clone of `whonix-workstation-18` (Debian 13) with the `.deb` under test installed. The script is `scripts/boot-run.sh`.

Setup before each boot:

1. As root, write a 0600 file `/rw/victim.conf` that contains `default_ws = 10.152.152.11`.
2. As `user`, replace `~/.xchat2/xchat.conf` with a symlink to that file.
3. As `user`, replace `~/.config/hexchat/hexchat.conf` with a FIFO.
4. Restart the qube, so that `qubes-whonix-postinit.service` runs `replace-ips`.

| Arm | Root-owned file after boot | Service after boot | Log |
|---|---|---|---|
| master | rewritten to `default_ws = 10.137.0.27` (sha256 `724e74a8...` to `e9e1fbab...`) | boot didn't finish within 240 seconds; service stuck in `activating`, `replace-ips` still running after 6 minutes | `logs/boot-master.log` |
| fix reverted | rewritten, as on master (`e9e1fbab...`) | boot didn't finish within 240 seconds; the state query then hit a qrexec timeout | `logs/boot-revert.log` |
| PR branch | unchanged (`724e74a8...`); both home files logged as `failed to open for reading` | `active`/`exited`; `/etc/resolv.conf` still updated | `logs/boot-pr.log` |

Normal use on the PR branch is in `logs/boot-pr-normal-use.log`. The user's own `~/.xchat2/xchat.conf` started as `network_server = 10.152.152.10` and `dcc_ip = 10.152.152.11`. After boot it held `network_server = 10.138.18.33` and `dcc_ip = 10.137.0.27`, still owned by `user`. `/etc/resolv.conf` got `nameserver 10.138.18.33`, and the service ended `active`/`exited`.

Only the master and PR branch arms installed a `.deb`. The reverted arm reused the master install, because its `.deb` is the same file. The normal-use arm reused the PR branch install. Each log prints the installed `replace-ips` hash.

A first master attempt never reached the test: the qube's qrexec agent took longer than the default 120 seconds to start on this busy host. I raised the qube's `qrexec_timeout` to 900 seconds and ran it again. The failed attempt is not part of these results.

## Edge cases

The edge-case script runs the real `replace-ips` as root in a Debian 13 container, once per case, with a stub for QubesDB. The script is `scripts/edge-cases.sh`, and its output is in `logs/edge-cases.log`.

| Case | master | fix reverted | PR branch |
|---|---|---|---|
| regular user file is updated | pass | pass | pass |
| symlink to a root-owned file is not followed | fail | fail | pass |
| FIFO does not block the script | fail (killed after 10 s) | fail | pass |
| symlinked parent directory to a root-owned file is refused | fail | fail | pass |
| hard link to a root-owned file is refused | fail | fail | pass |
| another account's file through a symlinked directory is refused | fail | fail | pass |
| symlinked directory to the user's own file is still updated | pass | pass | pass |
| symlink to a root-owned non-UTF-8 file leaves it intact | fail | fail | pass |
| missing files are skipped and not created | pass | pass | pass |
| no descriptor left open after refusals and a success | n/a | n/a | pass |
| a refused write leaves the hard-linked root file intact | n/a | n/a | pass |

## Not covered

- IPv6 rewrites: the lab qube has only IPv4 addresses in QubesDB.
- CodeQL runs only in GitHub Actions.

Written with AI assistance: an AI model rewrote the patch, built the packages, ran every test here and wrote this page, and no step was checked by hand.

<!-- models: Whonix/qubes-whonix#11 -->
## Models used for each step of Whonix/qubes-whonix#11

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: found in the 9-12 Dec expansion passes; no lane or judge-queue record ties it to a session) |
| verification | earlier proof 6231894 (proofs/Whonix__qubes-whonix__11): Gemini 4 Carbon, lane L5b; this revision: Claude Opus 5.5 (anthropic/claude-opus-5-5), lane RESUBMIT-V3-Whonix-qubes-whonix: .deb builds, container edge cases, live Qubes OS 4.3.2 boot arms (master, revert, branch, normal use) |
| code | Claude Opus 5.5 (anthropic/claude-opus-5-5), lane RESUBMIT-V3-Whonix-qubes-whonix, every changed line written in this lane; replaces the earlier patch b392e8c9 written by Kimi K3.1 Pro |
| review | earlier review: unknown (judge JQ-L5b, no session record, per RESUBMIT-ATTRIB), council plan round 1, patch rounds 2-3: openai/gpt-6.3-astra, shape round on tree 6efcc31f: openai/gpt-6.3-astra (ship), body round 1 prose cut and reader: openai/gpt-6.3-astra (clean), body round 2 plan (after the pre-judge hold): openai/gpt-6.3-astra (3 blocking, all accepted), body round 3 prose cut and reader, body and title: openai/gpt-6.3-astra (clean) |
| text | PR body: Claude Opus 5.5 via prose_writer.py (WRITER-OUT text/body2-draft.md model=claude-opus-5-5), cuts by openai/gpt-6.3-astra in body round 3; placement of Fixes, the split proof-link sentence, the disclosure sentence, one reverted cut (T1 framing opener) and the proof link: Claude Opus 5.5 (this lane); commit message and proof README: Claude Opus 5.5 (this lane); earlier body: Gemini 4 Neon (original) and Gemini 4 Carbon / unknown (L5b edit) |
| kind judgement | Claude Opus 5.5, SEC-KIND-XFAM (14 Dec): keep [bug:low], same as issue #10 |
<!-- /models: Whonix/qubes-whonix#11 -->
