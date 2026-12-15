# PLAN: unman/shaker#38, keep or rewrite (author: Claude Opus 5.5, 15 Dec 2026)

Current choice: option B, commit `7f049943`, tree `3ba53389` (last section). The options below are the round-1 plan as it was reviewed.

## Problem

On a client qube whose `/bin/sh` is bash (every Fedora template), `git clone`, `git pull` and `git push` through sys-git usually hang or fail. `git/git-qrexec` starts a background logging pipeline, `( echo ...; exec cat) | tee -a ~/log > ~/log2 &`, and under bash its `cat` reads part of git's stdin, so those bytes never reach `qrexec-client-vm`. dash gives the background job `/dev/null` as stdin (POSIX, job control off), so Debian clients work.

Owner of the state: `git/git-qrexec`, the client end of the `qubes.Git` connection; only the stdin of its first (logging) line is wrong. Places this patch changes: that one line. The server script `git/qubes.Git` (our PR #36, another lane) is not touched, and the two PRs don't conflict.

## Options for the code

A. Keep the PR: give the logging pipeline `</dev/null` (1 line, +1/-1). bash then does what dash and POSIX already do; the log keeps its current content (one request line per call, as Debian clients log today).
B. Drop `; exec cat` and the subshell from the logging line (`echo ... | tee -a ~/log > ~/log2 &`). Same result, also one line, but it rewrites more of the maintainer's line.
C. Delete the logging line. This removes the maintainer's debug log (`~/log`, `~/log2`): a behaviour change beyond the bug.

Preference: A. Evidence: unman keeps debug logging in this formula (`git/qubes.Git` starts with `exec 2>/tmp/log2`, from his commits 9217adf and f67aea1), so C goes against his code. A changes one token of his line and keeps his log format. No maintainer comment on the PR (none at all, 15 Dec) asks for B.

Re-derived from main `963a992` in this lane with the edit tool: tree `2e22e0cf2833949368fe8aa8bd9f818cfb613dbe`, identical to the PR head `abb38d44`.

## Options for the commit message

1. Keep commit `abb38d44` ("git: keep git-qrexec's logging line off git's stdin") and push nothing.
2. Same tree, message in the repository's subject style, one force-push:

```
Sys-git - keep git-qrexec's logging line off git's stdin

git-qrexec logs each request with a background pipeline that also
runs cat. With job control off, POSIX gives a background command
/dev/null as stdin. dash does that, but bash doesn't for this
pipeline. So under bash the logging cat reads part of git's data,
and qrexec-client-vm never gets it. Clone, pull and push then hang
or fail on any client whose /bin/sh is bash, which includes every
Fedora template.

Give the logging pipeline /dev/null as stdin, as dash already does.
The log still gets the request line on every shell.
```

Trade-off: the repository's log never uses a `component:` prefix. unman writes `<Component> - <summary>` (e.g. "Sys-git - allow fine grained access controls in policy file", f67aea1), so option 1 leaves a subject that doesn't match his history if he merges it as is. Option 2 costs one force-push on a PR that has no review or comment yet, so no review is invalidated. `style-check --kind commit-msg --repo unman/shaker`: current message 2 warnings (S6, set off by the quoted shell code), proposed message 0 warnings.

Preference: 2. The PR title then becomes the new subject plus `[bug:mid]` (D2.1), in the same body and title edit that the prose step makes from FACTS.md.

## Tests and proof

The repository has no CI and no unit tests: Salt formulas packaged by spec files (`git.spec` copies `git/` to `/srv/salt/git`). So the checks are:
- live, 12 Dec, Qubes OS 4.3.2 bare metal, on this exact tree: `git.install` and `git.install_client` applied with `qubesctl`. On main, the Fedora 44 client cloned 2 of 30 times and pushed 0 of 5; with the PR it cloned 30 of 30 and pushed 5 of 5. Debian 13 clients worked on both (proof folder `proofs/unman__shaker__git-qrexec-stdin`);
- this lane, 15 Dec, containers, the real `git-qrexec` file with `wc -c` as `qrexec-client-vm`, 20 runs each. Under bash (Fedora 42, 43, 44 `/bin/sh`, and Debian's bash), main got every byte in 0-2 runs, the PR in 20 of 20 and the reverted file in 0-3. Under dash, all three arms got 20 of 20;
- `sh -n` and `bash -n` on the script.

Must keep working: Debian (dash) clients, `~/log` with one request line per call, the remote format `add-remote` writes, and the server side (unchanged).

Diff size: `1 file changed, 1 insertion(+), 1 deletion(-)` before and after.

## Decision after round 1 (15 Dec 2026)

Code: option B (commit 2020c198, tree 3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7): the logging line becomes `echo $GIT_EXT_SERVICE $2 $3 | tee -a  /home/user/log > /home/user/log2 &`, a removal of the subshell and `exec cat` only. The trailing `&` stays (beyond the bug). Commit message: option 2, reworded:

```
Sys-git - fix git hanging on clients where /bin/sh is bash

Clone, pull and push through sys-git often hang or fail on clients
whose /bin/sh is bash, such as Fedora templates. git-qrexec logs
each request in a background pipeline that also runs cat. Under
bash, that cat reads part of the data from git, and
qrexec-client-vm never gets it. dash gives the background job
/dev/null as input, so Debian clients work.

The log only needs the request line, so drop cat from the logging
pipeline. Both log files still get the request line.
```

Evidence for B: shell syntax checks; the container check on Fedora 42, 43, 44 and Debian 13 with both logs verified (20 of 20 runs forwarded every byte and left only the request line in every shell); the RPM payload; the live run on Qubes OS 4.3.2 (bare metal) is queued. Answers to every point: COUNCIL round-1/RESPONSES.md.

## Decision after the stopped round 2 (15 Dec 2026, 17:05 UTC)

Round 2 started at 15:23 UTC, before the live run. It was stopped at 16:43 UTC, before its GPT 6.3 Astra critic ran, and restarted on the current evidence. Gemini 4 Neon's critique from the stopped run is answered in `round-2-stopped/RESPONSES.md`.

Code: unchanged, option B, tree `3ba53389`. Live, Qubes OS 4.3.2 on bare metal, built package installed by Salt: Fedora 44 clients completed 1 of 16 git operations on main, 16 of 16 with this tree and 1 of 16 reverted; Debian 13 clients completed 16 of 16 in all three (`logs/live/`). Shell syntax checks: `logs/verification.txt`.

Commit message: reworded (commit `7f049943`, same tree), as `commit-msg.txt`:

```
Sys-git - fix git hanging on clients where /bin/sh is bash

Clone, pull and push through sys-git often hang or fail in client
qubes whose /bin/sh is bash, such as those based on Fedora templates.
git-qrexec logs each request in a background pipeline that also runs
cat. Under bash, that cat reads part of the data from git, and
qrexec-client-vm never gets it.

Under dash, Debian's /bin/sh, a background job reads from /dev/null,
so the logging cat gets nothing and the log files hold only request
lines. Drop cat from that pipeline, so bash clients log the same way
and all of git's data goes to qrexec-client-vm.
```

`style-check --kind commit-msg` and `--kind shape`: 0 failures, 0 warnings (`logs/style-*.txt`). `git diff --shortstat 963a992`: `1 file changed, 1 insertion(+), 1 deletion(-)`, unchanged.
