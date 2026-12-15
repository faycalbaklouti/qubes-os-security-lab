# REV-999-PROOF round 5: answers (author Claude Fable 5.2)

Artifact: README.md of the proof folder for QubesOS/qubes-core-admin#999. Round 4 had one valid critique (the other
critics failed within seconds), so this round repeats it on the text that answers round 4. The one change before this
round was the `Models used:` line, taken from the project's attribution record for #999 instead of "finding by an
unrecorded model".

## openai/gpt-6.3-astra (no blocking point)

- "So neither run exercised those storage tests" claims more than the exception counts show. Accepted: "So neither
  run shows whether those storage tests pass."
- Start-up loading in "Not covered" (two kinds of evidence in one sentence, "on any version" too wide). Accepted,
  with the inference kept marked: "Going by the code, that query loads the firewall on the stock package and on the
  patched one. So case A doesn't show that the patched qubesd loads a firewall at start on its own. Check 5 shows
  that live, through the warning at start, and the unit tests cover it."
- `run.sh` swaps the dom0 package, and "Reproduce" didn't say so. Accepted: "`run.sh` creates the test qubes and
  makes the three runs. For the second run it installs the patched package in dom0, and afterwards it puts the stock
  package back." (`_swap` in run.sh, lines 183 to 208.)
- Heavy subjects in the paragraph on complete logs and summaries. Accepted, but not with the proposed
  "`logs/live/` contains complete run logs ...", because that folder also holds the journal and traceback excerpts:
  "Apart from those changes, three kinds of files in `logs/live/` are complete: the run logs, the package-swap log
  and the QubesDB samples. For the unit tests, coverage, lint and builds, each log holds what its script prints."
- The five "retain" points (title and opening, results and reproduction, regression checks and tests, build
  provenance and exclusions, disclosure). Nothing to change; all of it is kept.

## anthropic/claude-opus-5-5 (no blocking point)

- Lead, second sentence ("The qube controls only its own traffic and needs no exploit"). Rejected. The sentence has
  the form D4.1 asks for (the attacker as subject, then what they control), and it is the wording this critic's own
  round 3 point produced. "The attacker needs control of that qube only" would name the attacker a second way two
  sentences after "A compromised qube".
- Check 4, "each timer". Accepted. The journal excerpt has three callback errors, all with paths of `test-gone`
  (three saves with a pending rule in `rules_expiring`, so three timers), and stock `clone()` schedules nothing:
  "... three times. All three came from timers of `test-gone`, which tried to save into its removed directory. Going
  by the code, the stock package starts no timer for the inherited rules of a disposable, so `test-gone2` caused
  none. In the patched run qubesd logged no such line."
- Two heavy subjects in "Changes to the published logs and scripts". Accepted, see the answer to GPT above.
- The earlier-revision caveat stands twice (paragraph 4 and "What ran"). Accepted in part: the second hash statement
  and its link are gone. One short sentence stays, because that the live runs were not repeated is said nowhere
  else: "Nothing that qubesd runs changed, so the live runs were not repeated."
- Model line, Fable credited twice and "on this page". Accepted: "tests and live runs on this page by Claude Fable
  5.2" is gone, and the shared steps now read as in the PR description's line (finding, verification, patch, "code
  review"). Fable stays under "verification", as in that line, because the live runs of this page are the
  verification of the reworked commit.
- Model line, the Kimi model name. Checked: the attribution record names the step "Kimi K3" with the model ID
  `nebius/moonshotai/Kimi-K3` (verifier session of 1 Dec 2026). `kimi-k3.1-pro-highspeed` is a later route that did
  not do this step. Kept.
- Model line, "text review by" must list only completed reviews. Checked against the council summaries: GPT 6.3
  Astra (rounds 1, 2, 3, 5), Gemini 4 Carbon (round 1), Gemini 4 Neon (rounds 2, 3, 4) and Claude Opus 5.5 (rounds
  1, 2, 3, 5) each completed at least one. The empty and failed answers (Neon in round 1; GPT, Opus and Carbon in
  round 4) are not counted. The line in traces.md is identical.

## ai-gateway/gemini/gemini-4-neon (no blocking point)

- traces.md, "The third stock run". Accepted. `3-stock-again.txt` is the second stock run, and the 10-minute run is
  in fold 1: "The second stock run (`3-stock-again.txt`) and the QubesDB samples are only in `logs/live/`".
- "Not covered", start-up loading sentence (clausal subject, "live" spanning the unit tests). Accepted, see the
  answer to GPT above: check 5 alone carries "live", the unit tests get their own clause.
- "The fix starts ..." and "The fix loads ..." make the patch the actor. Accepted: "With the fix, qubesd starts the
  timer in both places, and it loads the firewall of each qube when it starts." and, in check 5, "With the fix,
  qubesd loads the firewall of each qube when it starts, so such a file must not stop it."
- "a reboot" next to "the qube starts again". Accepted: "a reboot of the system".
- Two heavy subjects in "Changes to the published logs and scripts". Accepted, see the answer to GPT above.
- "The checks ran twice" under a four-row table. Accepted: "The checks of the first three rows ran twice on the
  stock package ...". Both stock runs print "accept rule STILL in the net qube's QubesDB at the last sample" for A
  and B (1-before-stock.txt lines 75 and 78, 3-stock-again.txt the same two lines).

## After this round

The round is clean (3 valid critiques, 0 blocking points), and all three verdicts are "ready after the non-blocking
changes". The accepted changes above are in README.md (11 sentences and the model line) and traces.md (one sentence
and the model line). Because the text is no longer byte for byte the artifact of this round, round 6 checks the
revised text. Mechanical checks after the edits: style-check 0 FAIL and 1 WARN (the accepted S6 on the model line)
for both pages, render check 0 errors and 0 warnings, the 52 logs, scripts and patches unchanged by checksum.
