# unman/shaker#36: decision

**Keep the code.** Commit 45a08709459b30a9d7b90869b3eef21c7cba59ee stays as posted, signed, on `main`
963a992539822518245dfb40533f909e33cac51e, tree bf2de5749eca4d585f9f6fac39f383ead6e1a239. Nothing is pushed. Only the PR
body is written again, by the prose step, from FACTS.md.

Decided by Claude Opus 5.5 as code author on 15 Dec 2026. The lane was configured for Claude Fable 5.2; the writer
gate ran it on Opus 5.5 while Fable 5.2 access is constrained.

## What the PR is for

The sys-git README tells users that a `qubes.Git +REPO` policy rule limits a qube to one repository. `qubes.Git` takes
the repository name from the client's stdin and never reads the argument that dom0 policy checked, so a qube allowed
one repository reads and overwrites others. The fix makes the service refuse a request whose stdin name differs from
`QREXEC_SERVICE_ARGUMENT`.

## Why the code stays

1. Owner. `git/qubes.Git` is the only place that turns a request into a repository path, and it runs in sys-git,
   where the client's stdin is untrusted input. `QREXEC_SERVICE_ARGUMENT` is the name dom0 policy checked. The check
   sits there, after the two format checks and before `path=`.
2. What it reuses. The file's own refusal idiom, `... || exit 1` without a message, used by the two format checks.
   No other shaker file reads `QREXEC_SERVICE_ARGUMENT` at 963a992, so there is no helper to call.
3. Siblings. No other service serves repositories. The client `git/git-qrexec` already puts the same name in the
   call (`qubes.Git+$3`) and on stdin, so neither it nor `add-remote` changes.
4. Size. 1 file changed, 3 insertions: one code line and a two-line comment that says why. There is no smaller
   correct change. Serving the argument instead of comparing (one line too) would hand out a repository the client
   didn't ask for and make the `Params:` log line name the wrong one.
5. One place per idea. `QREXEC_SERVICE_ARGUMENT`: 0 places on base, 1 on head. `|| exit 1`: 2 on base, 3 on head; the
   new one checks equality with the argument, not format.
6. My own version. Before comparing, I wrote the fix again from the owner note in a clean worktree at 963a992. It is
   the same line in the same place. Only the comment differs: one line instead of two. The posted comment is
   accurate, including "(and the confirmation prompt)": qrexec's dialog shows the service with its argument
   (qubes-core-qrexec `qrexec/tools/qrexec_policy_agent.py` lines 491-493). A force-push for comment wording would cost
   the maintainer a review and change nothing.
7. The design is unman's. His f67aea1 ("Sys-git - allow fine grained access controls in policy file", 2022) added
   the argument to `git-qrexec` and the README's per-repository rules, and left `qubes.Git` unchanged. The check makes
   the service do what that commit documents.
8. Commit message and subject stay. The checker passes it with no warning. unman merged tlaurion's PR #21 with its
   own subject (merge 49ae740), so the subject form is no reason to force-push.

## Why keeping is consistent with the 14 Dec rules on who writes code

The attribution record (`RESUBMIT-ATTRIB/attribution.json`, entry unman/shaker#36) says the commit was written by a
session it doesn't name; it first appears in lane L3b-community-misc at 07:37 UTC on 12 Dec. No record names Gemini.
The commit was posted on 12 Dec. Its code line is the one I wrote independently from `main`, and I keep it as my
own decision after reading every line of the file. Keeping it also keeps the published proof's file hashes valid. The
model line in the text says the patch's writer isn't recorded (FACTS.md).

## What I checked on this tree

- `sh -n`, `dash -n`; `shellcheck -s sh`: the same two infos on `main` and on the PR head (SC2162 at `read`, SC2086
  at `exec $service $path`), nothing for the new line.
- Script level under dash (`e2e/dash-unit.txt`): with `main`, the stdin name is served whether the argument matches,
  differs, is unset or is empty; with the PR only the matching case is served, and the other three exit 1.
- Live on Qubes OS 4.3.2 with the formula's own template: sys-git role and client on debian-13-xfce (`/bin/sh` dash),
  `git.install` and `git.install_client` applied with `qubesctl` from `main`, from the PR head and from the PR
  reverted. The PR head refuses the reproducer, the clone of `secret` and the force-push through a `public` grant, and
  a call with no argument. `main` and the revert allow all of them. Normal clone, commit, push and pull of `public`,
  the policy refusal of `qubes.Git+secret`, and the README's any-repository rule work on all three. Details:
  FACTS.md and the proof folder.
- Live on bare-metal Qubes OS 4.3.2 under the formula's default rule (`qubes.Git * ... ask`), with the real dom0
  prompt allowed as a user would: the prompt read `qubes.Git+public`, and allowing it served `secret` on `main` and
  with the revert, and nothing with the PR (proof table B).
- `style-check --kind shape`: 0 failures, 0 warnings, tree bf2de57. `--kind commit-msg --repo unman/shaker`:
  0 failures, 0 warnings.

## Council and shape review

Council RESUBMIT-CODE-unman-shaker-36. Round 1 (plan): GPT 6.3 Astra, Gemini 4 Neon, and the slot configured for
Fable 5.2 (it ran on Claude Opus 5.5). All three chose to keep the code, and all three blocked on the proof's scope
and the review and disclosure steps. Every point is answered in round-1/RESPONSES.md; the Debian run above is the
answer to the proof points. Round 2 (`--kind shape` on tree bf2de57): RESULT clean, 0 blocking points, `ship` from
GPT 6.3 Astra and Gemini 4 Neon (two families other than the author's) and from the Fable slot, which ran on Claude
Fable 5.1 and Claude Opus 5.5 (the author's family, an extra read only). The non-blocking notes (a one-line comment,
the no-argument case in the text, the subject prefix) are answered in round-2/RESPONSES.md; none changes the code.
The tree hash is in round-2/TREE.txt.

## Size

`git diff --shortstat` against `main`: posted head `1 file changed, 3 insertions(+)`; kept, so the same.
