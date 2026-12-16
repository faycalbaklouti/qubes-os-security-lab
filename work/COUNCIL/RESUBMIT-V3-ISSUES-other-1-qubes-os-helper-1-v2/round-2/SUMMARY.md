# Council RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1-v2, round 2 (prose, Gizooyx/qubes-os-helper), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 33 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1-v2/round-2/cut-body-r2.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I showed this on bare-metal Qubes OS 4.3.2. In my test, fetching" WITH "On bare-metal Qubes OS 4.3.2, fetching"
- REPLACE "The check before it looks only for symlinks" WITH "The preceding check detects only symlinks"
- REPLACE "/srv/salt matters because Salt" WITH "Salt"
- REPLACE "and `top.sls` decides which states a highstate applies." WITH "and `top.sls` selects the states to apply."
- REPLACE "Until you install the fix, don't fetch folders or copy formulas from a qube you don't trust with dom0." WITH "Until then, don't fetch folders or copy formulas from a qube you don't trust with dom0."
- REPLACE "I called the tabs' functions with the same arguments without clicking the GUI buttons. I ran the generated script with `bash -c` as the GUI does." WITH "I called the tabs' functions with the GUI's arguments and ran the generated script with `bash -c` as the GUI does, without clicking the buttons."
- REPLACE "Full logs are on the [proof page]" WITH "Full logs: [proof page]"

### Reader

1. A compromised qube can make qubes-os-helper write files to dom0 that the user never requested. This affects both folder transfers and Salt formula imports. The report demonstrates file overwrites, but not code execution.

2. Users who fetch folders or copy formulas from an untrusted qube can overwrite files in their dom0 home directory or install unwanted files as root in `/srv/salt`. Both operations report success.

3. PR #2 restricts extraction to the requested name, rejects archive members other than regular files and directories, and filters the formula names returned by the qube.

4. The current checks trust too much of the qube's output. Checking for symlinks alone misses other file types, and extracting the entire archive lets the qube choose additional files to write.

5. I'd check whether PR #2 rejects unexpected paths and file types before writing anything, handles failed archive listings safely, and still imports legitimate formulas. I'd also check which formula names the filter permits.

6. I would have skimmed these sentences:

   - “Detect listed `_grains`, `_modules` and `top.sls` as formulas.”
   - “Both commands returned rc=0.”
   - “Written with AI assistance: the AI found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, and no person re-ran the steps by hand.”

7. Yes. The visible reproduction covers the folder transfer, but I'd want to see the evidence for the Salt import and whether both operations were tested with PR #2 applied.
