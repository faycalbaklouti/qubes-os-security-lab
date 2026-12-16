# Council RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1, round 2 (prose, Gizooyx/qubes-os-helper), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 63 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised qube that you fetch a folder or copy a Salt formula from controls the tar archive and the formula list it sends back over qvm-run." WITH "When you fetch a folder or copy a Salt formula, a compromised qube controls the tar archive and formula list it returns over qvm-run."
- REPLACE "It can use them to write files into dom0's home folder, and into /srv/salt as root." WITH "It can write files in dom0's home folder and in /srv/salt as root."
- DELETE "I reproduced this on bare-metal Qubes OS 4.3.2."
- REPLACE "Fetching a folder overwrote the .bashrc in the target folder with the copy from the qube." WITH "Fetching a folder replaced the target folder's .bashrc with the qube's copy."
- REPLACE "Copying a formula also wrote a top file and a Salt module, both owned by root." WITH "Copying a formula also wrote a root-owned top file and Salt module."
- REPLACE "The preceding check catches only symlinks, allowing hard links, FIFOs and devices. The check is skipped if tar fails or gets SIGPIPE on a long listing." WITH "The preceding check catches only symlinks, allowing hard links, FIFOs and devices. It's skipped if tar fails or gets SIGPIPE on a long listing."
- REPLACE "It extracts only the requested name, accepts only plain files and folders, and accepts only plain formula names." WITH "It extracts only the requested name and accepts only plain files, folders and formula names."
- REPLACE "I didn't click the GUI buttons. The run called the same functions the tabs call, with the same arguments, and ran the generated script with `bash -c` the way the GUI's command runner does." WITH "Instead of clicking the GUI buttons, I called the tabs' functions with the same arguments and ran the generated script with `bash -c` as the GUI does."
- REPLACE "The run checked that the files were written, and didn't run a highstate." WITH "I verified the file writes without running a highstate."

### Reader

1. A compromised qube can write files outside the folder a user asks to fetch, including files that control what Salt runs as root in dom0. The issue describes three causes and points to PR #2 for the fix.

2. Anyone fetching a folder or copying a Salt formula from a compromised qube can have files in their dom0 home directory overwritten or unwanted files installed in `/srv/salt`. The latter can lead to code running as root at the next highstate.

3. PR #2 restricts extraction to the requested name, accepts only regular files and directories, and validates formula names.

4. The qube controls both the archive and the formula list. The existing checks neither enforce the requested extraction scope nor reliably reject unsafe archive entries.

5. I’d check that PR #2 rejects malformed archives and invalid formula names, leaves unrelated files untouched, and still handles ordinary folder transfers and legitimate formulas. I’d also want to know whether the test demonstrated root execution during highstate or only the installation of a Salt module.

6. I would have skimmed:
   - “No releases are tagged.”
   - “top.sls decides which states a highstate applies.”
   - “Written with AI assistance: the AI found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There’s no “Testing and verification” section in the rendered issue. I’d open “Decisive lines” to check the evidence for the Salt write, since the visible reproduction covers only the `.bashrc` overwrite.
