DELETE "This page records the earlier head." because each affected title already identifies the earlier head and the preceding sentence links the newer record.
REPLACE "the test measures pass or fail, not a timing or memory figure." WITH "the test measures only pass or fail." because the shorter wording preserves the distinction from benchmarks.
REPLACE "The test measures pass or fail, not a timing or memory figure." WITH "The test measures only pass or fail." because the excluded measurements are implicit.
REPLACE "The stock run was done a second time on a Qubes OS 4.3.2 system nested under KVM, with the same result" WITH "A second stock run on Qubes OS 4.3.2 nested under KVM gave the same result" because the active wording is shorter.
DELETE ", as the PR itself says" because the sentence already attributes the throughput figures to the PR description.
REPLACE "The printer tray applet starts at session start" WITH "The printer tray applet starts at login" because the original repeats “start”.
DELETE "The table shows whether `applet.py` was running." because the lead identifies the applet and the table gives its running state.
DELETE "On stock the reload request came from `qubes-mount-dirs.service` in both boots." because the lead already gives both observations and quotes the journal line.
DELETE "The visible difference is that the IPv6-disabled net qube itself takes an address and a route from its upstream." because the lead states this result and the preceding sentences distinguish it from downstream forwarding.
REPLACE "The counts are the queries from the UDP socket of the client, as logged by each upstream server." WITH "Each upstream server counted queries from the client's UDP socket." because the shorter sentence identifies the same measurement.
DELETE "All 83 trusted Arch and Qubes package signing keys remained trusted." because the regression row immediately below gives the same count and specifies where the keys remained trusted.
DELETE "Details behind the table:" because the following bullets already identify the results they explain.
DELETE "This was an offline test." because the earlier paragraph explicitly says the offline test checked signatures rather than installation from a mirror.
DELETE "The three scenarios:" because the preceding paragraph identifies three scenarios and the numbered list names them.
DELETE "The review finding above is about this case." because the review paragraph already identifies the affected resolver configuration.
DELETE "Each table is folded, and its line says what it shows." because readers can see the summaries on the folded tables.
DELETE "The numbers behind three of the results:" because the following bullets name each run and give its measurements.
DELETE "When the cutoff falls inside a directory name, the temporary file for the edited content is created in a parent directory under a truncated name, then renamed over the original." because the lead already explains that sequence and the preceding sentence identifies the faulty format.
REPLACE "This is a real regression with very low impact. It is recorded here with a 4-line patch and was not sent upstream." WITH "This very low-impact regression has a 4-line patch that was not sent upstream." because the shorter wording retains the assessment and submission status.
REPLACE "The effect stays inside the Windows qube: it is between local accounts of that qube." WITH "The effect is confined to local accounts in the Windows qube." because both clauses describe the same boundary.
DELETE "The point is that it no longer runs as SYSTEM or as another user." because the lead and the account mapping table already show that result.
DELETE "The title of the window that opened starts with `Administrator:`." because the lead gives the same observation and the screenshot caption quotes the full title.
REPLACE "The test itself used VMShell, Filecopy and the seamless GUI mode throughout, and they kept working." WITH "VMShell, Filecopy and seamless GUI mode worked throughout the test." because the shorter wording preserves the regression result.
REPLACE "The test itself used qrexec and the seamless GUI mode throughout, and both kept working." WITH "qrexec and seamless GUI mode worked throughout the test." because the shorter wording preserves both checks.
DELETE "In the run it was still running after 15 s, when the test stopped it." because the lead already states the timeout and that the test stopped the sender.
REPLACE "The build with both fixes reverted gave the same result as stock in every case, so they share a column." WITH "Stock and reverted builds share a column because all results matched." because the lead already explains which fixes were reverted.
REPLACE "The exact lines of the run log behind the table:" WITH "Run log excerpts:" because the following lines quote the evidence directly.
REPLACE "Each caller ran these commands. To run them yourself, replace `<TARGET_QUBE>` with the name of the target qube, without the angle brackets:" WITH "Each caller ran these commands. Replace `<TARGET_QUBE>` with the target qube's name, without angle brackets:" because the shorter instruction preserves the substitution.
REPLACE "Stock is the stock agent with the stock daemon, and PR is the PR agent with the PR daemon." WITH "Stock and PR each pair the agent with its matching daemon." because the shorter sentence preserves the distinction from mixed builds.
REPLACE "Rows 2 to 5 ran against a scratch policy directory, as described below." WITH "Rows 2 to 5 used a scratch policy directory." because the cross-reference adds no information.
REPLACE "The three new tests were run three ways. On `main` with only the tests added, 3 failed. On the fix commit, 3 passed. On the fix commit with `qrexec/policy/parser.py` reverted, 3 failed." WITH "All 3 new tests failed on `main` with only the tests added, passed on the fix commit and failed again with `qrexec/policy/parser.py` reverted." because one sentence preserves all three outcomes.
REPLACE "So the \"rejected\" results below hold for the one-request cases that were run, not for the patch as a whole." WITH "The \"rejected\" results apply only to the single-request cases tested." because the shorter wording preserves the limit on the evidence.
DELETE "That review used a scratch probe of the parser, not the live service." because the opening review paragraph already distinguishes the scratch probe from a live run.
REPLACE "The daemon in the qube forwards each write to the daemon of that qube in dom0." WITH "The qube's daemon forwards each write to its counterpart in dom0." because the shorter wording retains the distinction between the two copies.
