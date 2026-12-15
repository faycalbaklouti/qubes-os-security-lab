# RESPONSES: RESUBMIT-ISSUES-qi-1-11319, round 3, first run (stopped)

Author of this revision and of these answers: anthropic/claude-fable-5-2 (the session's refusal fallback for this turn). Claude Opus 5.5 wrote the draft and the round-1 revision, Claude Fable 5.2 the round-2 revision.

This run of round 3 started at 19:50 UTC on 14 Dec and was stopped at 21:52 UTC. Two critics had answered (Claude Opus 5.5 and GPT 6.3 Astra, both "ready after the non-blocking changes", no blocking point). The third critic never started: council.py was replaced at 21:10 UTC with a higher limit on parallel critics, and this older process kept waiting for a slot below its old limit while newer processes kept the host above it. No refusal was involved. The two critiques are kept in this folder with the prompt and the body as judged (`body.as-judged.md`). Round 3 is run again in full on the text revised from them, so the council folder's `round-3` holds only that complete run.

## anthropic/claude-opus-5-5

N1. "a ping from the qube still got replies after it had expired": "it" has three candidates. Accepted: "I tested a 20-second rule on R4.3 with the stock package, and the qube still got ping replies after the rule had expired."

N2. "it doesn't remove the expired rule" reads as if the rule had expired before the restart; in the run it was still active. Accepted: "After the restart, it no longer removes the rule from sys-firewall when the rule expires, although `qvm-firewall` stops listing it."

N3. "if qubesd restarts before then" sends the reader back for "then". Accepted: "if qubesd restarts while the rule is still active."

N4. How common: say plainly that only qubes with a temporary rule are affected. Accepted, as two sentences after the opening one: "Only qubes with such a rule are affected. Users add one with the "Allow full access for" option in Qube Settings or with `expire=` in `qvm-firewall`."

N5. Optional: run `qvm-firewall personal --reload` once and make it the workaround. Not run: it needs another qubesd restart on a lab dom0 that other lanes use, and the lab rule is not to restart qubesd while another lane's qube is being created. The wording stays "should", with "I didn't test those cases."

N6. The linked raw file shows a lab header and an internal test ID in its first two lines. Accepted: the link now ends in `#L3-L101`, the lines the fold shows. The file itself stays as published, because other posts use its permalink.

N7. The points checked and found correct. No change.

## openai/gpt-6.3-astra

N1. The same pronoun as Opus N1. Accepted (see there).

N2. The "same should happen" sentence repeats the summary's explanation. Accepted: "Reloading the rules with `qvm-firewall personal --reload`, or restarting the qube or sys-firewall, should also remove the expired rule. I didn't test those cases."

N3 to N7 (release, template and title; security grounds and scope; reproduction and observations; cause, workaround and evidence; disclosure). No change.

## Mechanical checks

`style-check --kind issue` on the revised `body.md`: see `style-check.txt` in the issue folder (exit 0; WARN title prefix, which the brief fixes, and WARN S6 on the fixed-form `Models used:` line). The fold is unchanged (lines 3 to 101 of the linked trace).
