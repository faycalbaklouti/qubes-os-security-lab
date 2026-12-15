# REV-999-PROOF round 3: answers (author Claude Fable 5.2)

Artifact: README.md of the proof folder for QubesOS/qubes-core-admin#999. All critics kept option B. Claude Opus 5.5
had no blocking point.

## openai/gpt-6.3-astra

Blocking
1. "the other logs are complete" overstated. Fixed: "The run logs and the QubesDB samples in `logs/live/` are complete
   apart from those changes. The logs of the unit tests, coverage, lint and builds hold what their scripts print.
   Most of those scripts keep only the result lines of the tools, so these logs are summaries. For example,
   `release43.txt` and `stack-1036.txt` have the test counts, the results and the names of failing tests.
   revert-check-summary.txt sums up the variants whose full output is in `logs/unit/revert-check/`." (The cut-off
   test names the critic saw in the `no-purge` line come from the 260-column limit of the context file; the published
   summary has the full names.)

Non-blocking
- "temporary accept rule" in the lead. Fixed.
- One sentence on the shared cause. Fixed: "On the stock package only saving the rules starts the expiry timer, so
  nothing removes a rule that qubesd loads at start or copies into a new disposable. The fix starts the timer in both
  places."
- Reboot wording. Fixed, see Gemini blocking 4.
- Kept items (ICMP limit, topology, table, excerpts). Kept.
- Address instruction before the first check block. Fixed: it now stands before "For A:" and covers both blocks.
- "The last two points name ...". Fixed (deleted).
- Lint sentence. Fixed: "On main and with the commit, black 26.12.0 reported that it would leave all 134 files
  unchanged. Pylint 4.2.0 rated the code 10.00/10. Mypy 1.16.0 found no issues".
- Probe sentence. Fixed: "The timer probe exercised the real `Firewall` class at `8369478a`, an earlier revision of
  the commit".
- Sanitizing and excerpt inventories, model line. Kept apart; the model line stays one line.

## anthropic/claude-opus-5-5 (no blocking point)

- Lead, second sentence. Fixed: "The qube controls only its own traffic and needs no exploit: its net qube, which
  enforces the firewall from outside, keeps the expired rule." The matching clause in "Conditions and limits" is gone.
- Cause in behaviour terms. Fixed, see above.
- Reboot condition. Fixed, see Gemini blocking 4.
- "Going by the code" on the inherited rules. Fixed.
- "The last two points ...". Deleted.
- Tense in case A, "The checks ran twice on the stock package". Fixed as proposed.
- "each timer ... of the removed qube `test-gone`". Fixed (both stock journal excerpts have three save errors, all
  for `vm.test-gone`).
- Whole suite. Fixed: "So neither run exercised those storage tests. Going by their names, none of them tests the
  firewall."
- Tag object. Fixed, one sentence: "The checksum file names its tag object, `47acef6a`, which points to commit
  `16d5a733`."
- One term in both files. Fixed: "storage and storage pool tests" in traces.md too.
- American spelling. Fixed: "behavior", "neighboring", also in backport-equivalence.txt.
- Models line. This round's critics are the models already listed under text review.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. The `arm` to `run` note misstated scope and meaning. Fixed: "The original logs and scripts call each compared
   package run and each test variant an `arm`. Here that word is `run` everywhere, as in `### run patched`."
2. Completeness claim and the place of `logs/probe-revision.txt`. Fixed: see GPT blocking 1; the excerpt list now
   holds only excerpts, and a separate sentence says "`logs/probe-revision.txt` is not from the test runs. It has the
   output of four git commands that compare the two revisions, made afterwards."
3. traces.md listed under "The complete logs". Fixed: the list is "The complete logs of the live runs", and after it
   "traces.md quotes the live, unit test and lint logs as four folded excerpts."
4. Reboot trigger overstated. Fixed: "Going by the code, a reboot should have the same effect if the qube starts
   again before the rule expires. The net qube then gets the rule, because qubesd leaves out only rules that have
   already expired. The live runs did not test a reboot."

Non-blocking
- Pronouns in the lead, in paragraph 2 and in check 5. Fixed: no trailing "it"; "8 s after expiry"; "must not stop
  qubesd".
- "the script". Fixed: `run.sh` is named in both places.
- "fails the test for that piece". Fixed: "each one failed at least one test for that piece".
- Tense in "Unit tests and lint". Fixed: run results are in the past tense; present tense is left for what a file
  holds and what a change does.
- Probe subject, KSM sentence, #1036 sentence, four-passive sentence. Fixed: "KSM is off there, so it did not affect
  the timing in the third table row"; "#1036 handles that case"; "the test file ... changed: one test was removed,
  another renamed and a comment reworded. The commit message was rewritten too."
- traces.md fold 3 and fold 4. Fixed: both journal files are Markdown links, the sentence has two code spans, and the
  fold 4 comment reads "firewall.py and vm/mix/net.py from main under the tests of this commit".

Mechanical checks after these edits: style-check 0 FAIL (one WARN, the accepted S6 on the model line), render check
0 errors and 0 warnings for README.md and traces.md, the 52 logs, scripts and patches unchanged by checksum.
