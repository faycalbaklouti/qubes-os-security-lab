# Council RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body, round 3 (prose, Gizooyx/qubes-os-helper), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3-input.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 48 s |
| reader body-r3-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3-input.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body/round-3/cut-body-r3-input.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When you copy a folder or Salt formula from a compromised qube, it controls both the tar archive returned over `qvm-run --pass-io` and the formula names." WITH "A compromised qube controls the archive and formula names when you copy a folder or Salt formula from it."
- REPLACE "It can write unrequested files beside a folder fetched into dom0's `~`, such as `~/.bashrc`, or as root in `/srv/salt`." WITH "Its tar archive can add files beside a folder fetched into dom0's `~` or as root in `/srv/salt`."
- REPLACE "I showed this on Qubes OS 4.3.2: the test qube replaced dom0's `.bashrc` and wrote `top.sls` and `_modules/qube_module.py` as root." WITH "On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc` and wrote `top.sls` and `_modules/qube_module.py` as root."
- REPLACE "The qube can also leave a symlink that a later fetch of the same folder writes through, outside the destination." WITH "The qube can leave a symlink that redirects a later fetch of the same folder outside the destination."
- REPLACE "A hard link can include an existing dom0 file such as `~/.bash_history` in the folder. Sending the folder to a qube later sends that file too." WITH "A hard link can add dom0's `~/.bash_history` to the folder, exposing it when you later send the folder to a qube."
- DELETE "The fix:"
- REPLACE "Tar extracts only the requested name, without decoding it or treating it as an option." WITH "Tar extracts only the requested name literally, without decoding it or parsing options."
- REPLACE "Since the scan runs in the qube, dom0 filters remote formula names. They must start with a letter or digit and contain only letters, digits, hyphens or underscores." WITH "Because the qube runs the scan, dom0 accepts only names starting with a letter or digit and containing only letters, digits, hyphens or underscores."
- REPLACE "The helper now reports an error and refuses folders containing hard links (such as `cp -al` backups) or special files." WITH "The helper now rejects folders containing hard links (such as `cp -al` backups) or special files with an error."
- REPLACE "It no longer offers formulas with invalid names, such as those containing a dot." WITH "It no longer offers formulas with invalid names, including dotted names."
- REPLACE "Copied formulas retain archive ownership and modes, including the setuid bits in #1. These grant no additional access because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged)." WITH "Copied formulas keep archive ownership and modes, including the setuid bits in #1, which grant no extra access because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged)."
- REPLACE "On bare-metal Qubes OS 4.3.2, a throwaway Fedora 44 qube without network simulated a compromised qube by returning prepared archives." WITH "On bare-metal Qubes OS 4.3.2, a disposable offline Fedora 44 qube returned prepared archives."
- REPLACE "In dom0 I ran the helper's own functions with the arguments the tabs pass, through `bash -c` as the GUI's runner does." WITH "In dom0 I ran the helper functions with the tabs' arguments through `bash -c`, as the GUI does."
- DELETE "`pytest tests/`: 123 passed; all 4 new tests fail without the fix."
- REPLACE "A plain folder, a folder with a space in its name, a single file and a valid formula still copied with matching SHA-256, and the local formula list still showed every formula. A folder named `--to-command=touch PWNED` copied as a folder and ran nothing." WITH "A plain folder, a folder with a space in its name, a file and a valid formula copied with matching SHA-256; the local formula list stayed complete and copying `--to-command=touch PWNED` as a folder ran nothing."

### Reader

1. The helper lets a compromised qube write files outside the folder a user chooses to copy into dom0. The PR restricts archive extraction and formula names to keep the transfer within its intended destination.

2. Anyone fetching a folder from an untrusted qube or using Detect then Copy for Salt formulas is affected. The qube can overwrite dom0's `.bashrc`, write Salt files as root, redirect a later transfer, or expose dom0's shell history when the folder is sent back to a qube.

3. The helper extracts only the requested name literally, rejects archives it cannot inspect successfully, and accepts only regular files and directories. It also restricts detected formula names to letters, digits, hyphens and underscores, starting with a letter or digit. This excludes dotted formula names and folders containing hard links or special files.

4. The old check mistook tar failures for evidence that an archive contained no symlinks. Rejecting all hard links avoids having to distinguish legitimate internal links from links to existing dom0 files. Formula names need validation because the source qube supplies them.

5. I'd check how extraction handles symlinks already present in the destination and whether the tests cover repeated transfers. I'd also ask why retaining setuid bits is necessary. The stated `drwxr-x--- root:root` permissions allow members of the `root` group to enter the directory, so the claim that only root can enter needs qualification.

6. I skimmed these sentences:
   - “The symlink check piped the listing into `grep -q` under `pipefail`.”
   - “Tar could fail on a truncated archive, or be killed by SIGPIPE after grep matched.”
   - “Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. I'd want to see that the same transfers that overwrote dom0 files before the fix fail safely afterward, and that ordinary folder and formula transfers still work. I'd also look for evidence supporting the decision to preserve ownership and setuid bits.
