# Context for the critics: README.md of the proof folder for QubesOS/qubes-core-admin#999

The README is a tracker page (faycalbaklouti/qubes-os-security-lab, proofs/QubesOS__qubes-core-admin__999/README.md) that the pull request links. It is not a PR body or an issue: headings and lists are allowed, the six issue-template headings do not apply.
Hard constraints from the brief: every verbatim trace, log line, command, number, hash and version stays byte for byte; file names stay; no lab host names, IP addresses of lab hosts or internal lane names (10.137.x.x and 10.138.x.x are addresses of test qubes inside Qubes OS and are part of the traces). Only prose may change.
The user's standing rule: every issue, PR and tracker page carries one `Models used:` line with every step and every model, then `Written with AI assistance.`; the checker's S6 warning on that line is an accepted exception.
Please check the prose (clarity for a maintainer, order, register, wrong or unsupported claims) and check facts against the log excerpts below.

## The plan
# REV-999-PROOF: plan for the proof folder of QubesOS/qubes-core-admin#999

Problem: the proof folder that the reworked PR links must be written by Claude Fable 5.2 (never Gemini) and be
publishable in the tracker (faycalbaklouti/qubes-os-security-lab, `proofs/QubesOS__qubes-core-admin__999/`). A
maintainer opens it from the PR and has to see in a minute what was shown, on what, and what was not.

Fixed: every trace, log line, command, number, hash and version stays byte for byte, and file names stay. Only prose
changes: README.md, the prose and comment lines of traces.md, the prose lines of backport-equivalence.txt.

## Options for the README

A. Keep the old order (result table, "What was tested", names, must keep working, unit tests, not covered) and only
   reword. Cheap, but the reader meets commit hashes and build details before the reproduction and results, and the
   security grounds are nowhere.
B. Order by what the reader asks: grounds and result first, then reproduce, verbatim before/after lines, regression
   list, unit tests, what ran (commits, builds, package swap, versions), not covered, what was changed in the files.
C. Short README (lead and table only) with everything else moved to a second file. Fewer words on the first page, but
   the PR links one page and the caveats (package built from an earlier revision, probe on the earlier revision,
   `current-testing` not run) would sit a click further away.

Trade-offs: B is longer than C, but keeps every caveat on the linked page. A hides the grounds.

Maintainers' preference: B. Evidence: the user's rule of 14 Dec that a `sec` item states attacker, control, boundary,
precondition and what was shown in its first lines (qubes-issues#11412); PROOF-RULES step 4 (README has head, versions,
commands, a 2-4 row table, regression result, what was not covered); the newest Fable-written proof READMEs in the
tracker (`proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts`) use this order with a grounds section and end
with the `Models used:` line; marmarta on desktop-linux-manager#362/#366 asks for live tests of existing behaviour, so
the "must keep working" list stays visible.

## Decisions

1. Option B.
2. Term: `net qube` everywhere (glossary term; the commit message uses it), not "firewall qube".
3. The result table has three columns (check, stock, with the commit). The stock-again run gets one sentence, because
   its cells repeated the stock column and a fourth column did not fit a phone.
4. Two verbatim excerpts in the visible text: check A, 8 s after expiry, stock and patched.
5. Corrections found while checking facts against the raw logs:
   - the 50 failing suite tests: the old text said "need loop devices and btrfs". The full output shows missing
     `mkfs.*` tools and a missing `create-snapshot` helper, and leftover directories in the second run.
   - the timer probe log is from the commit's earlier revision `8369478a` (same two non-test files).
   - `current-testing` had 4.3.54 and 4.3.55, not run live.
   - the journal of the patched run counts one `Traceback`; a new excerpt file shows it is from `qvm-appmenus`.
   - the swap command was `rpm -Uvh --oldpackage --replacepkgs`, the old text said `rpm -Uvh`.
   - what the sanitizer changed is listed completely (paths, container names, one warning text).
6. traces.md keeps its four folds and every command and log line. Comment lines and fold summaries are rewritten, and
   two notes explain the six-line excerpt of check 5 and the one traceback.

Chosen: B, with decisions 2 to 6.


## The author's answers to the previous round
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

# REV-999-PROOF round 2: answers (author Claude Fable 5.2)

Artifact: README.md of the proof folder for QubesOS/qubes-core-admin#999. All critics kept option B.

## openai/gpt-6.3-astra

Blocking
1. "The two files that qubesd runs are the same in both" compared the wrong pair. Fixed: "The patched package was
   built from an earlier revision of the 4.3.53 backport. The two changed files that qubesd runs have the same hashes
   in the tested backport and in the final one", with a direct link to backport-equivalence.txt.
2. "the next rule change replaced the stale entries" was more than the log shows. Fixed: "The runs did not establish
   what removes the stale rule on the stock package, or when. Regression check 1 below set a new temporary rule on the
   same qube, and after that rule expired QubesDB had only `drop`."
3. "All of this ran on the final commit". Fixed: "The comparison with main used the final commit and its parent ...
   The last two points name the other revisions they ran on. Every test run went through the repository's
   `./run-tests`" (checked: the release4.3 script calls `./run-tests` too).
4. "The runs did not restart qubesd after the disposable was created" was wrong (regression check 5 restarts it).
   Fixed: "The runs did not check whether the disposable kept its inherited rules across a later qubesd restart."

Non-blocking
- Title with two separate triggers. Fixed: "a temporary firewall rule outlasts its expiry after a qubesd restart or
  when a disposable inherits it".
- "10 minutes later", "a package that has the fix". Fixed: "In a separate run of the restart case with a 40 s rule,
  it was still there 10 minutes after expiry. With the patched package, ...".
- Repetitions. Fixed: the second statement of the disposable trigger and the second ICMP-only line are gone. The ICMP
  limit stays near the top, as this critic asked (Opus asked for the other place; the limit belongs to the security
  claim, so it stays with it).
- Polling window. Fixed: "from about 10 s before the expiry time to about 25 s after it".
- Addresses in Reproduce. Fixed: "These commands use the addresses that `test-work` and `test-up` had in the runs, so
  put in the ones on your system."
- Check 4 wording. Fixed as proposed.
- Coverage scope. Fixed: "every statement the commit adds to the two files that qubesd runs".
- Probe revision. Fixed: "On main the unit tests above ran on the final commit. A small timer probe on the real
  `Firewall` class ran on its earlier revision `8369478a`".
