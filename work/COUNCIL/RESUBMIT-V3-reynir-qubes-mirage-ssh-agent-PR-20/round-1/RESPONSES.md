# Round 1 (plan) responses, author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (one valid critique). `git diff --shortstat origin/master` before and after this round:
1 file changed, 2 insertions(+), 3 deletions(-) (unchanged; no code change from this round).

## BLOCKING

1. "The new prefix accepts other service names" (`qubes.SshAgentFoo`). Rejected, with the trade-off stated in the
   PR text so the maintainer can decide. Reason: which service name a caller may send to which qube is decided by
   the qrexec policy in dom0; a `qubes.SshAgentFoo` call reaches this qube only if dom0 policy allows that service to
   it. mirage-qubes hands every call to the one handler (`lib/rExec.ml:288-299` at v2.1.0, `exec` -> `handler ~user
   cmd flow`), and this unikernel serves one service, so a stricter match grants nothing new to anyone. A delimiter
   check adds a second condition and an index into the string for no reachable case, and would need a new build and
   end-to-end run (C3.1, C3.2). Change made: FACTS.md now carries one visible clause, "Any service name starting with
   `qubes.SshAgent` is accepted; qrexec policy decides which names reach this qube", so reynir sees the choice.
2. "The proof plan omits regression coverage". Rejected for the existing tree, accepted for the record. The proof
   (proof-README.md, passed as context from round 2 on) covers on master 2ea4df8 and on the exact tree fb398ded: the
   original failure (A), agent operation (add, sign with key files deleted, `-d`, explicit argument `+foo`), the old
   form from dom0 (B), and the command shorter than the prefix (E). The tree that ships is the tree that ran; it
   does not change (point 1 rejected), so no new run is needed. "Rejection of a different service sharing the
   prefix" isn't tested, because the branch accepts it by design (point 1).
3. "Text option 2 combines the testing summary and decisive traces". Accepted: the body gets the bold Testing and
   verification fold (three to five sentences and the proof link), then one plain fold per run (master, this branch)
   with the decisive lines only. FACTS.md updated.
4. "Title differs from the commit subject". Accepted: title is the commit subject plus the tag,
   `Accept the Qubes 4.1+ service name [bug:mid]`. The commit is unchanged.

## NON-BLOCKING

- Rebase onto #18, one focused commit: agreed, as planned.
- Drop the length wrapper, leave the bound and the separate submission out of this revision: agreed; the
  ocaml-ssh-agent item is recorded for the orchestrator in DECISION.md, not in the body.
- "Maintainers' preference: B overstates": accepted. PLAN.md now says reynir suggested checking the length in
  ocaml-ssh-agent, and that the rest of B is my choice for size.
- Lead sentence: accepted. FACTS.md symptom now starts with what the user meets: `ssh-add` in a qube can't use the
  agent on Qubes 4.1 and later.
- "belongs in ocaml-ssh-agent treats a tentative suggestion as settled": accepted. FACTS.md says the length check
  from #19 isn't part of this change, and keeps `Related to #19`.
- Short visible description, no sentence quota: agreed.
- Body from the final diff and proof after the shape review: agreed; the body is written after round 2 (shape).
