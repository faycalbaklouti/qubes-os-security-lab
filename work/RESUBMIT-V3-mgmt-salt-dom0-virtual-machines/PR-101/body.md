The sys-gui-vnc and sys-gui-gpu pillars copy the password field of the first user in the qubes group from /etc/shadow into YAML without quotes. If that password is locked ("!!" or "!$6$...") or the field is "*", YAML reads it as a tag or an alias and the pillar fails to render. With either pillar enabled, even unrelated Salt states in dom0 fail to apply.

Single-quote the value in both files. Neither crypt hashes nor lock markers contain single quotes.

<details><summary><strong>Testing and verification</strong></summary>

I tested in dom0 of a bare-metal Qubes OS 4.3.2 install with Salt 3007.15. I compared the signed stock 4.3.19 package with builds of the base commit and this branch. For each one I bound a test file over /etc/shadow in a private mount namespace and tried five password fields: a normal `$6$` hash, `!!`, `!$6$...`, `*` and an empty field. On stock and the base build, `!!`, `!$6$...` and `*` gave a pillar render error, and `qubesctl state.sls qvm.default-guivm test=True` exited 1. With this branch all five fields rendered and the state run exited 0; a normal hash and an empty field rendered the same as on stock. I didn't test a real sys-gui-vnc or sys-gui-gpu qube. The full log, scripts and RPM hashes are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash/README.md.

</details>

<details><summary>Before: stock 4.3.19, password field <code>!!</code></summary>

```
$ qubesctl pillar.get qvm:sys-gui-vnc-vm:password-hash
[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
$ qubesctl state.sls qvm.default-guivm test=True
[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-gpu' failed. Please see master log for details.
exit status 1
```

</details>

<details><summary>After: this branch, password field <code>!!</code></summary>

```
$ qubesctl pillar.get qvm:sys-gui-vnc-vm:password-hash
local:
    !!
$ qubesctl state.sls qvm.default-guivm test=True
Succeeded: 1 (unchanged=1, changed=1)
Failed:    0
exit status 0
```

</details>

Fixes QubesOS/qubes-issues#11389

Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and tested the packages in dom0 of a Qubes OS 4.3.2 test install, with nothing checked by hand.