- Sanitizing wording. Fixed: "The published scripts call one test variant `run` instead of `arm`, and one warning text
  in them is reworded. These files are excerpts or summaries, and the other logs are complete:".
- Models line. Kept as one line (accepted S6 exception, recorded in the lane summary).

## anthropic/claude-opus-5-5

Blocking
1. The probe's link to the final commit was not in the folder. Fixed with a new file: `logs/probe-revision.txt` has
   the output of `git rev-parse` for both files in `8369478a` and `b9dea620` (same blobs) and of
   `git diff --stat 8369478a b9dea620` (only `qubes/tests/vm/mix/net.py`). The README links it. The probe log itself
   is not changed, because logs stay byte for byte.

Non-blocking
- Lead clause. Fixed as proposed.
- Precondition and Qube Settings. Fixed: "with `expire=` in `qvm-firewall` or with "Allow full access for" in Qube
  Settings" (label checked in qubes-manager `ui/settingsdlg.ui`; `apply_rules()` adds a rule with `expire`). "Not
  covered" still says that the Qube Settings path was not run.
- dom0 reboot. Fixed: "Going by the code, a dom0 reboot while the rule is pending should have the same effect. This
  was not run." (stock `load()` schedules no timer, and `qdb_entries()` only skips rules that are already expired).
- Purpose of check 5. Fixed: "The fix loads the firewall of each qube when qubesd starts, so such a file must not
  stop it."
- "patched package" everywhere. Fixed.
- Polling window, test bed count, ping output line, check 4 subject and tense. Fixed.
- Lowercase sentence starts. Fixed: "With black 26.12.0 all 134 files were already formatted"; "The main branch was
  not run live."
- Qube counts. Fixed: "In every run qubesd came up and `qvm-ls` answered." (the logs don't say why the third run
  listed one qube more).
- ICMP-only twice. Fixed, kept near the top (see above).
- Link label "hashes". Fixed: direct link to backport-equivalence.txt.
- `24149e27`. Fixed: "So does its cherry-pick onto the 4.3.55 tag (`24149e27`)."
- Models line. Fixed: patch review and text review are separate steps with their own models.
- backport-equivalence.txt full stops. Fixed for the "Built and tested live" line. The other line continues in the
  next line of the file and ends with a colon before the git output.
