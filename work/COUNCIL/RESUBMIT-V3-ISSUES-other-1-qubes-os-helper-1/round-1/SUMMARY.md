# Council RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1, round 1 (prose, Gizooyx/qubes-os-helper), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- DELETE "I reproduced this on bare-metal Qubes OS 4.3.2."
- REPLACE "Fetching a folder replaced the .bashrc already in the target folder with the qube's copy." WITH "Fetching a folder overwrote the target folder's .bashrc with the qube's copy."
- DELETE "The user sees nothing."
- REPLACE "The only visible sign is that Detect lists Salt's own folder names, such as `_grains`, as formulas." WITH "The only visible sign is Detect listing Salt folders such as `_grains` as formulas."
- REPLACE "This matters because Salt syncs custom modules" WITH "Salt syncs custom modules"
- REPLACE "There are three causes in" WITH "Three causes in"
- REPLACE "extracts every member of the archive, not only the requested name." WITH "extracts the entire archive, not just the requested name."
- REPLACE "The check before it looks only for symlinks, so hard links, FIFOs and devices get through." WITH "The preceding check catches only symlinks, allowing hard links, FIFOs and devices."
- REPLACE "The check is also skipped when tar fails or gets SIGPIPE on a long listing." WITH "The check is skipped if tar fails or gets SIGPIPE on a long listing."
- REPLACE "and filters the formula list down to plain names." WITH "and accepts only plain formula names."

### Reader

1. A compromised qube can make qubes-os-helper write files the user never requested into dom0. The report shows an overwritten `.bashrc` and root-owned Salt files, and points to PR #2 for the fix.

2. Anyone fetching a folder or copying a Salt formula from a compromised qube risks overwriting files in their dom0 home directory or installing Salt code that could run as root at the next highstate.

3. PR #2 restricts extraction to the requested name, permits only regular files and directories, and validates formula names.

4. The current checks trust too much of what the source qube sends. Restricting what dom0 accepts addresses both unexpected archive contents and untrusted formula names.

5. I'd check whether a failed archive inspection stops extraction, whether legitimate nested folders and formulas still work, and what counts as a valid formula name. I'd also ask whether the Salt module actually ran during a highstate or whether the test established only that it was written.

6. I would have skimmed these sentences:
   - “No releases are tagged.”
   - “top.sls decides which states a highstate applies.”
   - “Written with AI assistance: the AI found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open “Decisive lines” to check the evidence for the root-owned Salt files, since the visible reproduction steps cover only the `.bashrc` overwrite.
