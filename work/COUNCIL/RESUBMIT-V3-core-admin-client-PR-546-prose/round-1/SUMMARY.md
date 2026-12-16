# Council RESUBMIT-V3-core-admin-client-PR-546-prose, round 1 (prose, QubesOS/qubes-core-admin-client), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 45 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-PR-546-prose/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A malicious template package, one that the user installs with `qvm-template install`, controls the file types, symlink targets and directory modes of the files it carries." WITH "A malicious template package installed with `qvm-template install` controls its file types, symlink targets and directory modes."
- REPLACE "I showed on Qubes OS 4.3.2 that through symlinks it can: `qvm-template install --nogpgcheck`, run as the dom0 user, cut a 2048-byte file in that user's home directory to 512 bytes, and a second package created a template whose root volume began with a 1 MiB file from the same home directory." WITH "On Qubes OS 4.3.2, I showed that symlinks let one package truncate a 2048-byte file in the dom0 user's home to 512 bytes and another copy a 1 MiB file from there to the start of the new template's root volume."
- REPLACE "The package must pass signature verification against an enabled repository's key unless the user installs a local package with `--nogpgcheck`, hence `[sec:low]`." WITH "The signature must verify against an enabled repository's key unless the user installs a local package with `--nogpgcheck`, hence `[sec:low]`."
- REPLACE "`extract_rpm()` unpacks the package with `tar`, which recreates symlinks from the payload. The `truncate` step and `qvm-template-postprocess` then follow them." WITH "In `extract_rpm()`, `tar` recreates the package's symlinks. `truncate` and `qvm-template-postprocess` then follow them."
- REPLACE "After extraction, the package is now refused unless every entry is a regular file or a directory. It is also refused when a directory can't be listed:" WITH "After extraction, reject packages containing anything other than regular files and directories, or any directory that can't be listed:"
- REPLACE "`tar` sets directory modes from the package, and a directory the dom0 user can't list (mode 0300) would hide a symlink from the check while `truncate` still reaches it by its path." WITH "`tar` restores directory modes from the package. Mode 0300 hides a symlink from the dom0 user's directory listing but still lets `truncate` reach it by path."
- DELETE "Real templates are unaffected."
- REPLACE "The newest package of each of the 18 templates in the R4.3 `templates-itl` and `templates-community` repositories contains only regular files and directories, and every directory can be listed by its owner." WITH "The latest packages for all 18 R4.3 templates in `templates-itl` and `templates-community` contain only regular files and directories their owners can list."
- REPLACE "I ran this on Qubes OS 4.3.2 as the dom0 user, with `qvm-template install --nogpgcheck` and test packages whose links point at scratch files in that user's home." WITH "On Qubes OS 4.3.2, I ran `qvm-template install --nogpgcheck` as the dom0 user with packages linking to scratch files in that user's home."
- REPLACE "On stock 4.3.36 and on `main`, a `root.img.part.00` linked to a 2048-byte file cut it to 512 bytes, a `root.img` linked to a 1 MiB file created a template whose root volume starts with that file, and the first link inside a template directory with mode 0300 cut the file too; with the fix, from the source tree and from 4.3.36 RPMs with the commit cherry-picked, all three packages were refused, the files unchanged and no template created." WITH "On stock 4.3.36 and `main`, a `root.img.part.00` symlink cut a 2048-byte file to 512 bytes, even inside a mode 0300 template directory. A `root.img` symlink copied a 1 MiB file to the start of the template's root volume. Both the patched source tree and 4.3.36 RPMs with the fix cherry-picked rejected all three packages without changing the files or creating a template."
- REPLACE "Two normal template packages, a split and an unsplit `root.img`, installed on stock and with the fix, and each new template's root volume matched the checksum of the built image." WITH "Normal packages with split and unsplit `root.img` installed on stock and with the fix. Each root volume's checksum matched the built image's."
- REPLACE "The new test fails on `main` and passes on the branch, and CI's two jobs show the same two errors on `main` and on each commit, both from `test_300_r4_no_space`, which needs a `sudo mount` the container can't do." WITH "The new test fails on `main` and passes on the branch. Across both CI jobs, `main` and each commit show the same two errors from `test_300_r4_no_space`: the container can't run the required `sudo mount`."

### Reader

1. A malicious template RPM can make `qvm-template install` read or overwrite files in dom0, even though it doesn't run the package's scripts. The fix rejects extracted packages whose contents can't be safely checked.

2. A user installing a malicious template can lose data in their dom0 home directory or have it copied into the new template's root volume. The package needs a signature from an enabled repository unless the user disables signature verification for a local install.

3. After extraction, `extract_rpm()` rejects anything other than regular files and directories. It also rejects directories whose contents it can't list.

4. Later installation steps follow symlinks. Checking for symlinks alone would miss those inside directories that permit access by name but deny listing. All 18 current R4.3 templates from the two named repositories meet the proposed restrictions.

5. I'd check that validation runs before either affected installation step, that extraction itself is safe, and that a rejected installation cleans up properly. I'd also check whether the restrictions exclude any supported template layouts outside the two repositories surveyed.

6. “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand.”

7. Yes. I'd want to see both demonstrated effects prevented on a live system, the unreadable-directory case covered, and a normal template installation succeed.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-PR-546-prose/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This restricts which file types `qvm-template` accepts. The author considers it a low-priority security fix.

2. Not stated.

3. It allows only regular files and directories. Where it enforces that restriction is not stated.

4. Not stated.

5. Which operation accepts other file types today? Who controls those files, and what can go wrong? Do any supported templates rely on symbolic links or other file types this would reject?

6. None.

7. Yes, if available. I’d want to see which inputs are rejected and whether normal template installation still works. No testing section is visible in the supplied text.
