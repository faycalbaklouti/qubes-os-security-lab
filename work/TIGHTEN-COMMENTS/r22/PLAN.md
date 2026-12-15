# PLAN r22: our comment 7695928876 on reynir/qubes-mirage-ssh-agent#19

## Problem
reynir asked: "Could you provide a reference to documentation for this?" Our reply of 14 Dec 10:44 UTC gives the
reference in its fourth sentence, after a frame ("There's no doc page that spells it out, so ..."), and ends with the
bare disclosure line. reynir hasn't answered yet; the reply ends with a question to him.

## Options
A. Change the closing line only.
B. Reorder the first paragraph: the reference first with what it shows, then that no documentation page covers it,
   then since when, then what the handler receives. Keep the correction and the closing question.
C. B, and drop the correction paragraph, because he didn't ask for it.

## Trade-offs
C would leave "rejects all calls" uncorrected. That sentence is in the issue text, and reynir quoted it in his first
comment, so it can't be edited there; the correction has to stay in this reply. A leaves the answer behind a frame.

## What the maintainer would prefer, with evidence
- qubes-description-quality D5.4, which cites this very thread: the reference first, then one sentence.
- reynir's own comments here are one to three sentences.

## Choice
B. The closing question keeps its meaning and nearly its words; only "ocaml-ssh-agent's `ssh_agentc_message`" becomes
"`ssh_agentc_message` in ocaml-ssh-agent" (no possessive on a program name, W12).

## Claims, each with the place a reader can check it
| # | Sentence (short) | Where |
|---|---|---|
| 1 | qrexec-daemon.c appends `+` to the service name when a call has no argument, as if an empty one was passed | the linked lines at af10573: the comment at L1227-L1230 and `trailer` at L1231 (reference-code.md) |
| 2 | I found no documentation page that describes it | search of QubesOS/qubes-doc by the earlier judge: qrexec-internals.rst shows the old form, no page states the bare `+` |
| 3 | it came in for Qubes 4.1 with 8462c4c | commit "policy: fix dropped call argument" (19 Aug 2019); `git tag --contains` starts at R4.1.0-rc1 |
| 4 | the handler gets `QUBESRPC qubes.SshAgent+ <source>` | L1262-L1265: `"%s:QUBESRPC %s%s %s"`; mirage-qubes splits at the colon and passes the rest on |
| 5 | the check rejects every call from a qube, not every call; a raw qrexec-client call from dom0 can send the old form; #20 accepts both | #20 diff: `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"` |

## Model record for the last line
The code analysis and the posted comment: lane REYNIR-19-REPLY, Claude Opus 5.5 (65 assistant messages in its
transcript, no other model), judged by JQ-REYNIR-19 on Claude Opus 5.5. This text: Claude Fable 5.2.

## After round 1 (answers in RESPONSES-round-1.md)
Claim 2 ("no documentation page") was wrong and is withdrawn. The qrexec documentation covers it:
https://doc.qubes-os.org/projects/core-qrexec/en/latest/execution.html, built from doc/execution.rst (lines 163-165 at
af105736): "If no argument at all is provided, the search proceeds as if an empty argument is passed. This is only
possible for calls made by dom0, as VM => VM calls insert an empty argument if no argument is provided." The reply now
opens with that page. Claim 3 is narrowed to what the 8462c4c diff shows (the argument is passed on to the target
since 4.1). Claim 4 has the mirage-qubes step back. reference-code.md has the documentation lines and the diff.
