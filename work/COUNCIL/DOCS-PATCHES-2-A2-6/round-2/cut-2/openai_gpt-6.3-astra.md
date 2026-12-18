REPLACE "The patches cover eight Qubes OS userspace repositories. Three fixes address operational, integrity or resource bugs." WITH "Three fixes across eight Qubes OS userspace repositories address operational, integrity or resource bugs." because the two sentences share a subject.
REPLACE "reports a false attach success" WITH "falsely reports a successful attach" because this states the failure directly.
REPLACE "of heap per directory that an untrusted sender creates" WITH "of heap per directory created by an untrusted sender" because the shorter wording keeps the attacker and allocation scope.
REPLACE "Both reviews placed every item outside the Qubes security bulletin bar" WITH "Both reviewers found that no item met the Qubes security bulletin criteria" because the original uses an unclear metaphor.
REPLACE "These files contain the P5 inter-VM and IPC fuzzing fixes accepted by both reviewers" WITH "Both reviewers accepted these P5 inter-VM and IPC fuzzing fixes" because the heading already identifies the files.
REPLACE "The P5 files used a placeholder identity, and `verify-fable-p5` asked for one identity." WITH "`verify-fable-p5` requested a single author identity to replace P5's placeholder." because this combines the reason and the request.
REPLACE "and leaves `close(safe_dirfd)` unchanged" WITH "without changing `close(safe_dirfd)`" because the shorter phrase preserves the distinction between the two operations.
DELETE "Deliberate differences from the reviewers' files: " because the following sentence identifies the omitted prototype and explains why.
REPLACE "a function that does not exist on `release4.3`" WITH "which is absent from `release4.3`" because the preceding prototype identifies the function.
REPLACE "Content is identical to the verify-carbon-p5 files (tree-identical on both branches), split by concern;" WITH "Both branches match the verify-carbon-p5 trees, split by concern;" because the original states tree equivalence twice.
REPLACE "the log message quotes (`'%s'`) that P5 had removed are kept." WITH "the patch retains the log quotes (`'%s'`) P5 removed." because the shorter wording preserves the difference from P5.
REPLACE "The agent socket tests run commands through PAM, so the repository's own" WITH "The agent socket tests use PAM, so the repository's" because the installation instructions establish which configuration the tests need.
REPLACE "so it is caused by the test environment, not by any patch." WITH "so the test environment caused the failure." because the preceding upstream result already rules out the patches.
REPLACE "a request that cannot be parsed is wrapped for the protocol it was parsed for" WITH "a malformed request is wrapped for its original protocol" because this avoids repeating the parsing operation.
REPLACE "because a slow user touch must still be delivered" WITH "to avoid losing slow touches" because the results table documents the lost touches.
REPLACE "The two right-hand" WITH "The last two" because the column order already establishes their position.
REPLACE "This patch adds none." WITH "No new warnings." because the preceding sentence identifies the existing pylint messages.
REPLACE "The non-Linux-only block did not compile" WITH "The non-Linux block did not compile" because “only” repeats the platform restriction.
REPLACE "Qubes ships only Linux builds, which exclude this code." WITH "Qubes ships only Linux builds, excluding this code." because the shorter wording preserves the platform limitation.
REPLACE "the test below" WITH "the test" because the table immediately follows.
REPLACE "checks that negative bits are still rejected." WITH "confirms negative bits are rejected." because the before and after columns already show that the result is unchanged.
REPLACE "adds one commit on top of `s6` `release4.3` with the exact same fix." WITH "applies the same fix in one commit atop `s6` `release4.3`." because the preceding sentence already describes the fix.
REPLACE "This stage used no dom0 access and did not check live Qubes package freshness." WITH "This stage neither accessed dom0 nor checked live Qubes package freshness." because both verification limits fit in one shorter clause.
