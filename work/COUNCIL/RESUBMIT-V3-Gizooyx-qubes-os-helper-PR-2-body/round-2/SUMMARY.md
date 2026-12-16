# Council RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body, round 2 (prose, Gizooyx/qubes-os-helper), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2-input.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 41 s |
| reader body-r2-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2-input.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Gizooyx-qubes-os-helper-PR-2-body/round-2/cut-body-r2-input.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It can write unrequested files in dom0 beside a folder fetched into `~`, such as `~/.bashrc`. It can also write as root in `/srv/salt`." WITH "It can write unrequested files beside a folder fetched into dom0's `~`, such as `~/.bashrc`, or as root in `/srv/salt`."
- REPLACE "On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc`. It also wrote `top.sls` and `_modules/qube_module.py` as root." WITH "On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc` and wrote `top.sls` and `_modules/qube_module.py` as root."
- REPLACE "The affected actions are File transfer (qube to dom0) and Salt formulas (Detect then Copy)." WITH "Affected actions: File transfer (qube to dom0) and Salt formulas (Detect then Copy)."
- REPLACE "Tar extracts only the requested name literally (`--` and `--no-unquote`), without decoding it or treating it as an option." WITH "Tar extracts only the requested name, without decoding it or treating it as an option."
- REPLACE "The script collects member types before checking them, so a tar failure stops extraction." WITH "The script collects member types first, so a tar failure stops extraction."
- REPLACE "The helper no longer offers formulas whose names break this rule, such as names containing a dot." WITH "It no longer offers formulas with invalid names, such as those containing a dot."
- REPLACE "I ran this on bare-metal Qubes OS 4.3.2, with a throwaway Fedora 44 qube without network standing in for a compromised one and answering with prepared archives." WITH "On bare-metal Qubes OS 4.3.2, a throwaway Fedora 44 qube without network simulated a compromised qube by returning prepared archives."
- REPLACE "On `main` and with the fix reverted, every crafted case got through. This branch blocked them all." WITH "`main` and the revert let every crafted case through; this branch blocked them all."

### Reader

1. A compromised qube can write files outside the folder you ask the helper to copy into dom0. The PR restricts what tar extracts and which Salt formula names dom0 accepts.

2. Users who copy folders from a compromised qube into dom0 or use Salt formulas’ Detect then Copy action are affected. The qube can overwrite shell startup files, write Salt files as root, redirect later copies through symlinks, or cause private dom0 files to be sent out on a subsequent transfer.

3. The helper extracts only the requested name, checks archive member types before extraction, and stops if tar fails. It rejects links and special files and filters formula names in dom0. Copied formulas retain their ownership and modes.

4. The old pipeline could mistake a failed archive listing for a successful check. The listing also can't distinguish safe hard links from links to existing dom0 files. Formula names need validation in dom0 because the untrusted qube supplies them.

5. I'd check how extraction handles symlinks already present in the destination, whether valid existing formulas get excluded by the naming rule, and whether retaining setuid bits is safe if `/srv/salt` permissions differ from the packaged defaults.

6. I would have skimmed these sentences:

   > On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc` and wrote `top.sls` and `_modules/qube_module.py` as root.

   > A replaced `~/.bashrc` will run the qube's commands in dom0's next terminal.

   > Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.

7. Yes. I'd want to see the before and after results for repeated transfers and malformed archives, plus confirmation that ordinary folder and formula copies still work. The retained setuid bits also warrant a closer look at what was tested.
