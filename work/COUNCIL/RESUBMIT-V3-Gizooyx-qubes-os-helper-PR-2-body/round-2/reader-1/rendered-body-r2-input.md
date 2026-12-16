When you copy a folder or Salt formula from a compromised qube, it controls both the tar archive returned over `qvm-run --pass-io` and the formula names. It can write unrequested files beside a folder fetched into dom0's `~`, such as `~/.bashrc`, or as root in `/srv/salt`. On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc` and wrote `top.sls` and `_modules/qube_module.py` as root. A replaced `~/.bashrc` will run the qube's commands in dom0's next terminal.

The qube can also leave a symlink that a later fetch of the same folder writes through, outside the destination. A hard link can include an existing dom0 file such as `~/.bash_history` in the folder. Sending the folder to a qube later sends that file too. Affected actions: File transfer (qube to dom0) and Salt formulas (Detect then Copy).

- The symlink check piped the listing into `grep -q` under `pipefail`. Tar could fail on a truncated archive, or be killed by SIGPIPE after grep matched. Either way the check read as "no symlink", and tar then extracted the link.
- Formula detection accepted any name the qube returned, including Salt's own directories and `top.sls`.

The fix:

- Tar extracts only the requested name, without decoding it or treating it as an option.
- The script collects member types first, so a tar failure stops extraction. It accepts only plain files and folders because the listing can't distinguish internal hard links from links to existing dom0 files.
- Since the scan runs in the qube, dom0 filters remote formula names. They must start with a letter or digit and contain only letters, digits, hyphens or underscores.

The helper now reports an error and refuses folders containing hard links (such as `cp -al` backups) or special files. It no longer offers formulas with invalid names, such as those containing a dot.

Copied formulas retain archive ownership and modes, including the setuid bits in #1. These grant no additional access because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged).

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #1

Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
