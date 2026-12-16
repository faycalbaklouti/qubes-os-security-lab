# PLAN: reynir/qubes-mirage-ssh-agent#19 (issue-edit, [bug:mid])

## Problem
On Qubes 4.1 and later the agent refuses every call from a qube: qrexec sends `QUBESRPC qubes.SshAgent+ <source>`, which fails the `"QUBESRPC qubes.SshAgent "` prefix check, so `ssh-add` fails with "communication with agent failed". Also, the agent buffers whatever length a message header announces (a 40 MiB header ran it out of memory and lost the loaded keys), and a command shorter than the prefix raises `Invalid_argument` from `String.sub`.

## Thread state (read first)
reynir, 14 Dec 08:20, quoted item 1 and asked for a documentation reference; 08:33 quoted item 2, agreed the limit makes sense, and said it likely belongs in ocaml-ssh-agent. Our reply (14 Dec 10:44, edited 15 Dec) gave the qrexec doc and code references, corrected item 1's scope (every call from a qube, not every call; dom0 `qrexec-client` calls can still arrive without `+`), and asked whether to move the length check into ocaml-ssh-agent. No answer yet; not disputed. Our PR #20 ("Fixes #19") is open and carries the explanation and the bare-metal test table.

Sentences reynir quoted, kept word for word including the list markers:
"1. Qubes 4.1+ passes `qubes.SshAgent+ <source>`, which fails the hardcoded `"qubes.SshAgent "` prefix check and rejects all calls."
"2. Incoming SSH-agent frame lengths are not bounded (allowing up to 2 GiB allocations)."

## What is wrong in the current body
Item 3 says "shorter than 24 bytes", which needs the reader to count the prefix. The patch link is a short-sha tracker diff that #20 now supersedes, and the only evidence is the early OCaml shim harness, while the bare-metal run in #20 is stronger.

## Options
A. Leave the body alone: two of three items are quoted and the thread is live. But the body then points to an obsolete diff and a harness result instead of #20.
B. Short pointer (maintainers' steer, 12 Dec: when our PR carries the fix, the issue stays short): one lead sentence with the user-visible symptom (`ssh-add` fails on Qubes 4.1+), the three items with 1 and 2 verbatim and 3 rewritten with the `user:id` example, "#20 fixes all three", one fold with the decisive bare-metal lines (master vs #20 for `ssh-add`, the 40 MiB header, `user:id`), and the proof link.
C. Also restate the open question about ocaml-ssh-agent. It's in our comment already; repeating it adds noise. No.

## Title
Current: "Hardcoded "qubes.SshAgent " match rejects Qubes 4.1+ calls, plus unbounded frame length and short-command crash [bug:mid]". It leads with the cause. Proposed: "Agent refuses calls from qubes on Qubes 4.1+, and a large or short message crashes it [bug:mid]". The title change is visible on a live thread, so let the critic weigh keeping it.

## Maintainers' preference (evidence)
Issues reynir answered are short (#16: two sentences and the error; #15: a short paragraph and a terminal block). reynir asks precise questions and wants references (his 08:20 comment). So B, compact.

## Decision (to confirm after round 1)
B. Proof: tracker `proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md`.

## Decision after round 1
B, revised as in round-1/RESPONSES.md (/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-qubes-mirage-ssh-agent-19/round-1/RESPONSES.md).
Precedent, not reynir's stated preference: https://github.com/reynir/qubes-mirage-ssh-agent/issues/16 and https://github.com/reynir/qubes-mirage-ssh-agent/issues/15 (short symptom plus terminal output).
