A compromised qube controls the archive and formula names when you copy a folder or Salt formula from it. Its tar archive can add files beside a folder fetched into dom0's `~` or as root in `/srv/salt`. On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc` and wrote `top.sls` and `_modules/qube_module.py` as root. A replaced `~/.bashrc` will run the qube's commands in dom0's next terminal.

The qube can leave a symlink that redirects a later fetch of the same folder outside the destination. A hard link can add dom0's `~/.bash_history` to the folder, exposing it when you later send the folder to a qube. Affected actions: File transfer (qube to dom0) and Salt formulas (Detect then Copy).

- The symlink check piped the listing into `grep -q` under `pipefail`. Tar could fail on a truncated archive, or be killed by SIGPIPE after grep matched. Either way the check read as "no symlink", and tar then extracted the link.
- Formula detection accepted any name the qube returned, including Salt's own directories and `top.sls`.

- Tar extracts only the requested name literally, without decoding it or parsing options.
- The script collects member types first, so a tar failure stops extraction. It accepts only plain files and folders because the listing can't distinguish internal hard links from links to existing dom0 files.
- Because the qube runs the scan, dom0 accepts only names starting with a letter or digit and containing only letters, digits, hyphens or underscores.

The helper now rejects folders containing hard links (such as `cp -al` backups) or special files with an error. It no longer offers formulas with invalid names, including dotted names.

Copied formulas keep archive ownership and modes, including the setuid bits in #1, which grant no extra access because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged).

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #1

Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
