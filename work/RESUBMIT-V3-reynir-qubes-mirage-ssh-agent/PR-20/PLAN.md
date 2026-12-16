# PLAN: reynir/qubes-mirage-ssh-agent#20 revision (code and text)

## Problem

On Qubes 4.1 and later, qrexec gives the agent the command `QUBESRPC qubes.SshAgent+ <source>`, which fails the
`"QUBESRPC qubes.SshAgent "` prefix check, so every call from a qube gets `Wrong prefix` and `ssh-add` reports
`communication with agent failed`. The PR also carried a length limit for agent messages, and it now conflicts with
master after #18.

## Code options

A. Rebase the current commit as is (prefix fix + 4-line length wrapper in unikernel.ml).
   For: nothing lost while ocaml-ssh-agent has no limit. Against: reynir said on #19 the limit "likely belongs to
   ocaml-ssh-agent"; two problems in one PR; the wrapper re-reads the header the library parser already reads.
B. Rebase with the prefix fix only (+2/-3): `prefix` without the trailing space, `String.starts_with ~prefix command`
   instead of `String.sub` + `<>`. The limit goes to ocaml-ssh-agent's `ssh_agentc_message`, separately.
   For: the maintainer's stated place for the limit; one problem; smallest diff; `starts_with` also removes the
   `Invalid_argument` on a command shorter than the prefix without code of its own. Against: the length point of #19
   stays open until ocaml-ssh-agent gets the check.
C. Parse the command properly (split service name, `+argument`, source) and match `qubes.SshAgent` exactly.
   For: rejects `qubes.SshAgentFoo`. Against: more code; qrexec policy already decides which service reaches this
   qube, and the repository's only handler serves one service.

Maintainers' preference: reynir suggested checking the length in ocaml-ssh-agent
(https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7692450422, "As you mention in the PR that
likely belongs to ocaml-ssh-agent"), which drops A. Between B and C there is no maintainer statement; B is my choice
for size, in line with the repository's small single-purpose commits (`git log`: "Update ssh-agent constraint",
"Only add key if doesn't already exist").

## Text options

1. Keep the current long body (before/after table, two full trace folds): 338 visible words. Against: the
   repository's merged bodies are one line to three sentences (#13 "Fixes #11", #17, #18), and the rules want the
   testing in one bold fold of three to five sentences with decisive lines only.
2. Short body: two or three visible sentences (what breaks for whom, the cause, the change), one sentence that the
   length limit is not in this PR and belongs in ocaml-ssh-agent; the bold Testing and verification fold with three
   to five sentences and the decisive before/after lines (`ssh-add` result and the `Wrong prefix` console line);
   the proof link; `Related to #19` (not `Fixes`, because point 2 of #19 stays open); the disclosure sentence.
3. Body as one line plus the proof link. Against: reynir asked for a reference on #19, so the format source (qrexec
   commit 8462c4cb) should be one click away, and the dropped limit needs one sentence.

Choice: 2, written by prose_writer.py from FACTS.md, the final diff and the three examples.

Title: the commit subject plus the tag, `Accept the Qubes 4.1+ service name [bug:mid]`.

## Decision (after round 1)

Code B, unchanged (tree fb398ded). Text option 2 with the bold Testing and verification fold followed by one plain
fold per run (master, this branch) with decisive lines only; title as above. The critic's request for a delimiter
check (reject `qubes.SshAgentFoo`) is rejected with its reason in round-1/RESPONSES.md, and the body states the
behaviour in one clause so reynir can decide. Next: shape round on the exact tree, then the body.

## Not in this PR

The ocaml-ssh-agent length check (a separate item; non-security, so it is the orchestrator's call). No reply
comment: nobody asked for this change; the body says the limit is gone.

