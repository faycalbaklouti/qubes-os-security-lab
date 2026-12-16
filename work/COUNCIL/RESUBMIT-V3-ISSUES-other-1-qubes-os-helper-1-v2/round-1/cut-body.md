### Commitment

I read [`qubes_helper/core.py` at main 53da352](https://github.com/Gizooyx/qubes-os-helper/blob/53da352311b1644cb6a540229494e5bfd26d3c6c/qubes_helper/core.py) before writing this. PR #2 has the fix, tests and proof page.

### Software version

qubes-os-helper main 53da352 (13 Aug 2026), on Qubes OS 4.3.2.

### Brief summary

When you fetch a folder or copy a formula from a compromised qube, it controls the tar archive and formula list returned over qvm-run. It can write to dom0's home folder and, as root, to /srv/salt. In my test, fetching `payload` replaced the destination's existing `.bashrc` with the qube's. Copying `myformula` also wrote `top.sls` and `_modules/qube_module.py` as root. Detect listed `_grains`, `_modules` and `top.sls` as formulas. Both commands returned rc=0.

 `tar xzf` in `build_safe_remote_tar_extract_script()` extracts every member of the qube's archive instead of only the requested name. The check before it looks only for symlinks (`grep -q '^l'`), so hard links, FIFOs and devices pass, and the check is skipped when tar fails or gets SIGPIPE on a long listing. `detect_formulas()` accepts any line the qube prints as a formula name.

/srv/salt matters because Salt [syncs the custom modules in `_modules/` during a highstate](https://docs.saltproject.io/en/latest/ref/modules/index.html), and `top.sls` decides which states a highstate applies. I didn't run a highstate or demonstrate module execution.

PR #2 extracts only the requested name, accepts only plain files and folders in the archive, and filters the qube's formula list to plain names. Until you install the fix, don't fetch folders or copy formulas from a qube you don't trust with dom0.

### Steps to reproduce

Use a scratch folder, not the real home folder (the tab's default destination).

1. In a test qube, put a wrapper named `tar` in front of the real one that answers `tar czf - ... payload` with an archive holding `payload/` and `.bashrc`.
2. In dom0: `mkdir ~/helper-test && echo original > ~/helper-test/.bashrc`
3. In the File transfer tab, fetch `payload` from that qube into `~/helper-test`.
4. In dom0: `cat ~/helper-test/.bashrc`

### Expected behavior

Only `~/helper-test/payload` is written; `~/helper-test/.bashrc` still says `original`.

### Actual behavior

`~/helper-test/.bashrc` is the qube's file.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on 16 Dec 2026 on bare-metal Qubes OS 4.3.2, with dom0 running the helper's own code from main 53da352 against a Fedora 44 qube whose tar sends a prepared archive. The requested folder and formula arrived alongside the extra files. I called the tabs' functions with the same arguments without clicking the GUI buttons. I ran the generated script with `bash -c` as the GUI does. Scratch folders stood in for the home folder and /srv/salt. PR #2 tests the fixed behaviour. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1036fbe59f8cb79d00b0395d8d2557ab64ef05d3/proofs/Gizooyx__qubes-os-helper__2-r3/README.md).

</details>

<details><summary>Decisive lines (trace-live.log, lines 20, 22 and 23)</summary>

```
[stock] TEST 1 Salt tab Detect over qvm-run -> names=['_grains', '_modules', 'my-valid-formula', 'top.sls'] err=None
[stock] TEST 2 Fetch 'payload' into ~, the qube adds .bashrc -> rc=0; ~/.bashrc: 'echo written by the qube'; ~/payload/notes.txt: 'requested folder'
[stock] TEST 3 Copy formula 'myformula' into /srv/salt, the qube adds top.sls and _modules/ -> rc=0; top.sls: '# written by the qube'; _modules/qube_module.py: '# written by the qube' (uid 0); myformula/init.sls: 'myformula: {}'
```

</details>

Written with AI assistance: the AI found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, and no person re-ran the steps by hand.
