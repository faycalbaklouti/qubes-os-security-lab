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