- Folding the forensic parts into `<details>`. Rejected in that form, shortened instead: the two whole-suite points
  are one point again, and the last section is shorter. The other two critics asked to keep these details visible
  (GPT: "The distinction between identical failing IDs and different exceptions matters more than a shorter suite
  summary"), the newest proof pages in the tracker use sections and no folds, and a fold inside a list item renders
  badly on GitHub.
- The two trade-off notes. No change needed beyond the fixes above.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. Line 7, file identity across branches and the link target. Fixed (same as GPT blocking 1), and the paragraph now
   keeps the two relations apart: "The two changed files that qubesd runs have the same hashes in the tested backport
   and in the final one. The backport adds and removes the same lines as the commit for main", linking
   backport-equivalence.txt.
2. Section lead of the unit tests overstated commit and runner. Fixed (same as GPT blocking 3), plus the runner:
   "Every test run went through `./run-tests` of its branch. On main that is pytest, called as in CI. On `release4.3`
   it is the unittest runner of the project." (checked in `run-tests` of both branches).
3. `49 warnings,` was missing inside the backticked suite summaries. Fixed: both strings are now the log lines up to
   `36 errors`, byte for byte. A scripted check now confirms that every backticked string of the README's prose occurs
   in the folder's logs or scripts, except code names and commands.

Non-blocking
- QubesDB syntax in backticks. Fixed: `action=accept proto=icmp`, `action=drop`, `action=drop proto=icmp` where the
  text quotes QubesDB, plain words elsewhere ("the drop rule", "the expired accept rule"). "Gone" now reads
  "`action=drop` was the only rule left there".
- Patched-package term and the 8 s window. Fixed: "With the patched package, the rule was gone at the first QubesDB
  sample after its expiry time, and no ping passed 8 s after it."
- Topology pronoun. Fixed: the test bed is a four-item list that names the net qube of each qube.
- Probe revision reference. Fixed (see Opus blocking 1): the sentence names `8369478a` and the final commit and links
  the new `logs/probe-revision.txt`.
- ICMP-only twice, nominalised trigger sentence. Fixed: stated once, and the repeated trigger sentence is gone.
- Repeated "qube" in the lead. Fixed: "while its net qube enforces the firewall from outside it".
- Heavy subjects, possessive, check 4 context. Fixed: "Neutral names replace those of ...", "The published scripts
  call one test variant `run` instead of `arm`", "In the stock logs, check 4 prints six journal lines under its
  count."
- Parallel openings and tense in the regression checks. Fixed: each item opens with a short name of the check, and
  every observation is in the past tense.
- Suite failures on main. Fixed with the numbers of the linked file: "On main, 37 are missing `mkfs` tools, 9 are
  test directories that already existed and 4 are a missing helper. With the commit, 46 are test directories that
  already existed and 4 are the missing helper." The text no longer says in which phase the tests fail.
- Tag names and "the backport". Fixed: `v4.3.53`, `v4.3.55`, "a second cherry-pick, `24149e27`", "the four files that
  the backport touches".
- traces.md omissions. Fixed: "quotes excerpts of the logs and says what it leaves out".

Changed files in this round: README.md, traces.md (the models line), backport-equivalence.txt (one full stop), new
`logs/probe-revision.txt`.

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



## Prose parts of traces.md (the fenced log output is verbatim and is not shown)
# Traces for QubesOS/qubes-core-admin#999
These four folds are excerpts of the logs behind [README.md](README.md), the test record of [QubesOS/qubes-core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999). They are cut from the files in `logs/`.
The qube names are the role names that README.md explains. Each fold starts with comment lines and the commands of the run. Lines that start with `#` or `#####` are notes. Everything else after the commands is log output.
Three things from the logs are left out here. One is the first output line of each run, which names the machine and its versions. The others are the end markers of the scripts and the line that black decorates with emoji. The third stock run and the QubesDB samples are only in `logs/live/`, and the whole-suite logs appear here only as their two summary lines.
<details><summary>Before (stock package, qubes-core-dom0 4.3.53-1): the expired rule is still in the net qube's QubesDB and pings pass, 8 s and 10 minutes after expiry</summary>
    [comment line in fold] # All qubes use the fedora-44-xfce template. test-up provides network and answers the pings.
    [comment line in fold] # test-fw is the net qube that enforces the rules, and its own net qube is test-up.
    [comment line in fold] # test-work and the disposable template test-dvm use test-fw as their net qube.
    [comment line in fold] # The complete script is logs/live/run.sh.
    [comment line in fold] # A: a running qube
    [comment line in fold] # B: a disposable created while its disposable template has the rule
    [comment line in fold] # The checks. Their output follows. <qube> is test-work in A and test-disp in B.
    [comment line in fold] # A again with expire=+40, checked 1, 5 and 10 minutes after the rule expired (logs/live/hold.sh)
</details>
<details><summary>After (patched package, 4.3.53-1.pr999): the rule is gone from the net qube's QubesDB at the first sample after its expiry time, and no ping passes</summary>
    [comment line in fold] # The same commands, after the script installed the patched package and restarted qubesd:
    [comment line in fold] # rpm -Uvh --oldpackage --replacepkgs /root/test999/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm
    [comment line in fold] # systemctl restart qubesd
</details>
<details><summary>Regression checks, before and after: expiry without a restart, permanent rules, qube restart, removed qubes, a firewall.xml that can't be loaded</summary>
In "still works 4" the stock run prints six journal lines under its count of three. They are the first six matches of a wider search (`Exception in callback|firewall save error|Error`), so two are app menu errors and only one of the three callback errors shows. All three are in the [journal excerpt](logs/live/journal-firewall-lines-1-before-stock.txt).
The journal summary of the patched run counts one `Traceback`. It is from `qvm-appmenus` for `test-bad`, whose connection was reset when the script restarted qubesd ([traceback excerpt](logs/live/journal-traceback-2-after-patched.txt)).
    [heading line in fold] ##### stock package, qubes-core-dom0 4.3.53-1
    [heading line in fold] ##### patched package, 4.3.53-1.pr999
</details>
<details><summary>Unit tests and lint on the final commit: its five tests fail on the code of main and pass with the commit, and black, pylint and mypy are clean</summary>
    [comment line in fold] # Fedora 41 container, Python 3.13.9, pytest 8.3.4. The tests run through the repository's ./run-tests, as in CI.
    [comment line in fold] # "base" is firewall.py and vm/mix/net.py from main under the tests of this commit, and "fix" is the commit.
    [comment line in fold] # Each other variant undoes or alters one piece of the change. "red" lists the tests that fail.
    [comment line in fold] # "working tree diff e3b0c44298fc1c14" is the hash of an empty diff: the tree under test is the commit itself.
    [comment line in fold] # whole suite: PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests
    [comment line in fold] # The summary line of main 54618967 comes first, then the one of this commit. Both logs list the same
    [comment line in fold] # 50 FAILED/ERROR test IDs, all storage and storage pool tests. logs/unit/full-suite-failure-reasons.txt has the exceptions.
    [comment line in fold] # lint, with the commands of the CI jobs lint, checks:pylint and mypy. "rev" is the commit.
</details>
Models used: finding by an unrecorded model, tests and verification by Claude Fable 5.2, patch by Claude Fable 5.2 after a draft by Claude Opus 5.5, patch review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, logs packaged by Gemini 4 Neon with the existing scripts, text by Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5.
Written with AI assistance.

## Prose lines of backport-equivalence.txt (git output follows them in the file)
Commit for main:       b9dea620aa5313c03e1ee24a959e08c4feabbf35 (parent: main 54618967645f712a6cab3f412b29584d8a2a75d1)
Backport to v4.3.53:   e48622683f81e0fec49b26fc9d0b382fb9570b6b = the same commit cherry-picked onto v4.3.53 (16d5a7333423497c0dcfd4ced50a69e958b0743b)
Built and tested live: 434fe072e932662154d4045b588f4cebc5211dba = the backport of the commit's earlier revision. One test file and the commit message differ from the line above (see below).

The cherry-pick had two conflicts. Both come from neighboring lines that differ on release4.3, and both were resolved by keeping both sides:
  qubes/vm/mix/net.py        release4.3 has has_firewall() right after the firewall property; the new handler follows it
  qubes/tests/vm/mix/net.py  release4.3 has no 'from unittest import mock' line and a shorter test_180_shutdown

Added and removed lines of each file, commit for main vs backport:
  identical  qubes/firewall.py  (21 added, 12 removed)
  identical  qubes/vm/mix/net.py  (11 added, 0 removed)
  identical  qubes/tests/firewall.py  (58 added, 2 removed)
  identical  qubes/tests/vm/mix/net.py  (21 added, 0 removed)

The package that was tested live was built from 434fe072. After the live runs one test was removed from
qubes/tests/vm/mix/net.py, another was renamed and one comment was reworded. The commit message was rewritten too

## Log excerpts for fact checking (files of the folder)

### logs/build/SHA256SUMS.txt
```
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
84e0771435cfae299411668211784dad859192a4487e589b6fa1af49f973c6d9  pr999/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm
5c070481566ee67a844b23d95dfccd4b3ca2cea32732ccb605a14d21deaff5af  ctl/qubes-core-dom0-4.3.53-1.ctl.fc41.noarch.rpm

pr999 built from 434fe072e932662154d4045b588f4cebc5211dba
ctl built from 47acef6a682b89d51be99dbdfc6504ac4c5be3e9
```


### logs/build/compare-rpms.txt
```
files: official 625, control build 625, patched build 625
--- official vs control build: paths only in one of them
(end)
--- official vs control build: same path, different content, by kind
      1 man page
    250 pyc (compiled Python)
--- official vs control build: Python sources that differ
none
--- official vs control build: other files that differ (not .pyc)
/usr/share/man/man1/qubesd-query.1.gz
(end)
--- control build vs patched build: paths only in one of them
(end)
--- control build vs patched build: files that differ, without the compiled .pyc files
/usr/lib/python3.13/site-packages/qubes/firewall.py
/usr/lib/python3.13/site-packages/qubes/tests/firewall.py
/usr/lib/python3.13/site-packages/qubes/tests/vm/mix/net.py
/usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
(and 250 .pyc files)
--- signatures (Qubes 4.3 key imported)
stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
ctl/qubes-core-dom0-4.3.53-1.ctl.fc41.noarch.rpm: digests OK
pr999/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm: digests OK
```


### logs/build/repo-check.txt
```
$ python3 repo-check.py   (which qubes-core-dom0 versions the R4.3 dom0 repositories carry)
2026-12-14T13:42:57Z
current -> ['4.3.49-1.fc41', '4.3.50-1.fc41', '4.3.51-1.fc41', '4.3.53-1.fc41']
security-testing -> no qubes-core-dom0
current-testing -> ['4.3.51-1.fc41', '4.3.53-1.fc41', '4.3.54-1.fc41', '4.3.55-1.fc41']
```


### logs/live/package-swaps.txt
```
=== run start 2026-12-14T13:24:45Z host dom0
/root/test999/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
/root/test999/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm: digests OK
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  /root/test999/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
84e0771435cfae299411668211784dad859192a4487e589b6fa1af49f973c6d9  /root/test999/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm
rpm -V before: 1 lines: .M.......    /var/run/qubes;

### test bed: test-up (server, provides network) <- test-fw (runs qubes-firewall) <- test-work, test-dvm (disposable template)  [2026-12-14T13:24:45Z]
    server ip 10.137.0.11; test-fw: qubes-core-agent-networking-4.3.48-1.fc44.noarch active 
run stock-before done 2026-12-14T13:29:21Z
[swap] 2026-12-14T13:29:21Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
[swap] /root/test999/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm: digests OK
[swap] qubes-core-dom0-4.3.53-1.fc41         ########################################
[swap] 2026-12-14T13:29:25Z after:  qubes-core-dom0-4.3.53-1.pr999.fc41.noarch, qubesd active
[swap] Python files that differ from the stock package:
[swap]   ./firewall.py
[swap]   ./tests/firewall.py
[swap]   ./tests/vm/mix/net.py
[swap]   ./vm/mix/net.py
[swap] 2026-12-14T13:33:57Z before: qubes-core-dom0-4.3.53-1.pr999.fc41.noarch
[swap] /root/test999/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
[swap] qubes-core-dom0-4.3.53-1.pr999.fc41   ########################################
[swap] 2026-12-14T13:34:01Z after:  qubes-core-dom0-4.3.53-1.fc41.noarch, qubesd active
[swap] all 125 Python files of the package are the stock ones again
[swap] rpm -V qubes-core-dom0: same as before the swap (1 lines)
run patched done 2026-12-14T13:34:01Z
run stock-after done 2026-12-14T13:38:34Z

### cleanup  [2026-12-14T13:38:34Z]
qubes left: 0
package: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd active
=== RUN-FINISHED 2026-12-14T13:38:48Z
```


### logs/unit/patch-coverage.txt
```
losetup: /tmp/tmp.Bd88ih925M: failed to set up loop device: No such file or directory
70 passed, 1 skipped, 2 xfailed, 5 warnings in 12.83s
qubes/firewall.py: 21 added lines, 12 of them statements, executed 12, not executed none
qubes/vm/mix/net.py: 11 added lines, 6 of them statements, executed 6, not executed none
```


### logs/unit/release43.txt
```
===== bp4353: e48622683f81e0fec49b26fc9d0b382fb9570b6b firewall: schedule rule expiry on load and clone on v4.3.53 (version 4.3.53)
--- with the change
Ran 75 tests in 12.738s
OK (skipped=1, expected failures=2)
--- the change's tests on unchanged code (16d5a7333423497c0dcfd4ced50a69e958b0743b)
FAIL: qubes.tests.firewall/TC_10_Firewall/test_006_auto_expire_rules
FAIL: qubes.tests.firewall/TC_10_Firewall/test_008_load_auto_expire_rules
FAIL: qubes.tests.firewall/TC_10_Firewall/test_009_clone_auto_expire_rules
FAIL: qubes.tests.firewall/TC_10_Firewall/test_010_auto_expire_removed_vm
FAIL: qubes.tests.vm.mix.net/TC_00_NetVMMixin/test_190_domain_load_firewall_broken
Ran 75 tests in 11.437s
FAILED (failures=5, skipped=1, expected failures=2)
tree clean again: 0 changed files
===== bp43head: 24149e271930dc43baf57df0d4cc589774da518c firewall: schedule rule expiry on load and clone on v4.3.55 (version 4.3.55)
--- with the change
Ran 76 tests in 12.360s
OK (skipped=1, expected failures=2)
--- the change's tests on unchanged code (d092db8bd99f77b08eefa6e63e39b3313c26db34)
FAIL: qubes.tests.firewall/TC_10_Firewall/test_006_auto_expire_rules
FAIL: qubes.tests.firewall/TC_10_Firewall/test_008_load_auto_expire_rules
FAIL: qubes.tests.firewall/TC_10_Firewall/test_009_clone_auto_expire_rules
FAIL: qubes.tests.firewall/TC_10_Firewall/test_010_auto_expire_removed_vm
FAIL: qubes.tests.vm.mix.net/TC_00_NetVMMixin/test_190_domain_load_firewall_broken
Ran 76 tests in 11.886s
FAILED (failures=5, skipped=1, expected failures=2)
tree clean again: 0 changed files
RELEASE43-DONE
```


### logs/stack-1036.txt
```
revision:            b9dea620aa5313c03e1ee24a959e08c4feabbf35 firewall: schedule rule expiry on load and clone
#1036 as submitted:  d3b9831115ef7250acb06b605d02b08b7bd5ad29 api/internal: drop expired firewall rules on resume  (parent e4f81ba1)
#1036 on revision:   ac0d5a4d49cd2ec3aeea748245b02004b083220c api/internal: drop expired firewall rules on resume  (parent b9dea620)
#1036 on main:       624b6cc2a52fde631551e6929f5ea1d4b9b1ad0e api/internal: drop expired firewall rules on resume  (parent 54618967)
patch-id as submitted / on the revision / on main:
65ebf86514f3046aaddb726e9c74404ed779065d
65ebf86514f3046aaddb726e9c74404ed779065d
65ebf86514f3046aaddb726e9c74404ed779065d
git apply --check of the PR's diff: on the revision: ok; on main: ok
===== stack1036: ./run-tests -q qubes/tests/api_internal.py qubes/tests/firewall.py qubes/tests/vm/mix/net.py
losetup: /tmp/tmp.Mj1w2eN2KF: failed to set up loop device: No such file or directory
75 passed, 1 skipped, 2 xfailed, 5 warnings in 12.63s
===== stack1036: #1036's own test, from a run of its whole module
losetup: /tmp/tmp.EzhC2C5gdr: failed to set up loop device: No such file or directory
qubes/tests/api_internal.py::TC_00_API_Misc::test_001_suspend_post PASSED [ 40%]
qubes/tests/api_internal.py::TC_00_API_Misc::test_002_suspend_post_expire_firewall_rules PASSED [ 60%]
========================= 5 passed, 1 warning in 0.40s =========================
===== main1036: ./run-tests -q qubes/tests/api_internal.py qubes/tests/firewall.py qubes/tests/vm/mix/net.py
losetup: /tmp/tmp.X91JwQFXSj: failed to set up loop device: No such file or directory
71 passed, 1 skipped, 2 xfailed, 5 warnings in 12.49s
===== main1036: #1036's own test, from a run of its whole module
losetup: /tmp/tmp.afW0wDE06d: failed to set up loop device: No such file or directory
qubes/tests/api_internal.py::TC_00_API_Misc::test_001_suspend_post PASSED [ 40%]
qubes/tests/api_internal.py::TC_00_API_Misc::test_002_suspend_post_expire_firewall_rules PASSED [ 60%]
========================= 5 passed, 1 warning in 0.54s =========================
STACK-DONE
```


### logs/unit/revert-check-summary.txt
```
base commit (origin/main): 54618967645f712a6cab3f412b29584d8a2a75d1
branch tree under test:  b9dea620aa5313c03e1ee24a959e08c4feabbf35 + working tree diff e3b0c44298fc1c14
== base: main's firewall.py and vm/mix/net.py under the branch's tests
   exit=1  5 failed, 65 passed, 1 skipped, 2 xfailed, 5 warnings in 10.99s
   red: test_006_auto_expire_rules, test_008_load_auto_expire_rules, test_009_clone_auto_expire_rules, test_010_auto_expire_removed_vm, test_190_domain_load_firewall_broken
== fix: the branch as it is
   exit=0  70 passed, 1 skipped, 2 xfailed, 5 warnings in 12.26s
   red: none
== no-load-schedule: load() does not schedule the timer
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 12.34s
   red: test_008_load_auto_expire_rules
== no-clone-schedule: clone() does not schedule the timer
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 11.63s
   red: test_009_clone_auto_expire_rules
== no-removed-check: _expire_rules() does not check that the qube still exists
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 12.54s
   red: test_010_auto_expire_removed_vm
== reload-in-timer: _expire_rules() reloads firewall.xml first, as on main
   exit=1  2 failed, 68 passed, 1 skipped, 2 xfailed, 5 warnings in 11.15s
   red: test_008_load_auto_expire_rules, test_009_clone_auto_expire_rules
== no-purge: save() skips expired rules in the file but keeps them in self.rules, as on main
   exit=1  19 failed, 51 passed, 1 skipped, 2 xfailed, 5 warnings, 3 errors in 13.20s
   red: test_006_auto_expire_rules, test_006_auto_expire_rules (error), test_007_load_v2_empty_dsthost, test_008_load_auto_expire_rules, test_008_load_auto_expire_rules (error), test_009_clone_auto_expire_rules, test_009_clone_auto_expire_rules (error), test_0
== future-only: the timer is scheduled only for rules that have not expired yet
   exit=1  2 failed, 68 passed, 1 skipped, 2 xfailed, 5 warnings in 10.39s
   red: test_008_load_auto_expire_rules, test_009_clone_auto_expire_rules
== no-domain-load: no domain-load handler
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 11.30s
   red: test_190_domain_load_firewall_broken
== domain-load-raises: the domain-load handler lets a load error through
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 11.38s
   red: test_190_domain_load_firewall_broken
== domain-load-defaults: the domain-load handler falls back to the default rules when firewall.xml cannot be loaded
   exit=1  1 failed, 69 passed, 1 skipped, 2 xfailed, 5 warnings in 11.71s
   red: test_190_domain_load_firewall_broken
RUNS-DONE
```


### logs/lint/lint-branch.txt
```
===== run rev: b9dea620aa5313c03e1ee24a959e08c4feabbf35 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
All done! ✨ 🍰 ✨
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
Success: no issues found in 63 source files
LINT-DONE rev
```


### logs/unit/full-suite-failure-reasons.txt
```
The exception lines of the failing tests in the full pytest output of the two whole-suite runs, counted.
$ grep -E '^E +[A-Za-z_.]+(Error|Exception): ' <full output> | sed 's/^E *//' | sort | uniq -c | sort -rn

== main
# run main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 355.16s (0:05:55)
50 FAILED/ERROR lines, 50 exception lines
     13 FileNotFoundError: [Errno 2] No such file or directory: 'mkfs.btrfs'
     12 FileNotFoundError: [Errno 2] No such file or directory: 'mkfs.ext4'
     12 FileNotFoundError: [Errno 2] No such file or directory: 'mkfs.xfs'
      6 FileExistsError: [Errno 17] File exists: '/var/tmp/test-reflink-units-on-btrfs'
      4 FileNotFoundError: [Errno 2] No such file or directory: '/usr/lib/qubes/create-snapshot'
      3 FileExistsError: [Errno 17] File exists: '/var/tmp/test-varlibqubes'

== the commit
# run rev: b9dea620aa5313c03e1ee24a959e08c4feabbf35 dirty=0
14 failed, 1076 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 320.61s (0:05:20)
50 FAILED/ERROR lines, 50 exception lines
     18 FileExistsError: [Errno 17] File exists: '/var/tmp/test-reflink-units-on-btrfs'
     12 FileExistsError: [Errno 17] File exists: '/var/tmp/test-reflink-units-on-ext4'
     12 FileExistsError: [Errno 17] File exists: '/var/tmp/test-reflink-units-on-xfs'
      4 FileExistsError: [Errno 17] File exists: '/var/tmp/test-varlibqubes'
      4 FileNotFoundError: [Errno 2] No such file or directory: '/usr/lib/qubes/create-snapshot'
```


### logs/probe-revision.txt
```
The timer probe (probe-semantics.txt) ran on 8369478a, the earlier revision of the commit. These git commands compare
that revision with the final commit b9dea620. Run on 2026-12-14 in the checkout that holds both.

$ git rev-parse 8369478a b9dea620
8369478a128421e5a2371509d23d2b4cfd92de24
b9dea620aa5313c03e1ee24a959e08c4feabbf35

$ git rev-parse 8369478a:qubes/firewall.py b9dea620:qubes/firewall.py
32a3084adb8a3b4f11d39eadb2eaa6c98b6984fa
32a3084adb8a3b4f11d39eadb2eaa6c98b6984fa

$ git rev-parse 8369478a:qubes/vm/mix/net.py b9dea620:qubes/vm/mix/net.py
4b7b0243b0a49ff74766181740c30c81c702e410
4b7b0243b0a49ff74766181740c30c81c702e410

$ git diff --stat 8369478a b9dea620
 qubes/tests/vm/mix/net.py | 9 ++-------
 1 file changed, 2 insertions(+), 7 deletions(-)
```


### logs/unit/release43.sh
```
#!/bin/bash
# The commit backported to release4.3: on the v4.3.53 tag (the package that was tested live) and on the release4.3
# head. For each: the touched test modules with the change, and with the change's tests on unchanged code.
# usage: release43.sh (on the host; tests run in the Fedora 41 container with release4.3's ./run-tests, which uses qubes.tests.run)
set -u
W=/work
C=fc41-b
run() { podman exec -w /w/$1 -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C \
  timeout 900 ./run-tests qubes.tests.firewall qubes.tests.vm.mix.net 2>&1 | grep -E '^(FAIL|ERROR): |^Ran |^OK|^FAILED'; }
for wt in bp4353 bp43head; do
  base=$(git -C $W/$wt rev-parse HEAD~1)
  echo "===== $wt: $(git -C $W/$wt log -1 --format='%H %s') on $(git -C $W/$wt describe --tags --always HEAD~1) (version $(git -C $W/$wt show HEAD:version))"
  echo "--- with the change"; run $wt
  echo "--- the change's tests on unchanged code ($base)"
  git -C $W/$wt show $base:qubes/firewall.py > $W/$wt/qubes/firewall.py
  git -C $W/$wt show $base:qubes/vm/mix/net.py > $W/$wt/qubes/vm/mix/net.py
  run $wt
  git -C $W/$wt checkout -q -- qubes/firewall.py qubes/vm/mix/net.py
  rm -rf $W/$wt/test-packages/qubes.egg-info $W/$wt/.coverage
  echo "tree clean again: $(git -C $W/$wt status --short | wc -l) changed files"
done
echo RELEASE43-DONE
```


### logs/live/journal-firewall-lines-2-after-patched.txt
```
2026-12-14T13:33:50+00:00 dom0 qubesd[309824]: WARNING: vm.test-bad: Cannot load firewall: Unsupported firewall.xml version: 3
```


### logs/live/1-before-stock.txt
```

### run stock-before  [2026-12-14T13:24:47Z]
    host dom0, KSM run=0, Qubes release 4.3.2 (R4.3), xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64
    qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch python3-3.13.9-1.fc41.x86_64 
    f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
    9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
    1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
    bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py

### A: running qube, rules: accept icmp for 100 s, then drop  [2026-12-14T13:24:48Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +99s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### restart qubesd  [2026-12-14T13:24:50Z]
    qubesd: active, started Mon 2026-12-14 13:24:51 UTC

### A: after the restart, 97 s before the rule expires (it must still apply)  [2026-12-14T13:24:51Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +96s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### B: disposable template with accept icmp for 150 s, then drop; a named disposable is created from it  [2026-12-14T13:24:53Z]
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +148s   -
    1   drop    -     -         -        -               -          -       -
    disposable running, 141 s before the rule expires
    QubesDB of test-fw, /qubes-firewall/10.138.25.49/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### A: 8 s after the rule expired (qubesd was restarted 97 s before that)  [2026-12-14T13:26:36Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### B: 8 s after the rule expired  [2026-12-14T13:27:31Z]
  disposable template:
    $ qvm-firewall test-dvm list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
  disposable:
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.138.25.49/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### when the accept rule left the net qube's QubesDB (polled from dom0 every 0.2 s)  [2026-12-14T13:27:49Z]
  A (test-work, expiry 13:26:28):
    147 samples from -9.3 s to +24.8 s around the expiry time
    accept rule STILL in the net qube's QubesDB at the last sample, +24.8 s after its expiry time
  B (test-disp, expiry 13:27:23):
    149 samples from -9.9 s to +25.0 s around the expiry time
    accept rule STILL in the net qube's QubesDB at the last sample, +25.0 s after its expiry time

### still works 1: a temporary rule without any restart ends on time (accept icmp for 20 s, then drop)  [2026-12-14T13:27:49Z]
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
    6 s after expiry:
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 2: permanent rules apply at once (drop icmp first, then reset to the default accept)  [2026-12-14T13:28:17Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     icmp      -        -               -          -       -
    1   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### still works 3: a qube gets its rules when it starts (drop icmp, accept; qube restarted)  [2026-12-14T13:28:21Z]
    restarted test-work
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop proto=icmp
      0001 = action=accept
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 4: qubes removed while a temporary rule is pending (25 s): one plain qube, one disposable  [2026-12-14T13:28:32Z]
    removed test-gone and test-gone2
    qubesd journal since the removal: 'Exception in callback' lines: 3
      2026-12-14T13:28:35+00:00 dom0 qubes.UpdateAppMenusFor+test-gone2-dom0[290027]: FileExistsError: [Errno 17] File exists: '/home/user/.local/share/qubes-appmenus/test-gone2/apps.icons'
      2026-12-14T13:28:35+00:00 dom0 qubesd[279895]: ERROR: Failed to update appmenus for 'test-gone2' in 'dom0': Traceback (most recent call last):_  File "/usr/bin/qvm-appmenus", line 33, in <mod
      2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: vm.test-gone: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'
      2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: ERROR: Exception in callback Firewall._expire_rules()
      2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'
      2026-12-14T13:28:59+00:00 dom0 qubesd[279895]: qubes.exc.QubesException: firewall save error: [Errno 2] No such file or directory: '/var/lib/qubes/appvms/test-gone/firewall.xml~541453w4'

### still works 5: qubesd starts with a qube whose firewall.xml it cannot load  [2026-12-14T13:29:12Z]

### restart qubesd  [2026-12-14T13:29:13Z]
    qubesd: active, started Mon 2026-12-14 13:29:14 UTC
    qvm-ls answers: 19 qubes listed
    $ qvm-firewall test-bad list
    Error: Unsupported firewall.xml version: 3
    exit code 1
    journal since the restart, lines about the firewall of test-bad:
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### qubesd journal of this run  [2026-12-14T13:29:21Z]
    607 lines; Traceback: 10; 'Exception in callback': 3; 'Task was destroyed': 0; 'firewall save error': 6; 'Cannot load firewall': 0
    package at the end of the run: qubes-core-dom0-4.3.53-1.fc41.noarch

### end of run stock-before  [2026-12-14T13:29:21Z]
```


### logs/live/2-after-patched.txt
```

### run patched  [2026-12-14T13:29:25Z]
    host dom0, KSM run=0, Qubes release 4.3.2 (R4.3), xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64
    qubes-core-dom0-4.3.53-1.pr999.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch python3-3.13.9-1.fc41.x86_64 
    1bb4a211ca335f083dcc42d14e50d3bfc70677d878a4bd1b3c4b3ce8896202d1  firewall.py
    df234882500abb6eeff278f5b3a25ebe949473430c17fd7fe8392202ab408638  vm/mix/net.py
    1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
    bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py

### A: running qube, rules: accept icmp for 100 s, then drop  [2026-12-14T13:29:25Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +99s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### restart qubesd  [2026-12-14T13:29:28Z]
    qubesd: active, started Mon 2026-12-14 13:29:28 UTC

### A: after the restart, 97 s before the rule expires (it must still apply)  [2026-12-14T13:29:28Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +96s    -
    1   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### B: disposable template with accept icmp for 150 s, then drop; a named disposable is created from it  [2026-12-14T13:29:30Z]
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     icmp      -        -               -          +148s   -
    1   drop    -     -         -        -               -          -       -
    disposable running, 141 s before the rule expires
    QubesDB of test-fw, /qubes-firewall/10.138.27.208/ (read in test-fw):
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### A: 8 s after the rule expired (qubesd was restarted 97 s before that)  [2026-12-14T13:31:13Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### B: 8 s after the rule expired  [2026-12-14T13:32:08Z]
  disposable template:
    $ qvm-firewall test-dvm list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
  disposable:
    $ qvm-firewall test-disp list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     -         -        -               -          -       -
    QubesDB of test-fw, /qubes-firewall/10.138.27.208/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-disp -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### when the accept rule left the net qube's QubesDB (polled from dom0 every 0.2 s)  [2026-12-14T13:32:26Z]
  A (test-work, expiry 13:31:05):
    149 samples from -9.9 s to +25.0 s around the expiry time
    accept rule last seen -0.22 s, first gone +0.02 s relative to its expiry time
  B (test-disp, expiry 13:32:00):
    146 samples from -9.5 s to +25.0 s around the expiry time
    accept rule last seen -0.15 s, first gone +0.09 s relative to its expiry time

### still works 1: a temporary rule without any restart ends on time (accept icmp for 20 s, then drop)  [2026-12-14T13:32:26Z]
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
    6 s after expiry:
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 2: permanent rules apply at once (drop icmp first, then reset to the default accept)  [2026-12-14T13:32:53Z]
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   drop    -     icmp      -        -               -          -       -
    1   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### still works 3: a qube gets its rules when it starts (drop icmp, accept; qube restarted)  [2026-12-14T13:32:57Z]
    restarted test-work
    QubesDB of test-fw, /qubes-firewall/10.137.0.15/ (read in test-fw):
      0000 = action=drop proto=icmp
      0001 = action=accept
      policy = drop
    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0

### still works 4: qubes removed while a temporary rule is pending (25 s): one plain qube, one disposable  [2026-12-14T13:33:09Z]
    removed test-gone and test-gone2
    qubesd journal since the removal: 'Exception in callback' lines: 0

### still works 5: qubesd starts with a qube whose firewall.xml it cannot load  [2026-12-14T13:33:48Z]

### restart qubesd  [2026-12-14T13:33:49Z]
    qubesd: active, started Mon 2026-12-14 13:33:50 UTC
    qvm-ls answers: 19 qubes listed
    $ qvm-firewall test-bad list
    Error: Unsupported firewall.xml version: 3
    exit code 1
    journal since the restart, lines about the firewall of test-bad:
      2026-12-14T13:33:50+00:00 dom0 qubesd[309824]: WARNING: vm.test-bad: Cannot load firewall: Unsupported firewall.xml version: 3
    $ qvm-firewall test-work list
    NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
    0   accept  -     -         -        -               -          -       -
    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3

### qubesd journal of this run  [2026-12-14T13:33:57Z]
    534 lines; Traceback: 1; 'Exception in callback': 0; 'Task was destroyed': 0; 'firewall save error': 0; 'Cannot load firewall': 1
    package at the end of the run: qubes-core-dom0-4.3.53-1.pr999.fc41.noarch

### end of run patched  [2026-12-14T13:33:57Z]
```


### logs/live/3-stock-again.txt (key lines)
```
2:### run stock-after  [2026-12-14T13:34:01Z]
10:### A: running qube, rules: accept icmp for 100 s, then drop  [2026-12-14T13:34:01Z]
16:      0000 = action=accept proto=icmp
19:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
21:### restart qubesd  [2026-12-14T13:34:04Z]
24:### A: after the restart, 97 s before the rule expires (it must still apply)  [2026-12-14T13:34:05Z]
30:      0000 = action=accept proto=icmp
33:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
35:### B: disposable template with accept icmp for 150 s, then drop; a named disposable is created from it  [2026-12-14T13:34:07Z]
42:      0000 = action=accept proto=icmp
45:    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
47:### A: 8 s after the rule expired (qubesd was restarted 97 s before that)  [2026-12-14T13:35:50Z]
52:      0000 = action=accept proto=icmp
55:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
57:### B: 8 s after the rule expired  [2026-12-14T13:36:45Z]
67:      0000 = action=accept proto=icmp
70:    PING test-disp -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
72:### when the accept rule left the net qube's QubesDB (polled from dom0 every 0.2 s)  [2026-12-14T13:37:03Z]
75:    accept rule STILL in the net qube's QubesDB at the last sample, +24.8 s after its expiry time
78:    accept rule STILL in the net qube's QubesDB at the last sample, +25.0 s after its expiry time
80:### still works 1: a temporary rule without any restart ends on time (accept icmp for 20 s, then drop)  [2026-12-14T13:37:03Z]
81:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
84:      0000 = action=drop
86:    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
88:### still works 2: permanent rules apply at once (drop icmp first, then reset to the default accept)  [2026-12-14T13:37:30Z]
93:    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
94:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
96:### still works 3: a qube gets its rules when it starts (drop icmp, accept; qube restarted)  [2026-12-14T13:37:34Z]
99:      0000 = action=drop proto=icmp
102:    PING test-work -> 10.137.0.11: 3 sent, 0 received, echo requests that left test-fw: 0
104:### still works 4: qubes removed while a temporary rule is pending (25 s): one plain qube, one disposable  [2026-12-14T13:37:45Z]
114:### still works 5: qubesd starts with a qube whose firewall.xml it cannot load  [2026-12-14T13:38:25Z]
116:### restart qubesd  [2026-12-14T13:38:27Z]
118:    qvm-ls answers: 20 qubes listed
126:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
128:### qubesd journal of this run  [2026-12-14T13:38:34Z]
129:    712 lines; Traceback: 9; 'Exception in callback': 3; 'Task was destroyed': 0; 'firewall save error': 6; 'Cannot load firewall': 0
132:### end of run stock-after  [2026-12-14T13:38:34Z]
```


### logs/live/4-stock-10-minutes.txt (key lines)
```
3:### test bed: test-up (server, provides network) <- test-fw (runs qubes-firewall) <- test-work, test-dvm (disposable template)  [2026-12-14T13:39:47Z]
6:### run stock-hold  [2026-12-14T13:40:14Z]
14:### running qube, rules: accept icmp for 40 s, then drop  [2026-12-14T13:40:14Z]
20:      0000 = action=accept proto=icmp
23:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
25:### restart qubesd  [2026-12-14T13:40:17Z]
27:    qubesd was restarted 37 s before the rule expires
29:### 60 s after the rule expired  [2026-12-14T13:41:54Z]
34:      0000 = action=accept proto=icmp
37:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
39:### 300 s after the rule expired  [2026-12-14T13:45:54Z]
44:      0000 = action=accept proto=icmp
47:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
49:### 600 s after the rule expired  [2026-12-14T13:50:54Z]
54:      0000 = action=accept proto=icmp
57:    PING test-work -> 10.137.0.11: 3 sent, 3 received, echo requests that left test-fw: 3
59:### cleanup  [2026-12-14T13:50:57Z]
```


### logs/live/journal-traceback-2-after-patched.txt (first 4 and last 2 of 32 lines)
```
2026-12-14T13:33:49+00:00 dom0 systemd[1]: Stopping qubesd.service - Qubes OS daemon...
2026-12-14T13:33:49+00:00 dom0 qubesd[294671]: caught SIGTERM, exiting
2026-12-14T13:33:49+00:00 dom0 qubes.UpdateAppMenusFor+test-bad-dom0[309627]: Traceback (most recent call last):
2026-12-14T13:33:49+00:00 dom0 qubes.UpdateAppMenusFor+test-bad-dom0[309627]:   File "/usr/bin/qvm-appmenus", line 33, in <module>
...
2026-12-14T13:33:49+00:00 dom0 qubes.UpdateAppMenusFor+test-bad-dom0[309627]:            ~~~~~~~~~~~~~~~~~~~~^^^
2026-12-14T13:33:49+00:00 dom0 qubes.UpdateAppMenusFor+test-bad-dom0[309627]: ConnectionResetError: [Errno 104] Connection reset by peer
```


### logs/unit/full-suite-main.txt (head, summary; the file also has 50 FAILED/ERROR lines)
```
# run main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 355.16s (0:05:55)
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_002_copy_file_shrink
...
```


### logs/unit/full-suite-branch.txt (head, summary; the file also has 50 FAILED/ERROR lines)
```
# run rev: b9dea620aa5313c03e1ee24a959e08c4feabbf35 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
14 failed, 1076 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 320.61s (0:05:20)
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_002_copy_file_shrink
...
```


The sorted FAILED/ERROR lines of the two published suite logs are identical (checked with diff).

### logs/probe-semantics.txt (section heads)
```
1:================ main (54618967645f712a6cab3f412b29584d8a2a75d1)
4:--- exceptions raised by Firewall(vm) for damaged files
15:--- a rule expiring in 2 s: save(), then load() in a second object (qubesd restart)
23:--- clone with a rule expiring in 2 s, qube without firewall.xml (disposable)
27:--- removed qube: timer fires, nothing happens
29:================ rev (8369478a128421e5a2371509d23d2b4cfd92de24)
32:--- exceptions raised by Firewall(vm) for damaged files
43:--- a rule expiring in 2 s: save(), then load() in a second object (qubesd restart)
51:--- clone with a rule expiring in 2 s, qube without firewall.xml (disposable)
55:--- removed qube: timer fires, nothing happens
```


### Facts checked outside the folder by the author
- run-tests: on main it runs 'python -m coverage run ... -m pytest', at v4.3.53 '... -m qubes.tests.run' (unittest); .gitlab-ci.yml calls ./run-tests on both.
- qubes-manager ui/settingsdlg.ui has the option label 'Allow full access for ' (minutes follow); firewall.py apply_rules() then adds an accept rule with expire=now+minutes*60.
- stock qubes/firewall.py (v4.3.53): only save() calls loop.call_later(..., self._expire_rules); load() schedules nothing; qdb_entries() skips only rules that are already expired when it is called.
- check 4 in run.sh: test-gone gets its own 25 s rule; test-gone2 is created from test-dvm while test-dvm has a 25 s rule.
- main (54618967) has version 4.4.1; v4.3.55 was the head of release4.3 on 14 Dec 2026; at v4.3.53 (commit 16d5a733) rpm_spec/core-dom0.spec.in line 207 is '%systemd_postun_with_restart qubesd.service' and qubes/vm/dispvm.py line 397 is 'self.firewall.clone(template.firewall)' inside DispVM.__init__.
- git cat-file -t: 47acef6a is a tag object (v4.3.53), 16d5a733 the commit it points to.
- qubes-core-admin-client: qvm-firewall and Qube Settings (qubes-manager firewall.py, 'vm.firewall.rules = rules') both go through Firewall.save_rules(), which calls admin.vm.firewall.Set.
- the sanitizer (re-run on the raw logs, output identical to the published files) changes: qube name prefix, host name, boot ID, test directory path, lock and swap-log paths, container names and work directory, the word arm -> run, one warning text; it drops no line.
- the disposable's address in the three runs: 10.138.25.49, 10.138.27.208, 10.138.23.249.
- model records (lane summary of the rework): tests, live run and patch by Claude Fable 5.2; patch written after reading a Claude Opus 5.5 draft; shape review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; the logs were packaged by a Gemini 4 Neon session that ran the unchanged scripts; the finding model is not recorded; this README was reviewed in round 1 by GPT 6.3 Astra, Gemini 4 Carbon and Claude Opus 5.5 and in round 2 by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5.
