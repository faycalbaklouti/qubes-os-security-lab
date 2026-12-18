REPLACE "These folders hold the test harnesses behind the advisories: small programs, scripts and live-lab helpers that show each finding before its fix and check it after." WITH "These small programs, scripts and live-lab helpers reproduce each advisory finding before its fix and check it after." because the title already identifies the test harnesses.
REPLACE "Most of them are offline tests that need no Qubes OS system." WITH "Most run offline without Qubes OS." because both conditions fit in one short sentence.
REPLACE "Never run them against a production system or against the root or private volumes of a qube." WITH "Never run them on a production system or against a qube's root or private volumes." because the repeated preposition adds nothing.
REPLACE "Both bugs are fixed now, as that README says." WITH "Both bugs are fixed." because the preceding paragraph already links the README.
REPLACE "The full adversarial review verdicts are in" WITH "Full adversarial review verdicts:" because the link immediately follows.
REPLACE "Advisory, trace, patch and execution mode for each folder" WITH "Advisory, trace, patch and execution mode by folder" because the shorter label describes the same grouping.
REPLACE "Compile binaries outside the repo. Every C compile command below writes binaries to `/tmp/...` so no compiled executables or object files are left inside `reproducers/`." WITH "Compile outside the repo. All C commands below write binaries to `/tmp/...`, leaving no executables or object files in `reproducers/`." because the two sentences repeat where binaries go.
DELETE "Keep Python trees clean." because the following sentence explains both the action and its purpose.
DELETE "Point the Python scripts at your own upstream sources." because the next two sentences explain which paths to change and why.
REPLACE "When running on another host, edit those" WITH "On another host, edit the" because the shorter wording preserves the condition.
REPLACE "Install the tool prerequisites:" WITH "Install these tools:" because the list identifies the prerequisites.
REPLACE "Expected observable output" WITH "Expected output" because every occurrence introduces observable results.
REPLACE "Expected decisive observable output" WITH "Expected key output" because the source filename already identifies the decisive lines.
DELETE "**Non-weaponized posture:** " because the following sentence states the precise limitation.
REPLACE "### Files in this directory" WITH "### Files" because the section heading already names the directory.
REPLACE "Recorded decisive outputs:" WITH "Key outputs:" because the filenames identify the recorded results.
REPLACE "Tests **both** pre-fix" WITH "Tests pre-fix" because the following conjunction already includes the post-fix case.
REPLACE "Tests **both** unpatched" WITH "Tests unpatched" because the sentence already names both implementations and specifies a single run.
REPLACE "Tests **both** `[UNPATCHED]` and `[PATCHED]` rulesets" WITH "Tests `[UNPATCHED]` and `[PATCHED]` rulesets" because the two labels make the emphasis redundant.
REPLACE "**Post-fix expectation:** When run against a patched `qubes-core-admin` tree, all 5 pre-fix bug assertions fail as expected because" WITH "**Post-fix expectation:** On patched `qubes-core-admin`, all 5 pre-fix bug assertions fail because" because the heading already marks the result as expected.
REPLACE "**Post-fix expectation:** After patching, `test_01` to `test_04`" WITH "**Post-fix expectation:** `test_01` to `test_04`" because the heading already establishes when the result applies.
REPLACE "**Important:** The short example above uses fewer warnings than the required" WITH "The example uses fewer warnings than the required" because the explicit build failure carries the warning.
REPLACE "**Important note on `test_h02_05` (`H02-05`):**" WITH "**`test_h02_05` (`H02-05`):**" because the refutation already states why the distinction matters.
REPLACE "The real, live-confirmed post-restore bugs are tracked separately as" WITH "The live-confirmed post-restore bugs are tracked separately as" because live confirmation already establishes that the bugs are real.
REPLACE "Requires `python-fido2` (`fido2`). The command below uses the virtual environment on the lab host. Any Python environment with `fido2` installed works." WITH "Any Python environment with `python-fido2` (`fido2`) works. The example uses the lab host's virtual environment." because the original states the dependency twice.
REPLACE "Verifies the fixed `get_enabled_repo_keys_fixed()` logic against" WITH "Checks `get_enabled_repo_keys_fixed()` against" because the section heading already identifies post-fix verification.
REPLACE "ASan/UBSan/TSan regression harnesses are organized under `fourth-pass/`:" WITH "ASan/UBSan/TSan regression harnesses are in `fourth-pass/`:" because the directory layout needs no explanation.
REPLACE "They live only on the lab host and are **not** in this repository yet. Until they are published here, treat the results quoted in those advisories as lab records that cannot be re-run from a clone; the live console output that is published is in" WITH "These scripts are **only on the lab host**. Until they are published here, the advisory results remain lab records that cannot be reproduced from a clone. Published live console output:" because this states the availability limit once and keeps the distinction between the missing scripts and published traces.
