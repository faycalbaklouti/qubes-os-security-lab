# Council RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body, round 1 (prose, Gizooyx/qubes-os-helper), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-council-input.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 44 s |
| reader body-council-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-council-input.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body/round-1/cut-body-council-input.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube that the user copies a folder or a Salt formula from controls the archive its `tar` sends back over `qvm-run --pass-io`, and the folder names its formula scan prints." WITH "When you copy a folder or Salt formula from a compromised qube, it controls both the tar archive returned over `qvm-run --pass-io` and the formula names."
- REPLACE "With that, it can write files in dom0 that the user didn't ask for. Those files land beside a folder fetched into `~` (for example `~/.bashrc`), and as root in `/srv/salt` (`top.sls`, `_modules/`)." WITH "It can write unrequested files in dom0 beside a folder fetched into `~`, such as `~/.bashrc`. It can also write as root in `/srv/salt`."
- REPLACE "I showed this on Qubes OS 4.3.2 with a qube standing in for a compromised one. The qube's `.bashrc` replaced dom0's, and `top.sls` and `_modules/qube_module.py` were written into the Salt folder as root." WITH "On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc`. It also wrote `top.sls` and `_modules/qube_module.py` as root."
- REPLACE "It can also make a file dom0 already has part of the fetched folder, such as a hard link to `~/.bash_history`. Sending that folder to a qube later then sends the file." WITH "A hard link can include an existing dom0 file such as `~/.bash_history` in the folder. Sending the folder to a qube later sends that file too."
- REPLACE "All of this needs the user to copy a folder (File transfer tab, qube to dom0) or a formula (Salt formulas tab, Detect then Copy) from that qube." WITH "The affected actions are File transfer (qube to dom0) and Salt formulas (Detect then Copy)."
- DELETE "What went wrong:"
- REPLACE "The generated script extracted every member of the archive, not only the requested folder or formula." WITH "The script extracted the entire archive."
- REPLACE "The check refused only symlinks, so a hard link in the folder could name a file dom0 already has." WITH "The check rejected symlinks but allowed hard links."
- REPLACE "Formula detection listed any name the qube printed, including Salt's own `_grains`, `_modules` and `top.sls`." WITH "Formula detection accepted any name the qube returned, including Salt's own directories and `top.sls`."
- REPLACE "What this changes:" WITH "The fix:"
- REPLACE "Only the requested name is extracted. It is taken literally (`--` and `--no-unquote`), so a name picked from the qube's listing can't become a tar option or be decoded." WITH "Tar extracts only the requested name literally (`--` and `--no-unquote`), without decoding it or treating it as an option."
- REPLACE "The member types are collected before the check, so a failing tar stops the script. Anything other than plain files and folders is refused. I chose an allow-list over adding hard links to the symlink check, because the listing can't tell a hard link inside the folder from one that names a file dom0 already has." WITH "The script collects member types before checking them, so a tar failure stops extraction. It accepts only plain files and folders because the listing can't distinguish internal hard links from links to existing dom0 files."
- REPLACE "Formula detection from a qube keeps only plain names: letters, digits, `-` and `_`, not starting with `_` or `-`. The filter runs in dom0, because the scan itself runs in the qube. The list of formulas already in `/srv/salt` is unchanged." WITH "Since the scan runs in the qube, dom0 filters remote formula names. They must start with a letter or digit and contain only letters, digits, hyphens or underscores."
- DELETE "Two things that used to work are now refused."
- REPLACE "A folder that holds two names for one file (for example a `cp -al` backup), or any special file, now stops with the refusal message." WITH "The helper now reports an error and refuses folders containing hard links (such as `cp -al` backups) or special files."
- REPLACE "A formula folder whose name doesn't fit the rule (for example one with a dot, or one starting with `_`) is no longer offered for copying." WITH "The helper no longer offers formulas whose names break this rule, such as names containing a dot."
- REPLACE "Issue #1 also lists setuid bits. Copied formula files keep the owner and mode bits from the archive, as before. Only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged), so those bits give no one else access." WITH "Copied formulas retain archive ownership and modes, including the setuid bits in #1. These grant no additional access because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged)."
- REPLACE "The tests are in their own commit, one per case above. `pytest tests/` passes 123 tests, and the 4 new ones fail without the fix." WITH "A separate commit adds one test per case."
- REPLACE "I did this for `main`, for this branch, and for this branch with the fix reverted. `main` and the revert let every crafted case through, and this branch blocked all of them." WITH "On `main` and with the fix reverted, every crafted case got through. This branch blocked them all. `pytest tests/`: 123 passed; all 4 new tests fail without the fix."

### Reader

1. The helper trusts files and formula names supplied by a compromised qube when copying into dom0. The change restricts what it extracts and which Salt formulas it offers to copy.

2. Users who fetch a folder from a compromised qube or use Salt formulas’ Detect then Copy can have files overwritten in dom0, including files owned by root. A later transfer can also disclose an existing dom0 file to a qube.

3. The helper extracts only the requested name, stops if the archive listing fails, accepts only regular files and directories, and filters formula names in dom0. It now rejects some legitimate inputs, including hard-linked backups and formula names containing dots.

4. The existing pipeline could mistake a failed archive check for a clean one. The listing can't distinguish safe hard links from links to existing dom0 files, and the qube performing formula detection can't be trusted to validate its own results.

5. I'd check whether the formula naming rule excludes commonly used formulas and whether the ownership and setuid argument holds for supported configurations. The stated `0750` permissions also allow members of the `root` group to enter `/srv/salt`. Is that group necessarily limited to root?

6. I skimmed these sentences:
   - “The script extracted the entire archive.”
   - “The check rejected symlinks but allowed hard links.”
   - “A separate commit adds one test per case.”
   - “Written with AI assistance: AI models found the bug, wrote the patch, the tests and this text, reviewed them and ran the tests on Qubes OS 4.3.2, and nothing was checked by hand.”

7. Yes. The visible text describes what the test qube achieved before the fix. I'd open “Testing and verification” to see the corresponding results after the fix and confirm that ordinary folder transfers and Salt formula copies still work.
