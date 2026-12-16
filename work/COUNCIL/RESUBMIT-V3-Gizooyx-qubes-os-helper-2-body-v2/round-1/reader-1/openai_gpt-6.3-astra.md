1. Copying a folder or Salt formula from a compromised qube can let it overwrite unrelated files in dom0 or expose dom0 files on a later transfer. The change restricts what tar extracts and which formula names dom0 accepts.

2. Users who run File transfer (qube to dom0) or Salt formulas (Detect then Copy) against a compromised qube are affected. The qube can replace dom0’s `.bashrc`, write Salt files as root, redirect a later fetch through a symlink, or expose shell history through a hard link.

3. Tar extracts only the requested name literally. The helper checks archive member types before extraction, rejects links and special files, and stops if tar fails. Formula detection hides names that don’t match the new naming rules. Formula ownership and permissions are preserved.

4. The qube controls both the archive and the formula scan results, so dom0 must check both. The archive listing can’t distinguish harmless internal hard links from links to existing dom0 files, so the helper rejects both.

5. I’d check whether extraction remains confined when the destination already contains a symlink, whether legitimate formulas with dotted names are common, and whether preserving setuid bits is safe if `/srv/salt` permissions differ from the packaged defaults.

6. I skimmed these sentences:
   - “It also wrote `top.sls` and `_modules/qube_module.py` as root.”
   - “Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.”

7. Yes. I’d want to see the before and after results for both transfer paths, especially the later fetch through a symlink, and confirm that ordinary folder and formula copies still work.
