When you copy a folder or Salt formula from a compromised qube, it controls both the tar archive returned over `qvm-run --pass-io` and the formula names. It can write unrequested files in dom0 beside a folder fetched into `~`, such as `~/.bashrc`. It can also write as root in `/srv/salt`. On Qubes OS 4.3.2, the test qube replaced dom0's `.bashrc`. It also wrote `top.sls` and `_modules/qube_module.py` as root. A replaced `~/.bashrc` will run the qube's commands in dom0's next terminal.

The qube can also leave a symlink that a later fetch of the same folder writes through, outside the destination. A hard link can include an existing dom0 file such as `~/.bash_history` in the folder. Sending the folder to a qube later sends that file too. The affected actions are File transfer (qube to dom0) and Salt formulas (Detect then Copy).

- The script extracted the entire archive.
- The symlink check piped the listing into `grep -q` under `pipefail`. Tar could fail on a truncated archive, or be killed by SIGPIPE after grep matched. Either way the check read as "no symlink", and tar then extracted the link.
- The check rejected symlinks but allowed hard links.
- Formula detection accepted any name the qube returned, including Salt's own directories and `top.sls`.

The fix:

- Tar extracts only the requested name literally (`--` and `--no-unquote`), without decoding it or treating it as an option.
- The script collects member types before checking them, so a tar failure stops extraction. It accepts only plain files and folders because the listing can't distinguish internal hard links from links to existing dom0 files.
- Since the scan runs in the qube, dom0 filters remote formula names. They must start with a letter or digit and contain only letters, digits, hyphens or underscores.

 The helper now reports an error and refuses folders containing hard links (such as `cp -al` backups) or special files. The helper no longer offers formulas whose names break this rule, such as names containing a dot.

Copied formulas retain archive ownership and modes, including the setuid bits in #1. These grant no additional access because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged).

A separate commit adds one test per case.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2, with a throwaway Fedora 44 qube without network standing in for a compromised one and answering with prepared archives. In dom0 I ran the helper's own functions with the arguments the tabs pass, through `bash -c` as the GUI's runner does. On `main` and with the fix reverted, every crafted case got through. This branch blocked them all. `pytest tests/`: 123 passed; all 4 new tests fail without the fix. A plain folder, a folder with a space in its name, a single file and a valid formula still copied with matching SHA-256, and the local formula list still showed every formula. A folder named `--to-command=touch PWNED` copied as a folder and ran nothing. I didn't test the GUI itself.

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

Written with AI assistance: AI models found the bug, wrote the patch, the tests and this text, reviewed them and ran the tests on Qubes OS 4.3.2, and nothing was checked by hand.
