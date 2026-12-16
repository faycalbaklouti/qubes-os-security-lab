A compromised qube controls the archive and formula names when you copy a folder or Salt formula from it. Its tar archive can add files beside a folder fetched into dom0's `~` or as root in `/srv/salt`. The test qube replaced dom0's `.bashrc`. It also wrote `top.sls` and `_modules/qube_module.py` as root. The next dom0 terminal will run the qube's commands.

The qube can leave a symlink to redirect a later fetch of that folder outside the destination. A hard link can add dom0's `~/.bash_history` to the folder, exposing it when you later send the folder to a qube. Affected actions: File transfer (qube to dom0) and Salt formulas (Detect then Copy).

Formula detection on `main` accepts any name the qube returns, including Salt's own directories and `top.sls`. With this change:

- Tar extracts only the requested name without decoding it or treating it as an option.
- The script lists member types first and stops if tar fails. It accepts only plain files and folders because the listing can't distinguish internal hard links from links to existing dom0 files.
- Because the qube runs the scan, dom0 accepts only names starting with a letter or digit and containing only letters, digits, hyphens or underscores.

The helper now reports an error and rejects folders containing hard links or special files. It hides invalid formula names, including dotted ones.

Copied formulas keep archive ownership and modes, including the setuid bits in #1, which grant no extra access because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged).

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #1

Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
