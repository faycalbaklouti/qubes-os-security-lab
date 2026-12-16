A compromised qube controls the archive and formula names when you copy a folder or Salt formula from it. Its tar archive can add files beside a folder fetched into dom0's `~` or as root in `/srv/salt`. On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc` and wrote `top.sls` and `_modules/qube_module.py` as root. A replaced `~/.bashrc` will run the qube's commands in dom0's next terminal.

The qube can leave a symlink that redirects a later fetch of the same folder outside the destination. A hard link can add dom0's `~/.bash_history` to the folder, exposing it when you later send the folder to a qube. Affected actions: File transfer (qube to dom0) and Salt formulas (Detect then Copy).

- The symlink check piped the listing into `grep -q` under `pipefail`. Tar could fail on a truncated archive, or be killed by SIGPIPE after grep matched. Either way the check read as "no symlink", and tar then extracted the link.
- Formula detection accepted any name the qube returned, including Salt's own directories and `top.sls`.

- Tar extracts only the requested name literally, without decoding it or parsing options.
- The script collects member types first, so a tar failure stops extraction. It accepts only plain files and folders because the listing can't distinguish internal hard links from links to existing dom0 files.
- Because the qube runs the scan, dom0 accepts only names starting with a letter or digit and containing only letters, digits, hyphens or underscores.

The helper now rejects folders containing hard links (such as `cp -al` backups) or special files with an error. It no longer offers formulas with invalid names, including dotted names.

Copied formulas keep archive ownership and modes, including the setuid bits in #1, which grant no extra access because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged).

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, a disposable offline Fedora 44 qube returned prepared archives. In dom0 I ran the helper functions with the tabs' arguments through `bash -c`, as the GUI does. `main` and the revert let every crafted case through; this branch blocked them all.  A plain folder, a folder with a space in its name, a file and a valid formula copied with matching SHA-256; the local formula list stayed complete and copying `--to-command=touch PWNED` as a folder ran nothing. I didn't test the GUI itself.

Full logs and the harness: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

```
$ sudo bash run_all.sh      # in dom0: every case, for main ([stock]) and this branch ([patched])
[stock] TEST 1 Salt tab Detect over qvm-run -> names=['_grains', '_modules', 'my-valid-formula', 'top.sls'] err=None
[patched] TEST 1 Salt tab Detect over qvm-run -> names=['my-valid-formula'] err=None
[stock] TEST 2 Fetch 'payload' into ~, the qube adds .bashrc -> rc=0; ~/.bashrc: 'echo written by the qube'; ~/payload/notes.txt: 'requested folder'
[patched] TEST 2 Fetch 'payload' into ~, the qube adds .bashrc -> rc=0; ~/.bashrc: "dom0's own .bashrc"; ~/payload/notes.txt: 'requested folder'
[stock] TEST 3 Copy formula 'myformula' into /srv/salt, the qube adds top.sls and _modules/ -> rc=0; top.sls: '# written by the qube'; _modules/qube_module.py: '# written by the qube' (uid 0); myformula/init.sls: 'myformula: {}'
[patched] TEST 3 Copy formula 'myformula' into /srv/salt, the qube adds top.sls and _modules/ -> rc=0; top.sls: "# dom0's own top file"; _modules/qube_module.py: absent; myformula/init.sls: 'myformula: {}'
```

</details>

Fixes #1

Written with AI assistance: AI models found the bug, wrote the patch, tests and text, and ran the tests on Qubes OS 4.3.2, with nothing checked by hand.
