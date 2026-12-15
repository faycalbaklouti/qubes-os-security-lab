# JQ-REYNIR-19: summary (14 Dec 2026)

Decision: posted. Our reply to reynir on reynir/qubes-mirage-ssh-agent#19 went out once at 2026-12-14T10:44:08Z:
https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7695928876

reynir asked (08:20 UTC) for a documentation reference for the issue's point 1. The reply says no Qubes doc page states
it and cites the qrexec code (qrexec-daemon.c at af10573, commit 8462c4c), keeps the honest correction ("rejects every
call from a qube, not every call"), and asks whether the length check should move into ocaml-ssh-agent or stay in #20.

Judge edits to the lane draft: the draft's promise to send the length check to ocaml-ssh-agent and rebase #20 without it
became one question, because reynir agreed the check "likely belongs to ocaml-ssh-agent" but did not ask us to send it
(a new non-security PR needs a maintainer's request since the 14 Dec stop); "it rejects" became "the check rejects" for
clarity. Nothing else changed.

Verified: every factual claim spot-checked against upstream code at the cited commits and the qubes-doc search; duplicate
gate passed in the same step as the post; the API fetch-back matches the final text and ends with
"Written with AI assistance."; exactly one new comment of ours on #19 (3 comments in total).

Open for the orchestrator: REYNIR-20-rebase (not touched) drops the length wrapper on the old assumption. Its judge
should read reynir's answer on #19 first; options are in JUDGE-QUEUE/done/REYNIR-19-reply.md. This machine's clock
runs about 3 min behind GitHub's (the ACTIONS.md line says 10:41 UTC).

Files: reply-final.md (posted text), JUDGE-QUEUE/done/REYNIR-19-reply.md (full record), claim in
JUDGE-QUEUE/claimed/REYNIR-19-reply (by, at). No subagents, no Matrix post.
