# Plan: hold fix 1 for REV-1046-BEN-20261218-reply (top-level comment on QubesOS/qubes-core-admin#1046)

Hold reason (pre-judge, automatic round 1): the reply's second paragraph ("I'm looking for other qubesd startup costs,
including frequent calls to cheap methods like `__lt__`. Each one gets its own PR.") describes as future work what is
already done: QubesOS/qubes-core-admin#1049, #1050 and #1051 are the separate PRs ben-grande asked for, and #1051 is the
`__lt__` case.

Facts checked at 14:0x UTC (anonymous GitHub search, author faycalbaklouti, repo QubesOS/qubes-core-admin):
- #1049 "Check for netvm loops by walking up the netvm chain [perf:low]", open, 13:28 UTC.
- #1050 "Read each entry point group once [perf:low]", open, 13:51 UTC.
- #1051 "Sort qubes by a key instead of comparisons [perf:low]", open, 13:51 UTC. Its diff changes
  qubes/app.py vms() from sorted(self._dict.values()) to sorted(..., key=lambda vm: vm.sort_key), so sorting no longer
  calls __lt__ for each comparison.

Options for paragraph 2:
A. Point to the three PRs and name #1051 as the __lt__ case, in two short sentences. (chosen)
B. List the three PRs with their titles. Rejected: GitHub shows each title on hover and in the timeline (all three are
   cross-referenced on #1046), so titles repeat what the page shows; Ben's replies are short (median 13 words).
C. Drop the paragraph. Rejected: ben's last request was to put other cases in separate PRs; saying where they are
   answers it.

Draft paragraph 2: "The other startup cases are in their own PRs: #1049, #1050 and #1051. #1051 is the `__lt__` case: it
sorts qubes by a key instead of comparing them."

Unchanged: paragraph 1 and the disclosure sentence (the new paragraph is also written by Claude Opus 5.5 and cut by GPT 6.3
Astra, so the disclosure stays true). No numbers, no dates, no promises. Same item, same depends_on (the body edit).

Checks: council.py --kind plan on this plan; council.py --kind prose (cut-only) on the full new reply; style-check
--kind reply and --kind comment, 0 FAIL.
