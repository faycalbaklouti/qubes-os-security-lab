# unman/shaker#36: decision

**Keep the code and the commit.** Commit 45a08709459b30a9d7b90869b3eef21c7cba59ee stays as posted (signed, on `main`
963a992539822518245dfb40533f909e33cac51e, tree bf2de5749eca4d585f9f6fac39f383ead6e1a239). Nothing is pushed and the
title stays. Only the PR body is written again, by `prose_writer.py` from FACTS.md. Queue kind: `pr-keep`.

Decided by Claude Opus 5.5 as code author on 16 Dec 2026 (the writer gate's model while Fable 5.2 access is
constrained). The earlier rework of 15 Dec (`RESUBMIT-CODE-unman-shaker`) came to the same decision; I checked each of
its reasons against the tree again instead of copying them.

## The problem

The sys-git README says a `qubes.Git +REPO QUBE ...` rule limits a qube to one repository. The client `git-qrexec`
puts the repository name in the qrexec call (`qubes.Git+REPO`), which dom0 policy checks and the `ask` prompt shows,
and also writes it on stdin. `qubes.Git` serves the name from stdin and never reads `QREXEC_SERVICE_ARGUMENT`. So a
compromised client allowed one repository can name another one on stdin, read it and push into it.

## Why the code stays

1. Owner. `git/qubes.Git` is the only place that turns a request into a repository path. It runs in sys-git, where
   the client's stdin is untrusted input and `QREXEC_SERVICE_ARGUMENT` is the name dom0 policy allowed. The check
   sits there, after the two format checks and before `path=`.
2. Reuse. The file refuses bad input with `... || exit 1` and no message (two format checks). The new line uses the
   same idiom. No shaker file reads `QREXEC_SERVICE_ARGUMENT` on `main`, so there is no helper to call.
3. Siblings. Nothing else serves repositories. `git/git-qrexec` already sends the same name in the call and on stdin,
   and `add-remote` writes that remote, so neither changes.
4. One place per idea (C3.7). `QREXEC_SERVICE_ARGUMENT`: 0 places on base, 1 on head. `|| exit 1` in `qubes.Git`: 2 on
   base, 3 on head; the third compares with the argument instead of checking a format, so it is a different check.
5. Size (C3.1). `1 file changed, 3 insertions(+)`: one code line and a two-line comment that says why. There is no
   smaller correct change. Serving the argument instead of comparing (also one line) would, on a mismatch, serve a
   repository the client didn't ask for, and the `Params:` log line would name the wrong one.
6. Behaviour beyond the fix (C3.3). A `qubes.Git` call without an argument is now refused, because the argument is
   unset and can't equal a valid name. The shipped `git-qrexec` has sent an argument since unman's f67aea1
   ("Sys-git - allow fine grained access controls in policy file", Nov 2022), so only a client older than that is
   affected; the text names this in one clause.
7. The design is unman's. f67aea1 added `qubes.Git+$3` to `git-qrexec` and the README's per-repository rules ("These
   rules will allow QUBE to access the REPO repository on sys-git, but no other.") and left `qubes.Git` unchanged.
   The check makes the service do what that commit documents.
8. The comment is accurate, including "(and the confirmation prompt)": qrexec's `ask` dialog shows the service with
   its argument (qubes-core-qrexec `qrexec/tools/qrexec_policy_agent.py` line 492,
   `escape_and_format_rpc_text(service, argument)`, lab clone at 71d1121, checked 16 Dec), and qrexec sets
   `QREXEC_SERVICE_ARGUMENT` only for a call that has one (`libqrexec/exec.c` line 155). The 15 Dec lane wrote its
   own version from `main` before comparing and got the same line in the same place, with a one-line comment; that
   difference isn't worth a force-push.

## Why the commit message stays

The subject "git: serve only the repository named in the qrexec call" uses a `component:` prefix, and unman's log
uses `<Component> - <summary>` (209 of 318 subjects; none uses `component:`), so by C5.1 I would write
"Sys-git - ..." today. I keep the posted commit anyway:

- unman merged the one contributor PR he took with its own subject ("Update git.spec", merge 49ae740), so the form
  is not a reason to reject or rework a PR here;
- the checker passes the message with 0 failures and 0 warnings (`logs/style-commit-msg.txt`);
- the published proof page names commit `45a0870` as the tested PR head. A force-push only for the subject would
  leave that page naming a commit that's no longer on the PR, and give the maintainer a timeline event with nothing
  to review.

## Tests in their own commits

Nothing to split: the PR has one commit and no test, and the repository has no test framework or CI. The checks
that exist were run again on 16 Dec on `main` and on the PR head (`logs/checks.txt`): `sh -n` and `dash -n` pass;
`shellcheck -s sh` reports the same two notes on both (SC2162 at `read`, SC2086 at `exec $service $path`) and
nothing for the new line.

## Proof

No new end-to-end run: the tree is unchanged. The proof page of 15 Dec (P2, tracker commit c0f8d995) ran this
exact tree: its installed `/etc/qubes-rpc/qubes.Git` has SHA-256 `b9dc3002...`, the hash of `git/qubes.Git` at
45a0870 (`c00fa0b9...` for `main` and for the revert). It covers the per-repository rule on the formula's
debian-13-xfce template with the formula's states (three arms), the default `ask` rule with the real dom0 prompt on
bare metal (three arms), and normal use. Its model list stops at 15 Dec, so `proof-for-publish/` holds the same page
with the model list brought up to date (README only; logs, scripts and screenshots unchanged).

## Our other PR on this code

Our unman/shaker#38 (another lane) changes only the logging line of `git/git-qrexec`; the call still writes
`$GIT_EXT_SERVICE $2 $3` on stdin and calls `qubes.Git+$3`, so the name on stdin and the argument stay equal. The
check in #36 holds with or without #38, in either merge order (#38's diff in the GitHub snapshot, read 16 Dec).

## Size

`git diff --shortstat 963a992`: `1 file changed, 3 insertions(+)` before and after (same commit).
