# FACTS: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101

Title: `Quote password hash in sys-gui pillars [bug:low]` (the commit subject plus the tag).
Kind: bug, priority low. No security claim.

## V (visible)

- Symptom: with the sys-gui-vnc or sys-gui-gpu pillar top enabled in dom0, Salt can't render that pillar
  when the first user in the `qubes` group has a locked password (`!!` or `!$6$...`) or the field `*`.
  Salt states in dom0 then fail to apply, including ones unrelated to sys-gui.
- Who and when: dom0 users who set up sys-gui-vnc or sys-gui-gpu with these formulas, and whose dom0 user
  password field is locked or `*`. That is uncommon.
- Cause: both pillar files copy that password field from /etc/shadow into YAML without quotes, so YAML
  reads a leading `!` as a tag and `*` as an alias.
- Change: single-quote the value in both files. The rendered value stays the same string for ordinary
  hashes and empty fields. A crypt hash and the lock markers `!`, `!!` and `*` contain no single quote.

## T (bold Testing and verification spoiler), 3-5 plain sentences

- Tested in dom0 of a bare-metal Qubes OS 4.3.2 install with Salt 3007.15. The host RPM was built from
  this branch and from its base, and each was installed in dom0 with the signed stock 4.3.19 package as a
  third arm. The signed stock package was reinstalled afterwards.
- Each case bound a test file over /etc/shadow in a private mount namespace, so the real file wasn't
  read. Five password fields: a normal `$6$` hash, `!!`, `!$6$...`, `*` and empty.
- For each: `qubesctl pillar.get` of both keys and `qubesctl state.sls qvm.default-guivm test=True` (a state
  unrelated to sys-gui).
- Before (stock 4.3.19, and the base build, i.e. the fix reverted): `!!`, `!$6$...` and `*` give
  `Pillar render error` and the state run exits 1. After (this branch): all five values render, and
  the state run exits 0.
- Regression: a normal hash and an empty field render the same as on stock (the empty field still
  gives the existing default hash).
- Not tested: a real sys-gui-vnc or sys-gui-gpu qube; the change is only in how dom0 renders these two files.
- Proof page (full log, scripts, RPM hashes): PROOF_URL

## F (plain folds, decisive lines only, copied from e2e-pr101.log)

Fold "Before: stock 4.3.19, password field `!!`":
```
$ qubesctl pillar.get qvm:sys-gui-vnc-vm:password-hash
[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
$ qubesctl state.sls qvm.default-guivm test=True
[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-gpu' failed. Please see master log for details.
exit status 1
```

Fold "After: this branch, password field `!!`":
```
$ qubesctl pillar.get qvm:sys-gui-vnc-vm:password-hash
local:
    !!
$ qubesctl state.sls qvm.default-guivm test=True
Succeeded: 1 (unchanged=1, changed=1)
Failed:    0
exit status 0
```

Fold "Revert: base e0836d54, password field `*`":
```
$ qubesctl pillar.get qvm:sys-gui-gpu-vm:password-hash
[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-gpu' failed. Please see master log for details.
$ qubesctl state.sls qvm.default-guivm test=True
exit status 1
```

## P (proof page only)

Lab, package and kernel versions, RPM sha256, the build script, all 30 case outputs, the restore
(`rpm -V` clean, pillar tops back to `qvm.top`).

## X (leave out)

- The earlier version of this PR and its `123456` change: dropped, not mentioned.
- Where the hash goes in the GUI qube: separate tracker note.
- Lab names, lane names, KSM, model names (the disclosure sentence is added by the lane, not the writer).

## Trailer

`Fixes QubesOS/qubes-issues#11389` (the issue's pending edit narrows it to this render failure).
