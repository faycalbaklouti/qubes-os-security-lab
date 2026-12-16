A malicious template package installed with `qvm-template install` controls its file types, symlink targets and directory modes. `qvm-template` installs it without running its scripts, so the package shouldn't be able to read or change dom0 files. On Qubes OS 4.3.2, I showed that symlinks let one package truncate a 2048-byte file in the dom0 user's home to 512 bytes and another copy a 1 MiB file from there to the start of the new template's root volume. The signature must verify against an enabled repository's key unless the user installs a local package with `--nogpgcheck`, hence `[sec:low]`.

In `extract_rpm()`, `tar` recreates the package's symlinks. `truncate` and `qvm-template-postprocess` then follow them.

After extraction, reject packages containing anything other than regular files and directories, or any directory that can't be listed: `tar` restores directory modes from the package. Mode 0300 hides a symlink from the dom0 user's directory listing but still lets `truncate` reach it by path.  The latest packages for all 18 R4.3 templates in `templates-itl` and `templates-community` contain only regular files and directories their owners can list.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand.
