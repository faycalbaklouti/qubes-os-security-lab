# Council RESUBMIT-V3-Gizooyx-qubes-os-helper-2-body-v2, round 1 (prose, Gizooyx/qubes-os-helper), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-v2.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 35 s |
| reader body-v2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-v2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Gizooyx-qubes-os-helper-2-body-v2/round-1/cut-body-v2.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I showed this on Qubes OS 4.3.2: the test qube replaced dom0's `.bashrc` and wrote `top.sls` and `_modules/qube_module.py` as root." WITH "The test qube replaced dom0's `.bashrc`. It also wrote `top.sls` and `_modules/qube_module.py` as root."
- REPLACE "A replaced `~/.bashrc` will run the qube's commands in dom0's next terminal." WITH "The next dom0 terminal will run the qube's commands."
- REPLACE "The qube can leave a symlink that redirects a later fetch of the same folder outside the destination." WITH "The qube can leave a symlink to redirect a later fetch of that folder outside the destination."
- REPLACE "Tar extracts only the requested name, taken literally, without decoding it or treating it as an option." WITH "Tar extracts only the requested name without decoding it or treating it as an option."
- REPLACE "The script collects member types first, so a tar failure stops extraction." WITH "The script lists member types first and stops if tar fails."
- REPLACE "The helper now rejects folders containing hard links (such as `cp -al` backups) or special files with an error." WITH "The helper now reports an error and rejects folders containing hard links or special files."
- REPLACE "It no longer offers formulas with invalid names, including dotted names." WITH "It hides invalid formula names, including dotted ones."
- REPLACE "A plain folder, a folder with a space in its name, a file and a valid formula copied with matching SHA-256;" WITH "Two folders (one with a space in its name), a file and a valid formula copied with matching SHA-256."
- REPLACE "the local formula list stayed complete and copying `--to-command=touch PWNED` as a folder ran nothing." WITH "The local formula list stayed complete. Copying the folder `--to-command=touch PWNED` ran nothing."

### Reader

1. Copying a folder or Salt formula from a compromised qube can let it overwrite unrelated files in dom0 or expose dom0 files on a later transfer. The change restricts what tar extracts and which formula names dom0 accepts.

2. Users who run File transfer (qube to dom0) or Salt formulas (Detect then Copy) against a compromised qube are affected. The qube can replace dom0’s `.bashrc`, write Salt files as root, redirect a later fetch through a symlink, or expose shell history through a hard link.

3. Tar extracts only the requested name literally. The helper checks archive member types before extraction, rejects links and special files, and stops if tar fails. Formula detection hides names that don’t match the new naming rules. Formula ownership and permissions are preserved.

4. The qube controls both the archive and the formula scan results, so dom0 must check both. The archive listing can’t distinguish harmless internal hard links from links to existing dom0 files, so the helper rejects both.

5. I’d check whether extraction remains confined when the destination already contains a symlink, whether legitimate formulas with dotted names are common, and whether preserving setuid bits is safe if `/srv/salt` permissions differ from the packaged defaults.

6. I skimmed these sentences:
   - “It also wrote `top.sls` and `_modules/qube_module.py` as root.”
   - “Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. I’d want to see the before and after results for both transfer paths, especially the later fetch through a symlink, and confirm that ordinary folder and formula copies still work.
