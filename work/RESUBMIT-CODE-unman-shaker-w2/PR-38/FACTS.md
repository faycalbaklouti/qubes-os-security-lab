# Facts for the text of unman/shaker#38 (code rewritten, 15 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (commit `7f0499438a511a6a5c321ee18df539be7c1357c7`, tree `3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7`), the proof pages and their logs, and the repository at `main` `963a9925`. The thread was read at 15:25 UTC: open, no comment, no review.

Each line is one fact with a suggested place: V visible, F fold, P proof page only, X drop. The letter in brackets is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference. Write the body again from these facts (D2.9). The old body describes the `</dev/null` version and opens with "This PR adds"; none of it carries over.

## Proof pages

- P2, internal only: `logs/live/` (Qubes OS 4.3.2) and `logs/container-shells-20261215.log` (shells with a byte counter). No public permalink for this revision.
- P1, 12 Dec, the same test with the earlier `</dev/null` version: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e962be50bee3cad66823695f76baa5c30553251/proofs/unman__shaker__git-qrexec-stdin/README.md. Its main-branch results and its diagnosis (what the logging pipeline read) still hold; its "fixed" results are for the earlier version.

P1 does not establish that the new version works. The 15 December results below are for the new version.

## The change as it is now

- Commit `7f049943` on `main` `963a992`, tree `3ba53389`, unsigned in the bundle (the judge signs). Its tree is the tree of `2020c198`, which the live and container runs tested; only the commit message is new (15 Dec 16:59 UTC).
- Diff against `main`: 1 file, `+1/-1`, line 5 of `git/git-qrexec`:

```diff
-( echo $GIT_EXT_SERVICE $2 $3; exec cat)| tee -a  /home/user/log > /home/user/log2 &
+echo $GIT_EXT_SERVICE $2 $3 | tee -a  /home/user/log > /home/user/log2 &
```

- Commit subject: "Sys-git - fix git hanging on clients where /bin/sh is bash". The PR title is that subject plus `[bug:mid]`. Commit message: `PR-38/commit-msg.txt`.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | On a client qube whose `/bin/sh` is bash, such as one based on a Fedora template, `git clone`, `git pull` and `git push` through sys-git often hang or fail. Debian clients, where `/bin/sh` is dash, work. | V [S] | P1, P2 |
| 2 | `git-qrexec` starts a background pipeline that writes the request line to `~/log` and `~/log2`. It copies the forwarding line, including its `exec cat`. Under bash that background `cat` reads part of the data git writes, and those bytes never reach `qrexec-client-vm`. Under dash a background job gets `/dev/null` as input, so its `cat` reads nothing. | V [C], two sentences at most | P1 (what `~/log2` held during a hung clone: git's `want` and `done` lines); P2 container check |
| 3 | The change drops the subshell and the `cat` from the logging line, so it writes only the request line. That is what the log has always held on Debian clients, and both files still get it. | V [W] | the diff; P2 log checks |
| 4 | Why not keep the `cat` and give it `/dev/null` (the earlier version of this PR): the `cat` would then read nothing in every shell, so it does no work. | F or drop [W] | round-1 council |
| 5 | Fedora completed 1 of 16 Git operations on main, 16 of 16 with the revision and 1 of 16 after reverting. Debian completed all 16 each time. | V [T] | P2 `test-*.log` |
| 6 | Not run: the `ask` confirmation dialog (the test policy used `allow`), a qube created by `git.create` under the name `sys-git` (the server had the same prefs under another name, and the client remotes used the format `add-remote` writes), Whonix or Fedora 43 client templates. | V [L] (one sentence) or F | P2 |
| 7 | unman/shaker#36 changes `git/qubes.Git`, the server side; the two PRs don't touch the same file. | F or one clause [R] | the diffs |
| 8 | The package built from `git.spec` installs this file with its shebang changed to `#!/usr/bin/sh` by rpmbuild; that is the file the run used. | P | P2 `rpm-payloads.txt` |
| 9 | No issue reported this; it showed up when the formula was used from a Fedora client. | X | |

## Verification

- Live, 15 December, bare metal Qubes OS 4.3.2, Xen 4.19.6, KSM off. Salt installed the packaged client on Fedora 44 (bash 5.3.9) and Debian 13 (dash). It installed the unchanged server on Debian 13. The installed client hashes match the three RPM payloads (`logs/live/apply-*.log` and `logs/rpm-payloads.txt`).
- Successes out of five large clones, five small clones, five pushes and one pull, respectively: Fedora main 1/0/0/0, revision 5/5/5/1, reverted 0/1/0/0. Debian 5/5/5/1 on all three. All five successful pushes per client on the revision have matching refs on the server. The revision left 16 request lines and no other lines in `~/log` on each client. `~/log2` held the last request. This does not test ordering on an immediate failure.
- Separate Fedora loop, 15-second limit per clone, with `git fsck`: 2 of 30 passed on main and 30 of 30 on the revision. No reverted loop. The 16-operation runs used a 20-second limit. `logs/live/cleanup.log` records zero test qubes and no test policy or Salt directory left.
- The clients used the remote format directly. They did not run `add-remote` or test the confirmation dialog. Package freshness against security-testing was not established by these logs.
- Containers, 15 Dec: the real file in three versions, with `wc -c` as `qrexec-client-vm`, 20 runs per shell and version, on Fedora 42, 43, 44 (bash 5.2.37, 5.3.0, 5.3.9) and Debian 13 (dash). This commit: every byte forwarded and only the request line in `~/log2` in 20 of 20 runs in every shell; `~/log` gets one line per run. Main and the reverted file under bash: 0 to 2 of 20, and `~/log` collects the input. (F)

## Trailer facts

- No `Fixes` line: no issue exists.
- Finding and 12 Dec run: unrecorded. Revision and live harness: Claude Opus 5.5. Recovery and result checks: openai/gpt-6.3-astra. Commit message revised by Claude Opus 5.5 on 15 Dec 16:59 UTC after Gemini 4 Neon's points in the stopped round 2 (`round-2-stopped/`); the tree did not change. Round 1: GPT 6.3 Astra and Gemini 4 Neon; Gemini 4 Carbon timed out. For subsequent rounds consult the actual council records.
