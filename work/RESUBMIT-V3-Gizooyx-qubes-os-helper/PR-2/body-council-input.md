A compromised qube that the user copies a folder or a Salt formula from controls the archive its `tar` sends back over `qvm-run --pass-io`, and the folder names its formula scan prints. With that, it can write files in dom0 that the user didn't ask for. Those files land beside a folder fetched into `~` (for example `~/.bashrc`), and as root in `/srv/salt` (`top.sls`, `_modules/`). I showed this on Qubes OS 4.3.2 with a qube standing in for a compromised one. The qube's `.bashrc` replaced dom0's, and `top.sls` and `_modules/qube_module.py` were written into the Salt folder as root. A replaced `~/.bashrc` will run the qube's commands in dom0's next terminal.

The qube can also leave a symlink that a later fetch of the same folder writes through, outside the destination. It can also make a file dom0 already has part of the fetched folder, such as a hard link to `~/.bash_history`. Sending that folder to a qube later then sends the file. All of this needs the user to copy a folder (File transfer tab, qube to dom0) or a formula (Salt formulas tab, Detect then Copy) from that qube.

What went wrong:

- The generated script extracted every member of the archive, not only the requested folder or formula.
- The symlink check piped the listing into `grep -q` under `pipefail`. Tar could fail on a truncated archive, or be killed by SIGPIPE after grep matched. Either way the check read as "no symlink", and tar then extracted the link.
- The check refused only symlinks, so a hard link in the folder could name a file dom0 already has.
- Formula detection listed any name the qube printed, including Salt's own `_grains`, `_modules` and `top.sls`.

What this changes:

- Only the requested name is extracted. It is taken literally (`--` and `--no-unquote`), so a name picked from the qube's listing can't become a tar option or be decoded.
- The member types are collected before the check, so a failing tar stops the script. Anything other than plain files and folders is refused. I chose an allow-list over adding hard links to the symlink check, because the listing can't tell a hard link inside the folder from one that names a file dom0 already has.
- Formula detection from a qube keeps only plain names: letters, digits, `-` and `_`, not starting with `_` or `-`. The filter runs in dom0, because the scan itself runs in the qube. The list of formulas already in `/srv/salt` is unchanged.

Two things that used to work are now refused. A folder that holds two names for one file (for example a `cp -al` backup), or any special file, now stops with the refusal message. A formula folder whose name doesn't fit the rule (for example one with a dot, or one starting with `_`) is no longer offered for copying.

Issue #1 also lists setuid bits. Copied formula files keep the owner and mode bits from the archive, as before. Only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged), so those bits give no one else access.

The tests are in their own commit, one per case above. `pytest tests/` passes 123 tests, and the 4 new ones fail without the fix.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2, with a throwaway Fedora 44 qube without network standing in for a compromised one and answering with prepared archives. In dom0 I ran the helper's own functions with the arguments the tabs pass, through `bash -c` as the GUI's runner does. I did this for `main`, for this branch, and for this branch with the fix reverted. `main` and the revert let every crafted case through, and this branch blocked all of them. A plain folder, a folder with a space in its name, a single file and a valid formula still copied with matching SHA-256, and the local formula list still showed every formula. A folder named `--to-command=touch PWNED` copied as a folder and ran nothing. I didn't test the GUI itself.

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
