# REYNIR-19-reply: done (judge JQ-REYNIR-19, 14 Dec 2026)

Posted 2026-12-14T10:44:08Z (GitHub time): https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7695928876
Comment id 7695928876, author faycalbaklouti. Logged in ACTIONS.md (its line says 10:41 UTC because this machine's clock
runs about 3 min behind GitHub's; GitHub minus local = 195 s, measured after posting).

## Final text (as posted; the API fetch-back is identical)

There's no doc page that spells it out, so the reference is the qrexec code. Since Qubes 4.1, a call without an argument is handled as a call with an empty one. qrexec appends `+` to the service name, so the target gets `user:QUBESRPC qubes.SshAgent+ <source>`. Today that's in [qrexec-daemon.c](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/daemon/qrexec-daemon.c#L1227-L1266), and it came in for 4.1 with [QubesOS/qubes-core-qrexec@8462c4c](https://github.com/QubesOS/qubes-core-qrexec/commit/8462c4cb3cadd8bc39d601001f177758200b24e7). mirage-qubes hands the `QUBESRPC ...` part to the handler unchanged.

One correction to the issue: the check rejects every call from a qube, not every call. A raw `qrexec-client` call from dom0 can still use the old form, which is why the PR accepts both.

Should I move the length check into ocaml-ssh-agent's `ssh_agentc_message` and drop it from #20, or keep it in #20?

Written with AI assistance.

## What I changed from the lane draft (REYNIR-19-REPLY/reply.md) and why

1. Last paragraph. The draft promised: "I'll send the length check to ocaml-ssh-agent's `ssh_agentc_message` instead, and
   rebase #20 on master without it, so #20 only carries the prefix fix." reynir did not ask for that move (see below), and
   under the 14 Dec stop on new non-security submissions a new ocaml-ssh-agent PR needs a maintainer's request. So the
   paragraph is now one question that promises nothing new: "Should I move the length check into ocaml-ssh-agent's
   `ssh_agentc_message` and drop it from #20, or keep it in #20?" The rebase sentence went with it: the rebase is a #20
   matter, already promised in the #20 body ("If you merge #18 first, I'll rebase this on it"), and what it carries now
   depends on his answer.
2. "One correction to the issue: it rejects every call from a qube" became "the check rejects every call from a qube".
   Right after "the issue", "it" could be read as the issue. Same correction, same meaning.

Everything else is the lane's text, unchanged (first paragraph, links, the dom0 sentence, the AI line).

## Did reynir ask for the ocaml-ssh-agent move?

No. His 08:33 UTC comment (issuecomment-7692450422) says bounding the frame length "makes sense to do" and "As you mention
in the PR that likely belongs to ocaml-ssh-agent." That agrees with the offer in our 13 Dec #20 comment
(issuecomment-7674977406, "I can send it there instead"), but it is an opinion about where the code belongs, not a request
for us to send a PR there. He may also prefer to add it himself (he maintains ocaml-ssh-agent). The reply asks him.

## Checks

- Accuracy, spot-checked against upstream at the cited commits: qrexec-daemon.c at af10573, L1227-1231 (the "+" trailer
  with the comment "pretend that an empty argument was provided") and L1262-1266 (`"%s:QUBESRPC %s%s %s"`). Commit
  8462c4cb ("policy: fix dropped call argument", 2019-08-18) adds `{request.argument}` to the command, and parser.py at that
  commit already maps a missing argument to '+' (`parse_service_and_argument(..., no_arg='+')`; `Request` asserts
  `argument[0] == '+'`). Compare API: R4.1.0 contains 8462c4cb (301 commits ahead); the v4.1.0 dev tag does not
  (8462c4cb is 4 ahead of it). mirage-qubes rExec.ml at 9196ab92, L278-286 and L298-299: only strips the NUL and splits
  at ':'. qubesd qubesvm.py at e4f81ba L2323 still formats `"{}:QUBESRPC {} {}"` without '+'. PR #20's diff uses
  `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`, which accepts both forms.
- "No doc page": GitHub code search in QubesOS/qubes-doc: "empty argument" 0 hits; "QUBESRPC" only qrexec-internals.rst
  (old form) and qrexec-socket-services.rst, neither states the bare '+'; "no argument" only the `*` policy note in
  qrexec.rst. Matches the lane's REFERENCES.md.
- Duplicate gate, run in the same step as the post: #19 comments were exactly reynir's 7692157126 and 7692450422; #20
  had only our 7674977406 and no reviews or review comments; #19 open and not locked; the claim was ours.
- Style: no `**`, em dashes, emoji or other non-ASCII, no chatbot vocabulary, no lab identifiers; about 110 visible
  words; last line "Written with AI assistance." (our disclosure on this non-QubesOS repo, as in our earlier posts).
- After posting: fetch-back body identical to the final text and ends with the AI line; the HTML has 4 paragraphs,
  both links (qrexec-daemon.c permalink, commit 8462c4c), 5 code spans and no raw Markdown; #19 now has 3 comments,
  exactly one of ours (7695928876).

## For REYNIR-20-rebase (not touched; not_before 2026-12-15T08:33Z)

Its bundle (0e084a3) drops the length wrapper and its commit message says the length point "is no longer fixed in this
repository", both written on the assumption that the check moves to ocaml-ssh-agent. Since the reply now asks reynir,
that judge should re-read #19 for his answer before pushing:
- "move it": push the prefix-only rebase; the ocaml-ssh-agent PR is then a maintainer-requested follow-up (lane
  SUMMARY.md has the plan: `src/parse.ml` L422-426 at 170545b, 1..262144, alcotest test).
- "keep it": port the wrapper from af8e68b (one-line context change, per REYNIR-19-REPLY/SUMMARY.md) and fix the
  commit message and PR body before pushing.
- No answer yet: rebase with the wrapper kept (the PR's current scope), or hold; don't drop the check before he decides.
