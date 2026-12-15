# REV-999-PROOF round 1: answers (author Claude Fable 5.2)

Artifact: README.md of the proof folder for QubesOS/qubes-core-admin#999. All critics chose option B. Outcomes below
are "fixed" (in the text), "fixed with a new file" (evidence added to the folder) or "rejected" with the reason.

## openai/gpt-6.3-astra

Blocking
1. "nothing ran inside the qube" contradicts the pings. Fixed: "The runs sent only ICMP echo requests, with `ping`
   inside the qube. No other traffic was tried."
2. "With the commit" for live results that ran an earlier revision. Fixed: the table column and every live result say
   "patched package"; "with the commit" is kept for the unit tests, lint and coverage, which ran on the final commit.
   traces.md fold summaries and its two hand-written `#####` headings follow.
3. "all 70 pass" left out the other outcomes. Fixed: "With the commit, 70 pass. Both runs also have 1 skipped test and
   2 expected failures."
4. Sanitizing and excerpting were mixed up. Fixed: the traces bullet says "four folded excerpts of these logs"; the
   last section says what was renamed, then "Apart from that the logs are complete, except for these excerpts", with
   traces.md listed as one of them. traces.md says what it leaves out.

Non-blocking
- Lead actors. Fixed: "its net qube enforces the firewall outside the qube"; "The rule then stays enforced if qubesd
  restarts while it is pending, or if a disposable inherits it".
- Document-about-itself sentences, hash block before the table. Fixed: the three sentences are gone, the PR is linked
  from the second paragraph, the hash block moved to "What ran", the earlier-build caveat stays near the top.
- "A pending rule meets a qubesd restart whenever". Fixed: "Updating `qubes-core-dom0` can trigger the first case,
  because the package restarts qubesd when it is updated" with a permalink to the spec line at the v4.3.53 commit, and
  "The live runs restarted qubesd with `systemctl`, not with a package update."
- "none in A or B". Fixed: "none during polling"; the window stays in the explanation.
- Topology wording. Fixed: the test bed paragraph now opens Result, and the sentence is "The pings went through
  `test-fw` to `test-up`. A counter in `test-fw` counted the echo requests that left it, and its count matched the
  number of replies every time."
- Excerpts and links. Fixed: `logs/live/` is a link.
- Reproduce wording, check for B. Fixed: "creates the test qubes and runs the comparison", "checks the stock package
  for 10 minutes", a labelled block for A and one for B that reads the address with `qvm-prefs`, as the script does.
- "ends on time", heavy subject. Fixed: "Without a restart, a 20 s rule was gone from QubesDB 6 s after its expiry";
  "The journal of the patched run has no ...".
- Suite failure causes. Fixed with a new file, see Opus blocking 2.
- "Both backports have identical production files", control build. Fixed in the same sense: "Both revisions have the
  same blob hashes for the two files that qubesd runs"; "The control build used the unmodified `v4.3.53` tag and the
  same script. Its Python sources match the official package."
- Not covered: inference marking, order, links. Fixed: "Going by the code, ... so they should behave the same" with a
  permalink to the clone call in `DispVM.__init__`; "The runs did not restart qubesd after the disposable was
  created."; #999, #1036, #11318 and #1000 are Markdown links. For the Qube Settings claim the sentence names the
  function (`save_rules()` of the client library) and is marked "Going by the code"; no line permalink, because the
  installed client is 4.3.36 and the checkout I read is newer.
- Sanitizing section. Fixed: renamed "Changes to the published logs and scripts"; "The scripts' word `arm` for one
  variant of a test is written `run`, and one warning text in the scripts is reworded."
- Models line. Kept as one line, see Gemini blocking 4.

## anthropic/claude-opus-5-5

Blocking
1. Check numbers did not match `still works N` in the logs. Fixed: the restart check is its own paragraph without a
   number, and the list is numbered 1 to 5 like the logs ("They have the numbers of the `still works` blocks").
2. Two whole-suite claims rested on output outside the folder. Fixed with a new file and narrower wording. "Both
   summaries list the same 50 test IDs" is checkable in the two published suite logs (each has 50 FAILED/ERROR lines;
   the critics' context showed only the totals). The causes are now in `logs/unit/full-suite-failure-reasons.txt`,
   the counted exception lines of both full outputs, made with the same sanitizer. The text states only what that
   file shows, including that the second run mostly fails on directories that already existed, and no longer says
   which run left them.

