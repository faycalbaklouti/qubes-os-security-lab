1. The smallest fix is one line: refuse the request when the repository name read from stdin differs from `QREXEC_SERVICE_ARGUMENT`, the name dom0 policy checked. The diff does only that. It adds one check at `git/qubes.Git:12` and two comment lines at `:10-11`. No other file changes.

2. The owner of the state is `git/qubes.Git`, the top-level service script in sys-git. It has no functions. It turns `$repo` from stdin into a path. These places filter or compute `$repo`:
   - `git/qubes.Git:8`: the existing format filter. It is not in the diff.
   - `git/qubes.Git:12`: the new equality filter, in the diff.
   - `git/qubes.Git:13`: builds `path=` from `$repo`. It is not in the diff.

   Lines 8 and 12 test different things, format and equality with the policy argument, so there is no second place doing the same job. Line 8 stays. Its allow-list is narrower than the characters qrexec accepts in an argument, so the new check doesn't make it redundant.

3. Nothing in the repository already does part of this. I searched the shaker checkout at 963a992 for `QREXEC_SERVICE_ARGUMENT` and found no use. I also searched every file that mentions `qubes-rpc` or `qrexec` for a service that reads its argument (`$1`, `SERVICE_ARG`, `QREXEC`). The only `$1` hits are RPM `%post` and `%postun` scriptlets and `i2p/in.sh`. None of them is a qrexec service. No shaker service reads its qrexec argument, so there is no helper or idiom to reuse. The new line does reuse the file's own `... || exit 1` refusal idiom from lines 8 and 9. The repository has no test framework or fixtures. `dash-unit.txt` and the e2e logs are lane-side and don't ship.

4. I would delete no hunk, branch or test. The diff has no tests, so no test exercises only a guard. The two-line comment could be one line. That is wording only, and round 1 already chose no force-push for wording.

5. There are two changes beyond the bug, both direct results of the one comparison:
   - Calls without an argument are now refused. That covers a plain `qubes.Git`, with the variable unset, and `qubes.Git+`, with it empty, as shown in `anyrepo-pr.log` and `dash-unit.txt`. The shipped `git-qrexec` has always sent `qubes.Git+$3` since f67aea1, so this only affects custom clients or clients installed before 2022-11-16.
   - A mismatch is refused, not served. The PR does not change any operator, default, policy file, the `Params:` log line, packaging or any existing test.

BLOCKING: none

NON-BLOCKING:
- `git/qubes.Git:10-11`, the comment is two lines while the file's own comment (`:7`) is one | It could be `# dom0 policy allowed only the repository named in the qrexec call`. This is not worth a force-push on its own. Fold it in only if the branch is pushed for another reason.
- Commit message line "normal use does not change" | It is true for the shipped client. A call without an argument is now refused, though. State that in the PR body, as RESPONSES N5 already plans. Don't amend the commit for it.
- Subject prefix `git:` against unman's `Sys-git - ...` (18145a9, f67aea1) | Keep it. unman merged #21 with its own subject (49ae740), so there's no maintainer comment that asks for the other form.

CHOICE: n/a

VERDICT: ship
