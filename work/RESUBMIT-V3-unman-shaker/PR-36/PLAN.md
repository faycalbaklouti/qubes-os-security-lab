# Plan: unman/shaker#36, keep or rewrite (Claude Opus 5.5, 16 Dec 2026)

Problem: the sys-git README promises that a `qubes.Git +REPO` rule limits a qube to one repository, but `qubes.Git`
serves the name the client writes on stdin and never reads `QREXEC_SERVICE_ARGUMENT`. The PR adds one comparison in
`git/qubes.Git` (commit 45a0870, tree bf2de574).

## Options

A. Keep the commit; write only the body again. For: the code is the smallest fix in the file that owns the state, in
   the file's own `|| exit 1` style; no push, no new review for the maintainer; the proof page ran this exact tree.
   Against: the subject uses `git:` where unman writes `Sys-git - ...`.
B. Same tree, new subject `Sys-git - serve only the repository named in the qrexec call`. For: unman's subject form.
   Against: a force-push with nothing to review; the proof page names 45a0870 as the tested head.
C. Serve the argument instead of comparing (`repo=$QREXEC_SERVICE_ARGUMENT`). Also one line, but on a mismatch it
   serves a repository the client didn't ask for, and the `Params:` log line names the wrong one.

## What the maintainer would prefer (evidence)

- unman's f67aea1 (2022-11-16, "Sys-git - allow fine grained access controls in policy file") added `qubes.Git+$3` to
  `git-qrexec` and the README's per-repository rules and left `qubes.Git` unchanged: A makes the service do what that
  commit documents.
- unman merged the one contributor PR he took, #21, with the contributor's own subject ("Update git.spec", merge
  49ae740): the subject form is not a reason to rework (against B).
- The repository has no tests, CI, CONTRIBUTING or AI policy; nobody has commented on #36.

## Text

Reader first: the security grounds (a compromised client allowed one repository reaches the others; what it
controls; what was shown on Qubes OS 4.3.2). Visible: the cause, the change, the one behaviour change (calls without
an argument are refused) and the upgrade note. Bold testing fold: five sentences and the proof link. Plain fold: the
decisive clone and push lines. Proof page: hashes, host details, all logs and the model per step. Placement of
every fact: FACTS.md (V/T/F/P/X).

## Choice

A. No new plan round: the brief's path for kept code is the shape round on the final tree, which ran on 16 Dec
(`COUNCIL/RESUBMIT-V3-unman-shaker-PR-36/round-1`, GPT 6.3 Astra, ship). The same choice went through a plan round on
15 Dec (`COUNCIL/RESUBMIT-CODE-unman-shaker-36/round-1`, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 all chose
keep; every point answered there). Details: DECISION.md.