Non-blocking
- T6 sentences. Fixed (deleted).
- Lead sentence. Fixed as proposed.
- One term for the attacker. Fixed: "a compromised qube" in the lead; the grounds section no longer names it again.
- What ends the stale rule. Fixed from the logs: "On the stock package the next rule change on the qube replaced the
  stale entries in QubesDB. Regression check 1 below starts with such a change. What else ends the stale rule was not
  tested."
- Case B address. Fixed, see above.
- Check-5 paragraph. Fixed: two short sentences, now about check 4, linking both stock journal excerpts.
- "one comment was reworded". Fixed: "a comment in that file".
- Control-build subject, lint tense, "By the code", "fails again". Fixed: see above; "black 26.12.0 reported all 134
  files as already formatted, pylint 4.2.0 rated the code 10.00/10 and mypy 1.16.0 found no issues"; "each one fails
  the test for that piece".
- Section on changed files. Fixed: the role names are explained where they first appear, and the section is two short
  paragraphs and the excerpt list.
- Models line wording. Fixed: "finding by an unrecorded model".

## ai-gateway/gemini/gemini-4-carbon (gemini-4-neon returned an empty answer; not counted)

Blocking
1. Failure causes from an unpublished log, repeated inside a fenced block of traces.md. Fixed with the new file
   above. In traces.md the two whole-suite summary lines are now the log lines byte for byte, and everything written
   by hand around them is in `#` comment lines; the intro says that `#` and `#####` lines are notes.
2. Heading wording and repetition of the grounds. Fixed: the section is "Conditions and limits" and holds only what
   the lead does not say (opt-in, the package update as a trigger, how the live runs restarted qubesd, ICMP only,
   what ends the stale rule).
3. qubes-issues#11319 missing, bare references. Fixed: #11319 is linked next to #999 in the second paragraph, and
   every reference is a Markdown link. traces.md links the PR in its first sentence.
4. Models line. Partly fixed: the council's critic models are added (Gemini 4 Carbon). Rejected: shortening it below
   35 words. The user's rule of 14 Dec asks for every step with every model, refusal fallbacks included, in one
   `Models used:` line, and the checker's own `models-line` test wants that single line. The S6 warning on it is
   answered in the lane summary. GPT 6.3 Astra asked to keep the line as it is.

Non-blocking
- Kept decisions. Kept.
- Hash block clipping. Fixed: the two long lines are split onto continuation lines, every hash unchanged.
- 5 failing against 4 more passing. Fixed: "Four of the five tests are new. The fifth is the existing expiry test,
  which now runs its timer."
- Heading "Must keep working", numbering, second stock journal. Fixed: "Regression checks", numbering as above, both
  stock journal excerpts linked.
- Tag object against commit. Fixed: one sentence in "What ran" (`47acef6a` is the tag object of `v4.3.53`, which
  points to commit `16d5a733`; checked with `git cat-file -t`).
- Case B note. Fixed.
- "ready for the pull request", long inventory. Fixed.
- "Unnamed" disposables. Fixed: "Disposables started on demand and preloaded disposables were not run."
- Rule notation. Fixed: exact QubesDB syntax where the text quotes QubesDB, plain words elsewhere ("a rule that
  accepts ICMP for 100 s", "a first rule that drops ICMP"). Rejected: backticks around main. It is used as an
  ordinary branch name, as in the commit message and the maintainers' own texts, and more backticks raise the
  identifier density the same checker warns about.
- Possessives on program names. Fixed: "the lines of qubesd", "the summary lines of pytest", "from main". Kept:
  "the repository's `./run-tests`" and "the removed qube's directory" (one possessive per sentence, not on a program).
- Light verbs, anaphora, "Our". Fixed: see the rewritten sentences; "on 14 Dec 2026"; "That case is ...".
- Heavy subjects, link labels. Fixed: "([hashes](#what-ran))", "[traceback excerpt]"; the long subjects are split.

## Facts corrected while answering

- "listed 19 qubes in every run" was wrong for the third run (20). Now "19 in the first two runs and 20 in the third".

Changed files: README.md, traces.md (prose, comment lines and fold summaries only), new
`logs/unit/full-suite-failure-reasons.txt`.
