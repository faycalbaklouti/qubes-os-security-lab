# Round 2 (reply) responses, EXP-11352-ORDER-reply

Author: anthropic/claude-opus-5-5. Every point answered. reply.md revised; it now has 276 visible words by the D6 counter,
248 without the disclosure line (round 2 draft: 218, of which the disclosure was 4); the additions are the facts the
critics asked for (preloaded disposables, the scoped failed-start sentence, kills in the shutdown label, IPv4, how the
5 starts were delayed, the model disclosure). Length is a reference, not a gate (D2.2, U14L); round 3 judges it.

Rule change found during this round: global AGENTS.md (changed 14:13), workspace AGENTS.md (14:27) and
qubes-description-quality (13:59) now require the steps and models in a comment's disclosure line, and name Claude
Fable 5.2 first for user-facing prose. My round-1 rejections of the disclosure point were based on the older wording
and are withdrawn. The lane brief (13:29) named Claude Opus 5.5 as the writer; the lane ran only on Opus 5.5 and can't
start a writer lane, so the text stays Opus's, the disclosure says so, and SUMMARY.md and the queue item flag the
writer rule for the judge.

## openai/gpt-6.3-astra
Blocking
1. "nothing is filtered until the service runs" exceeds the runs; the injected failures came before the tables.
   ACCEPTED: "If `qubes-firewall` fails before creating its tables, `qubes-network` still turns forwarding on, and no
   qube's firewall rules apply until the service runs (#2248)."
2. Preloaded disposables don't count for the refusal. ACCEPTED: "while connected qubes other than preloaded
   disposables run".
3. Disclosure must name steps and models. ACCEPTED (rule above): "Written with AI assistance (code analysis, tests and
   text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2)."
4. `<PROOF_URL>` can't be checked by a reader. ACCEPTED as a posting condition: the queue item tells the judge to
   publish the proof folder, put the README commit permalink in its place, and check that the page shows the 20, 23
   and 5 under the reply's labels and that its relative links resolve before editing.
Non-blocking
5. Avoid repeating result and counts. ACCEPTED in the form all three critics converge on: the verdict once in the
   first paragraph, the runs listed once in the last.
6. "starts a qube right away" -> ACCEPTED: "dom0 starts a qube without waiting when its net qube is already booting."
7. Split the mechanism sentence; leave unit links to the proof. Split ACCEPTED. Links kept (Fable in rounds 1-2 and
   Gemini in round 2 ask for the QubesOS lines; maintainers answer with "a link to the commit or the doc",
   qubes-issues#11046); the forwarding link now points at network-proxy-setup.sh#L19 (Fable).
8. Replace the recommendation with the observation. ACCEPTED: "Stopping or restarting `qubes-firewall` by hand, as
   in this issue, does the same." The following "Failing closed would matter in those two cases." states where the
   choice ryrona2 raised changes the result; it recommends nothing.
9. Say how the 5 starts were delayed. ACCEPTED.
10. Name the substitute for `--all`. ACCEPTED: "We didn't run `qvm-shutdown --all` or a system shutdown, which set
    `force` like our `--force` runs."
11. Keep the omissions. Agreed, kept.

## ai-gateway/gemini/gemini-4-neon
Blocking
1. Per-step model disclosure. ACCEPTED (as GPT 3).
2. "nothing is filtered" overbroad; the base table still drops forwarding to connected qubes and invalid packets.
   ACCEPTED (as GPT 1; "no qube's firewall rules apply" names exactly what goes missing).
3. Opening sentence: duplication, fronted condition, ambiguous "it", sys-firewall vs firewall qube. ACCEPTED: two
   short sentences, main clause first; the result is no longer restated in the last paragraph; "its firewall qube"
   and "the firewall qube" for the tested qube, "sys-firewall" for the service qube the code describes, and the last
   paragraph says the tested qube was "a firewall qube set up like sys-firewall".
Non-blocking
4. Parallel subjects. ACCEPTED (`qvm-shutdown --force`, `qvm-shutdown --all`, `poweroff`).
5. Link qubes-firewall.service#L5-L8, split, drop "again". ACCEPTED.
6. Pseudo-cleft "are where failing closed matters". ACCEPTED (plain sentence).
7. Merge the `--all` limitation with an antecedent. ACCEPTED (one sentence; "like our `--force` runs").
8. IPv4 scope. ACCEPTED ("IPv4 only" in the test sentence).
9. Fold the link in; judge checks. ACCEPTED (link sentence closes the test paragraph; checks in the queue item).

## anthropic/claude-fable-5-2
Blocking
1. Disclosure. ACCEPTED, with the exact steps and models from the transcript and the council folders.
2. "nothing is filtered". ACCEPTED (wording above, close to the suggested one).
3. "23 shutdowns" counted 5 kills. ACCEPTED: reply and README row now read "23 forced shutdowns, poweroffs and kills
   of the firewall qube with the qube connected"; the stop-order mechanism is stated for shutdowns, and the README
   explains that in a kill the domain and its interfaces go away.
Non-blocking
4. Verdict twice. ACCEPTED. 5. "doesn't guarantee". ACCEPTED. 6. IPv4 in the count sentence. ACCEPTED, placed in the
   test sentence that the counts follow. 7. How the 5 starts were delayed. ACCEPTED. 8. "themselves", antecedent.
   ACCEPTED. 9. S7. ACCEPTED. 10. "That case ..." heavy subject. ACCEPTED (rewritten as above).
11. W9 "through sys-firewall". ACCEPTED ("got through while its firewall qube started or shut down").
12. Move the second link to network-proxy-setup.sh#L19. ACCEPTED.
13. Length. ACCEPTED in part: cuts made where a sentence repeated or carried no fact; the facts asked for in this
    round stay (see the first paragraph of this file).
14. Writer rule. Recorded: the brief predates the rule and named Opus 5.5; the lane ran only on Opus 5.5; the
    disclosure names it; SUMMARY.md and the queue item flag it so the judge can route the text to a Fable writer if
    the orchestrator wants that.
15. Posting checks. ACCEPTED: PROOF_URL as above. The lab qube name the critic saw in `runs/runs.md` is in the raw
    lane copy; the publishable copy is built by `code/mkproof.py`, which maps every lab name to a role name and
    refuses to finish if one is left (its scan of the 671 files found none). The thread re-read is in the queue item.
16. Decisions kept. Agreed.

RESULT: blocking (3 valid critiques, 10 blocking points); every point answered above; next round on the revised text.
