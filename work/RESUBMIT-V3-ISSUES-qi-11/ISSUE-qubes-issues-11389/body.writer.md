### Qubes OS release

4.3.2 (qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1)

### Brief summary

If you enable the `qvm.sys-gui-vnc` pillar top, Salt in dom0 can't render the pillar when the first member of the `qubes` group has a locked password field such as `!!`. That breaks setting up an interface qube with these formulas. An ordinary password hash renders fine. The `sys-gui-gpu` pillar has the same lines.

### Steps to reproduce

Run these as root in dom0. Step 3 binds a test file over `/etc/shadow` in a private mount namespace, so Salt never reads the real file and no account changes.

1. Enable the pillar top. If `/srv/pillar/_tops/base/` already lists `qvm.sys-gui-vnc.top`, skip this and the `top.disable` in step 4.
   ```
   qubesctl top.enable qvm.sys-gui-vnc pillar=true
   ```
2. Write a test file with a locked password for the first member of the `qubes` group:
   ```
   u=$(getent group qubes | cut -d: -f4 | cut -d, -f1)
   printf 'root:*:20000:0:99999:7:::\n%s:!!:20000:0:99999:7:::\n' "$u" > /run/shadow-test
   chmod 600 /run/shadow-test
   ```
3. Read the pillar value:
   ```
   unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'
   ```
4. Clean up:
   ```
   rm -f /run/shadow-test ; qubesctl top.disable qvm.sys-gui-vnc pillar=true
   ```

### Expected behavior

`pillar.get` prints `!!`, the field from the test file.

### Actual behavior

The pillar fails to render with `SaltRenderError: did not find expected tag URI`.

<details><summary>Output of step 3</summary>

```
$ unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'
[CRITICAL] Rendering SLS 'qvm.sys-gui-vnc' failed, render error:
did not find expected tag URI
salt.exceptions.SaltRenderError: did not find expected tag URI
[CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
```

</details>

### Additional information

The pillar puts the hash into YAML without quotes. YAML then reads the unquoted `!!` as a tag: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/pillar/qvm/sys-gui-vnc.sls#L8-L21

On a bare-metal 4.3.2 dom0, a `!$6$...` or `*` field fails to render in the same way.

QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 quotes the hash. It also changes what an empty field gives, and the PR explains why.

Proof: PROOF_URL

Written with AI assistance: AI models found the bug, ran the steps in dom0 of a Qubes OS 4.3.2 test install and wrote this report, with nothing checked by hand.
