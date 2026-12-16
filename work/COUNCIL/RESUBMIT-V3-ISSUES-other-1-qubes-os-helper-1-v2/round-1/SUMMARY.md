# Council RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1-v2, round 1 (prose, Gizooyx/qubes-os-helper), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |
| cut title.txt: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 82 s |
| reader title.txt: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 113 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1-v2/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "PR #2 carries the fix, the tests and the proof page, so this issue stays short." WITH "PR #2 has the fix, tests and proof page."
- REPLACE "A compromised qube the user fetches a folder or copies a formula from controls the tar archive and the formula list it sends back over qvm-run, and with them it writes files into dom0: into the home folder, and as root into /srv/salt." WITH "When you fetch a folder or copy a formula from a compromised qube, it controls the tar archive and formula list returned over qvm-run. It can write to dom0's home folder and, as root, to /srv/salt."
- REPLACE "I showed this with a Fedora 44 qube whose tar sends a prepared archive: fetching folder `payload` also replaced the `.bashrc` already in the destination with the qube's, copying formula `myformula` also wrote `top.sls` and `_modules/qube_module.py` owned by root, and Detect listed `_grains`, `_modules` and `top.sls` as formulas." WITH "In my test, fetching `payload` replaced the destination's existing `.bashrc` with the qube's. Copying `myformula` also wrote `top.sls` and `_modules/qube_module.py` as root. Detect listed `_grains`, `_modules` and `top.sls` as formulas."
- DELETE "I think there are three causes."
- REPLACE "No highstate ran in my test, so I did not show the modules running." WITH "I didn't run a highstate or demonstrate module execution."
- REPLACE "Until you run a version with that fix, don't fetch folders or copy formulas from a qube you don't trust with dom0." WITH "Until you install the fix, don't fetch folders or copy formulas from a qube you don't trust with dom0."
- REPLACE "The fetch replaced the destination's `.bashrc`, the formula copy wrote `top.sls` and `_modules/` as root, Detect listed `_grains`, `_modules` and `top.sls`, and the requested folder and formula arrived as well." WITH "The requested folder and formula arrived alongside the extra files."
- REPLACE "I did not click the GUI buttons: the run called the functions the tabs call with the same arguments and ran the generated script with `bash -c`, as the GUI's command runner does, and scratch folders stood in for the home folder and /srv/salt." WITH "I called the tabs' functions with the same arguments without clicking the GUI buttons. I ran the generated script with `bash -c` as the GUI does. Scratch folders stood in for the home folder and /srv/salt."
- REPLACE "No highstate ran, and PR #2 holds the tests for the fixed behaviour." WITH "PR #2 tests the fixed behaviour."

### Reader

1. A compromised qube can make qubes-os-helper write files in dom0 that the user never selected. The report demonstrates this with both a folder transfer and a Salt formula copy, and points to PR #2 for the fix.

2. Anyone fetching a folder or copying a formula from a compromised qube can have existing files overwritten in dom0. Formula copies can also write unrelated files into `/srv/salt` as root. The report demonstrates file writes, not code execution.

3. PR #2 restricts extraction to the requested name, accepts only regular files and directories, and filters the formula names returned by the qube.

4. The qube controls both the archive and the formula list. Checking only for symlinks leaves other unwanted entries untouched, and the check itself can fail. Restricting what dom0 accepts addresses both problems.

5. I'd check that the fix rejects unexpected archive entries without overwriting existing files, handles failed archive inspection safely, and still copies legitimate nested folders and formulas. I'd also ask what counts as a valid formula name.

6. I would have skimmed these sentences:

   > I read [`qubes_helper/core.py` at main 53da352](https://github.com/Gizooyx/qubes-os-helper/blob/53da352311b1644cb6a540229494e5bfd26d3c6c/qubes_helper/core.py) before writing this.

   > Both commands returned rc=0.

   > Written with AI assistance: the AI found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, and no person re-ran the steps by hand.

7. Yes. The visible reproduction covers the folder transfer. I'd open the section to see the evidence for the separate root writes into `/srv/salt` and whether the fix was tested against both cases.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1-v2/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a single title line, tagged as a high-severity security issue (`[sec:high]`), about a qube-to-dom0 file-write problem in the folder and Salt formula copy paths of `qubes-os-helper`. It indicates that when a user copies a folder or a Salt formula from a qube into dom0, the source qube can write other, unintended files into dom0. Because the rendered file contains only the title and no body, it does not explain the mechanism or say whether a fix is proposed.

2. What is stated: when a user copies a folder or a Salt formula from a qube to dom0, that qube can write other files into dom0, which affects any `qubes-os-helper` user pulling folders or Salt formulas from an untrusted or compromised qube. What is not stated: the specific mechanism used to write those files, which dom0 paths or privilege levels are reachable (for example user home files versus root-owned files under `/srv/salt`), and whether copying a single file through the File Transfer tab is also affected.

3. Not stated. The rendered text is only a title line and does not describe any code change or even clarify whether this is an issue report or a pull request.

4. Not stated.

5. First, I would need the full body, a concrete reproducer, and the diff if this is a pull request. Since `qubes_helper/tabs/file_transfer.py` and `qubes_helper/tabs/salt_formulas.py` both go through `build_safe_remote_tar_extract_script` in `qubes_helper/core.py`, I would check which gap in the current tar-extraction path is being hit: whether the untrusted qube can send extra archive members outside the requested name into the destination directory (which defaults to the dom0 home directory in File Transfer and `/srv/salt` under `sudo` in Salt Formulas), bypass the current symlink-only listing check via hard links, device/special files, or crafted tar headers, or abuse preserved ownership and permission bits when extracting with `sudo`. I would also ask why the title says "a folder or Salt formula" when the File Transfer tab runs the same extraction helper for single files too, and whether single-file transfers are affected and covered by the fix. Before merging a patch, I would verify that `core.py` stays Qt-free, that extraction confines all members to the expected target and rejects unsafe member types and pre-existing symlink traps in both user and `sudo` modes, that normal file, folder, and formula copies still work, and that `tests/test_core.py` covers both the exploit case and normal transfers.

6. None. The entire rendered text is a single short title line, and I read all of it.

7. There is no "Testing and verification" section (or any collapsed section) in the rendered text because only the title is shown. If this were a full report or pull request that included one, I would open it: for a `[sec:high]` qube-to-dom0 write bug, I would want to see a concrete before-and-after reproduction demonstrating that the qube can write an unintended file into dom0 before the change and is blocked afterward without breaking normal transfers.
