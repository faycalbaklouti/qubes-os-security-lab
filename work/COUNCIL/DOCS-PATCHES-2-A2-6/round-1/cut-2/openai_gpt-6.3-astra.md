REPLACE "a USB detach that reports success without detaching" WITH "a silent USB detach failure" because the first paragraph explains the false success.
REPLACE "These patch files fix eight Qubes OS userspace repositories. Three of the fixes address real operational, integrity or resource bugs." WITH "The patches cover eight Qubes OS userspace repositories. Three fixes address operational, integrity or resource bugs." because the examples establish the impact.
REPLACE "Both hostile reviews placed every item outside the Qubes security bulletin bar" WITH "Both reviews found that no item met the Qubes security bulletin criteria" because the verdict matters more than the reviewers' approach.
REPLACE "The files carry the fixes from the P5 stage of the audit (inter-VM and IPC fuzzing), in the form the two hostile reviews accepted" WITH "These files contain the P5 inter-VM and IPC fuzzing fixes accepted by both reviewers" because the review links establish their provenance.
REPLACE "For those, the `-r43` file is byte-identical to the `-main` file and is checked against the branch R4.3 really builds." WITH "For those repositories, the `-r43` and `-main` files are byte-identical and checked against the R4.3 build branch." because the preceding sentence identifies the branches.
REPLACE "nothing: this file (`68031959...`) **is** the self-contained 2-commit rebase on `origin/main` and is **byte-identical** to" WITH "nothing: this standalone 2-commit rebase (`68031959...`) on `origin/main` is byte-identical to" because the application warning already emphasises that readers must choose one file.
REPLACE "on every newly created top-level or nested directory during incoming" WITH "for each new top-level or nested directory in incoming" because the shorter wording preserves the scope of the leak.
REPLACE "adds `free(path_dup);` while leaving `close(safe_dirfd)` unchanged" WITH "adds `free(path_dup);`" because the unchanged descriptor cleanup is unrelated to the leak.
DELETE "; leak detection stayed on throughout" because the same row already specifies `-detect_leaks=1`.
REPLACE "repository test suite, the `./run-tests` command under `xvfb-run`" WITH "repository tests: `./run-tests` under `xvfb-run`" because the command needs no introduction.
REPLACE "**identical: no test changed its result**" WITH "**identical results**" because both phrases say the same thing.
REPLACE "P5-03 policy cases (11 policy cases):" WITH "P5-03 (11 policy cases):" because the label repeats itself.
DELETE "About the test suite: " because the paragraph immediately follows the test results.
REPLACE "Standalone, as verify-fable-p5 asked." WITH "Standalone per verify-fable-p5." because the shorter note preserves the review decision.
REPLACE "Left out on purpose, because `verify-fable-p5` rejected them or they are not needed once those are out:" WITH "Omitted because `verify-fable-p5` rejected them or made them unnecessary:" because the original repeats the omission.
REPLACE "available to check how browsers react to `0x12`." WITH "available to test `0x12`." because the sentence already identifies the browser limitation.
DELETE " This patch adds none." because the pylint row already reports `0 new` messages.
REPLACE "It needs a non-default setting (`allow_keygen = yes`), and even then the existing" WITH "It requires `allow_keygen = yes` (off by default). Even then the existing" because this states the prerequisite directly.
REPLACE "**`mypy --strict` (fixed on 5 December 2026, in the `s6` prerequisite).**" WITH "**`mypy --strict` in the `s6` prerequisite.**" because the next sentences give the fix date and explain the correction.
REPLACE "Qubes ships Linux builds only, where this code is not compiled." WITH "Qubes ships only Linux builds, which exclude this code." because the shorter wording preserves the affected-platform limit.
REPLACE "The `--all-features` flag matters: plain `cargo test` does not build `rpmcanon` at all, as both reviewers" WITH "Plain `cargo test` skips `rpmcanon` without `--all-features`, as both reviewers" because the shorter sentence explains why the flag is necessary.
DELETE "; the test below checks that negative bits are still rejected" because the results table gives the exact negative inputs and both outcomes.
REPLACE "left the USB device still attached with" WITH "left the USB device attached with" because “still” adds nothing.
REPLACE "Results (scripts run under `dash` and under `bash`, absolute paths redirected into a scratch directory):" WITH "Results (`dash` and `bash`, absolute paths redirected to a scratch directory):" because the table identifies the scripts.
REPLACE "Package freshness of a live Qubes system was not checked in this stage (no dom0 access was used)." WITH "This stage used no dom0 access and did not check live Qubes package freshness." because both testing limits fit in one direct sentence.
