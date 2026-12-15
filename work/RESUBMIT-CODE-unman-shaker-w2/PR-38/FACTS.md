# Facts for the text of unman/shaker#38 (code rewritten, 15 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (commit `2020c19892fa49b936ca4208a515b368ac9d416f`, tree `3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7`), the proof pages and their logs, and the repository at `main` `963a9925`. The thread was read at 15:25 UTC: open, no comment, no review.

Each line is one fact with a suggested place: V visible, F fold, P proof page only, X drop. The letter in brackets is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference. Write the body again from these facts (D2.9). The old body describes the `</dev/null` version and opens with "This PR adds"; none of it carries over.

## Proof pages

- P2, new: PROOF_URL (the publisher replaces this with the permalink of `proofs/unman__shaker__git-qrexec-log-line/README.md`). The live run of this tree on Qubes OS 4.3.2, and the container check of the real file under bash and dash.
- P1, 12 Dec, the same test with the earlier `</dev/null` version: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e962be50bee3cad66823695f76baa5c30553251/proofs/unman__shaker__git-qrexec-stdin/README.md. Its main-branch results and its diagnosis (what the logging pipeline read) still hold; its "fixed" results are for the earlier version.

Use P2 as the one proof link in the visible text.

## The change as it is now

- Commit `2020c198` on `main` `963a992`, tree `3ba53389`, unsigned in the bundle (the judge signs).
- Diff against `main`: 1 file, `+1/-1`, line 5 of `git/git-qrexec`:

```diff
-( echo $GIT_EXT_SERVICE $2 $3; exec cat)| tee -a  /home/user/log > /home/user/log2 &
+echo $GIT_EXT_SERVICE $2 $3 | tee -a  /home/user/log > /home/user/log2 &
```

- Commit subject: "Sys-git - fix git hanging on clients where /bin/sh is bash". The PR title is that subject plus `[bug:mid]`. Commit message: `PR-38/commit-msg.txt`.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | On a client qube whose `/bin/sh` is bash, such as every Fedora template, `git clone`, `git pull` and `git push` through sys-git often hang or fail. Debian clients, where `/bin/sh` is dash, work. | V [S] | P1, P2 |
| 2 | `git-qrexec` starts a background pipeline that writes the request line to `~/log` and `~/log2`. It copies the forwarding line, including its `exec cat`. Under bash that background `cat` reads part of the data git writes, and those bytes never reach `qrexec-client-vm`. Under dash a background job gets `/dev/null` as input, so its `cat` reads nothing. | V [C], two sentences at most | P1 (what `~/log2` held during a hung clone: git's `want` and `done` lines); P2 container check |
| 3 | The change drops the subshell and the `cat` from the logging line, so it writes only the request line. That is what the log has always held on Debian clients, and both files still get it. | V [W] | the diff; P2 log checks |
| 4 | Why not keep the `cat` and give it `/dev/null` (the earlier version of this PR): the `cat` would then read nothing in every shell, so it does no work. | F or drop [W] | round-1 council |
| 5 | LIVE RESULT, filled in after the run (see "Verification"). | V [T] | P2 |
| 6 | Not run: the `ask` confirmation dialog (the test policy used `allow`), a qube created by `git.create` under the name `sys-git` (the server had the same prefs under another name, and the client remotes used the format `add-remote` writes), Whonix or Fedora 43 client templates. | V [L] (one sentence) or F | P2 |
| 7 | unman/shaker#36 changes `git/qubes.Git`, the server side; the two PRs don't touch the same file. | F or one clause [R] | the diffs |
| 8 | The package built from `git.spec` installs this file with its shebang changed to `#!/usr/bin/sh` by rpmbuild; that is the file the run used. | P | P2 `rpm-payloads.txt` |
| 9 | No issue reported this; it showed up when the formula was used from a Fedora client. | X | |

## Verification (fill in from the live run)

- Live, Qubes OS 4.3.2: TO FILL (host, the three arms main, this commit, this commit reverted; Fedora 44 client with bash 5.3.9 and Debian 13 client with dash; 5 clones of a 9.7 MB repo, 5 of a one-file repo, 5 pushes of 4 MB, the README pull flow, 30 clones of the big repo for main and this commit; both log files checked).
- Containers, 15 Dec: the real file in three versions, with `wc -c` as `qrexec-client-vm`, 20 runs per shell and version, on Fedora 42, 43, 44 (bash 5.2.37, 5.3.0, 5.3.9) and Debian 13 (dash). This commit: every byte forwarded and only the request line in `~/log2` in 20 of 20 runs in every shell; `~/log` gets one line per run. Main and the reverted file under bash: 0 to 2 of 20, and `~/log` collects the input. (F)

## Trailer facts

- No `Fixes` line: no issue exists.
- Models (from the records; the judge writes the line): finding: not recorded; verification: the 12 Dec runs by a session the records don't name (lane SG), this lane's runs of 15 Dec by Claude Opus 5.5, and the reviews of tracker advisory 56 by Claude Fable 5.2 and Gemini 4 Carbon (RESUBMIT-ATTRIB); patch: Claude Opus 5.5 (this lane, 15 Dec; it replaces commit abb38d44 by a session the records don't name); review: GPT 6.3 Astra and Gemini 4 Neon (council rounds 1 to 3; Gemini 4 Carbon timed out in round 1); text: the prose step.
