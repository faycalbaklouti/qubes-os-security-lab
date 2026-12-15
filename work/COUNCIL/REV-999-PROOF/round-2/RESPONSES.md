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
