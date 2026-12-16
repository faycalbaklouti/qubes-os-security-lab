# FACTS: Gizooyx/qubes-os-helper#2 (for the prose step)

Written after the shape review said ship, from the final diff (base `main` 53da352; commits `Copy only the requested folder or formula from a qube` and `Test what a qube's archive can add to dom0`; tree cf56cba5, code and tests written again on 16 Dec with the same behaviour) and the proof page https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/Gizooyx__qubes-os-helper__2-r3/README.md. Write the body again from this list: nothing of the current body is reused, because it describes a first version of the code that this revision replaces.

Placement: V = visible text; T = inside the bold `<details><summary><strong>Testing and verification</strong></summary>` fold; F = a lower plain fold under it, decisive lines only; P = proof page only (don't write it); X = leave out.

Title (for reference, not part of the body): `Copy only the requested folder or formula from a qube [sec:high]`.

## Security grounds (V, first, before any code name)

- A compromised qube that the user copies a folder or a Salt formula from with this dom0 tool controls the archive its `tar` sends back over `qvm-run --pass-io`, and the folder names its formula scan prints.
- Across the qube-to-dom0 boundary it can write files in dom0 the user didn't ask for: beside a folder fetched into the default destination `~` (for example `~/.bashrc`), and as root into `/srv/salt` (`top.sls`, `_modules/`).
- It can also leave a symlink that a later fetch of the same folder writes through, outside the destination, and make a file dom0 already has part of the fetched folder (a hard link to `~/.bash_history`), so that sending the folder to a qube later sends that file.
- Precondition: the user copies a folder (File transfer tab, qube to dom0) or a formula (Salt formulas tab, Detect then Copy) from that qube. The code itself says the "qube is not assumed trustworthy here".
- Shown on bare-metal Qubes OS 4.3.2, with a qube standing in for a compromised one: dom0's `.bashrc` replaced by the qube's, `top.sls` and `_modules/qube_module.py` written into the Salt folder as root.
- Consequence, not run (V, one clause, with "will"): a replaced `~/.bashrc` will run the qube's commands in dom0's next terminal.

## Cause (V, short)

1. The generated script extracted every member of the archive the qube sent, not only the requested folder or formula.
2. The symlink check piped the listing into `grep -q` under `set -o pipefail`. When tar failed on a truncated archive, or was killed by SIGPIPE after grep matched on a long listing, the `if` condition failed, which reads as "no symlink", and tar then extracted the link.
3. The check refused only symlinks. A hard link in the requested folder can name a file dom0 already has in the destination.
4. Formula detection listed any name the qube printed, including Salt's own `_grains`, `_modules` and `top.sls`.

## The change (V, in behaviour terms)

- Only the requested name is extracted, taken literally (`--` and `--no-unquote`, so a name picked in the qube's listing can't become a tar option or be decoded).
- The member types are collected before the check, so a failing tar stops the script, and anything other than plain files and folders is refused.
- Formula detection accepts only plain names from a qube (letters, digits, `-` and `_`, not starting with `_` or `-`). The filter is on the dom0 side, since the scan itself runs in the qube. The list of formulas already in `/srv/salt` is unchanged.
- Tests are in their own commit, in the existing test classes, one per case above; each fails without the fix.

## Why this design (V, one clause at most, only if it helps)

- Each change sits in the one function both tabs already call. An allow-list instead of adding hard links to the symlink check: the listing can't tell a hard link between two files of the folder from one that names a file dom0 already has.

## Limits and behaviour changes

- V (changes the merge decision): a folder that holds two names for one file (hard-linked files, for example a `cp -al` backup), or any special file, is now refused with the message; the old code copied it.
- V (changes the merge decision): a formula folder in a qube whose name doesn't fit the rule (for example one with a dot, or one starting with `_`) is no longer offered for copying.
- V, one clause (issue #1 lists setuid bits, and this PR closes it): copied formula files keep the owner and mode bits from the archive, as before, because only root can enter `/srv/salt` (`drwxr-x--- root:root` as packaged), so those bits give no one else access.
- P: the refusal message no longer ends with the CVE reference, which fits symlinks only; the docstring keeps it.

## Testing and verification (T: three to five plain sentences, then the proof link)

- Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, GNU tar 1.35), a throwaway Fedora 44 qube without network standing in for a compromised one, answering the helper's requests with prepared archives. dom0 ran the helper's own functions with the arguments the tabs pass, through `bash -c` as the GUI's command runner does, for `main`, this branch and this branch with the fix reverted.
- Before and after: `main` and the revert let every crafted case through; this branch blocked all of them.
- Normal use: a plain folder, a folder with a space in its name, a single file and a valid formula copied with matching SHA-256; the local formula list still showed every formula in the Salt folder; a folder named `--to-command=touch PWNED` copied as a folder and ran nothing.
- Unit tests: `pytest tests/` passes 119 tests on `main`, 119 at the fix commit and 123 with the tests commit; the 4 new tests fail on `main` and with the fix reverted.
- Not tested: the GUI itself (the run calls the same functions with the same arguments and runs the scripts the way the GUI's runner does).
- Proof page with the full logs, the harness and the per-step model list: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/Gizooyx__qubes-os-helper__2-r3/README.md

## Decisive lines (F, one plain fold, verbatim, nothing else)

```
$ sudo bash run_all.sh      # in dom0: every case, for main ([stock]) and this branch ([patched])
[stock] TEST 1 Salt tab Detect over qvm-run -> names=['_grains', '_modules', 'my-valid-formula', 'top.sls'] err=None
[patched] TEST 1 Salt tab Detect over qvm-run -> names=['my-valid-formula'] err=None
[stock] TEST 2 Fetch 'payload' into ~, the qube adds .bashrc -> rc=0; ~/.bashrc: 'echo written by the qube'; ~/payload/notes.txt: 'requested folder'
[patched] TEST 2 Fetch 'payload' into ~, the qube adds .bashrc -> rc=0; ~/.bashrc: "dom0's own .bashrc"; ~/payload/notes.txt: 'requested folder'
[stock] TEST 3 Copy formula 'myformula' into /srv/salt, the qube adds top.sls and _modules/ -> rc=0; top.sls: '# written by the qube'; _modules/qube_module.py: '# written by the qube' (uid 0); myformula/init.sls: 'myformula: {}'
[patched] TEST 3 Copy formula 'myformula' into /srv/salt, the qube adds top.sls and _modules/ -> rc=0; top.sls: "# dom0's own top file"; _modules/qube_module.py: absent; myformula/init.sls: 'myformula: {}'
```

## References and ending (V, last lines)

- `Fixes #1`
- Don't write an AI-assistance or model line: the lane adds the disclosure sentence after the text is final.

## Left out on purpose (X)

The first version's flags (`--no-same-owner --no-same-permissions --no-wildcards`) and its name guard, and why they were dropped; earlier drafts; host names, versions beyond those above, KSM; how the problems were found; the review rounds.
