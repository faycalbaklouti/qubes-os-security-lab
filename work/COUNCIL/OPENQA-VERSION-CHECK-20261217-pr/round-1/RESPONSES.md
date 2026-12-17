# Round 1 responses (plan), author anthropic/claude-opus-5-5

Critic: openai/gpt-6.3-astra (3 blocking, 8 non-blocking).

## Blocking

B1. Two jobs counted twice. Accepted, fixed in PLAN.md. Deduplicated by job ID: 35 jobs (29 weekly 64bit system_tests_update runs from 20 Aug to 17 Dec, plus the hw1, hw7 and hw13 runs of 10 and 17 Dec). Option 1 flags 35 of 35; option 2 passes 24 (all 64bit runs 20 Aug to 12 Nov) and flags 11 (5 64bit runs from 19 Nov plus the 6 hardware runs), every time core-admin-client and nothing else.

B2. An incomplete list can pass without checking anything. Accepted, fixed in the owner (the new module, the only code that reads the list for this purpose). `upload_packages_versions` writes `<qube>: failed` and stops listing templates; the module now dies on such a line, naming the qube, and dies when no mapped component was found in two or more qubes (empty file, dom0-only file). No requirement that every component exists in every qube. Both cases go into the replay runs.

B3. The three arms do not share one input. Accepted. Arms with job 209510's list throughout: base (origin/main b80457c, variable unknown, main.pm schedules the normal boot path: no check exists, recorded as the schedule and, in the private openQA instance, as the job result), branch (new job fails in check_packages_versions naming core-admin-client), branch with the commit reverted (same as base). Job 204519's list runs separately as the clean control on the branch. The "before" observable on the real system is also recorded: system_tests_update 209510 passed on openqa.qubes-os.org and no job failed on the skew itself.

## Non-blocking

N1. Keep A, document variable, parent dependency and null backend in README; check what main.pm still schedules for the child. Accepted. With only CHECK_PACKAGES_VERSIONS set, main.pm's later blocks are all gated on variables the job doesn't set, except shutdown.pm, which does nothing without STORE_HDD_1/PUBLISH_HDD_1 or generalhw; the schedule harness prints the full list to prove it.

N2. Name the real owner of the parser, utils/lib/openqa_api.py PackageName and get_update_issues, and explain the Perl reader. Accepted, PLAN.md corrected. The module runs inside os-autoinst (Perl) on the worker; openqa_api.py imports sqlalchemy and requests at load time, so reusing it would add Python dependencies to every worker. The JSON mapping and its first-entry rule for list values are reused as is; the reporting tool is not touched.

N3. Keep component grouping, exercise a mismatch between differently named packages. Accepted. The replay adds one synthetic file (job 204519's list with only qubes-split-ssh-dom0 bumped), labelled as synthetic, which must flag app-linux-split-ssh; option 3 would pass it.

N4. Precise scope of the exclusions and of the parsing. Accepted. The exclusion stays exactly kernel and xen-libs outside dom0; coinstalled dom0 kernels are kept as a set. Wording changed to "The check does not parse pacman output".

N5. basetest, header, sorted output, one final die. Already so in the draft; kept.

N6. One commit, no new unit framework, verify existing jobs keep their schedule. Accepted. A scratch harness evaluates main.pm on base and branch for every test suite in templates.json with the variable unset and compares the scheduled module lists.

N7. Don't claim what everyone reads; quote the maintainer. Accepted for the plan and for the PR text: the PR quotes nothing it can't link and says only what the reporting script does (prints a warning, the job still passes).

N8. Plan is not the PR body; D2.6 when drafting. Accepted; the PR body is written from the final diff after the shape round.

shortstat: no code existed at round 1 (plan only).
