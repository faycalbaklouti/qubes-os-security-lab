### Software version

main 53da352 (13 Aug 2026), the current head. No releases are tagged.

### Brief summary

A compromised qube that you fetch a folder or copy a Salt formula from controls the tar archive and the formula list it sends back over qvm-run. It can use them to write files into dom0's home folder, and into /srv/salt as root.  Fetching a folder overwrote the target folder's .bashrc with the qube's copy. Copying a formula also wrote a top file and a Salt module, both owned by root.

 The only visible sign is Detect listing Salt folders such as `_grains` as formulas. Salt syncs custom modules from /srv/salt and runs them as root in dom0 at the next highstate ([Salt docs](https://docs.saltproject.io/en/latest/topics/grains/index.html)). top.sls decides which states a highstate applies.

Three causes in [core.py](https://github.com/Gizooyx/qubes-os-helper/blob/53da352311b1644cb6a540229494e5bfd26d3c6c/qubes_helper/core.py):

- `tar xzf` in build_safe_remote_tar_extract_script() extracts the entire archive, not just the requested name.
- The preceding check catches only symlinks, allowing hard links, FIFOs and devices. The check is skipped if tar fails or gets SIGPIPE on a long listing.
- detect_formulas() accepts any line the qube prints as a formula name.

PR #2 fixes all three. It extracts only the requested name, accepts only plain files and folders, and accepts only plain formula names. Until #2 is merged, don't fetch folders or copy formulas from a qube you don't trust with dom0.

### Steps to reproduce

1. In a test qube, put a wrapper named `tar` in front of the real one. When asked to pack `payload`, it should send an archive that also holds a `.bashrc`.
2. In dom0, open the File transfer tab and fetch `payload` from that qube into the home folder.
3. In dom0, run `cat ~/.bashrc`.

### Expected behavior

Only ~/payload is written.

### Actual behavior

~/.bashrc is the qube's file.

<details><summary><strong>Decisive lines</strong></summary>

Live run on bare-metal Qubes OS 4.3.2, GNU tar 1.35, helper main 53da352, 16 Dec 2026:

```
[stock] TEST 1 Salt tab Detect over qvm-run -> names=['_grains', '_modules', 'my-valid-formula', 'top.sls'] err=None
[stock] TEST 2 Fetch 'payload' into ~, the qube adds .bashrc -> rc=0; ~/.bashrc: 'echo written by the qube'; ~/payload/notes.txt: 'requested folder'
[stock] TEST 3 Copy formula 'myformula' into /srv/salt, the qube adds top.sls and _modules/ -> rc=0; top.sls: '# written by the qube'; _modules/qube_module.py: '# written by the qube' (uid 0); myformula/init.sls: 'myformula: {}'
```

I didn't click the GUI buttons. The run called the same functions the tabs call, with the same arguments, and ran the generated script with `bash -c` the way the GUI's command runner does. Scratch folders stood in for the home folder and /srv/salt. The tests and the proof page are in #2.

</details>

Written with AI assistance: the AI found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text. No person re-ran the steps by hand.
