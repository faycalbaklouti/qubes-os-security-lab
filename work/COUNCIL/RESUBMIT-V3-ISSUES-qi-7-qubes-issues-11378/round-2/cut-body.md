### Qubes OS release

R4.3 (qubes-core-qrexec-dom0 4.3.15). Upstream main has the same code.

### Brief summary

If a qube registers an argument for a service name containing `+` through `policy.RegisterArgument`, the policy daemon can no longer load the policy. qrexec then refuses calls from qubes. This requires a rule allowing the qube to register arguments for any service name. Registration is [disabled by default](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qubes-rpc-dom0/policy.RegisterArgument#L36-L38), so a default install is not affected.

### Steps to reproduce

Run in dom0 with no arguments registered. In step 3, `ls` should report a missing file.

1. `qvm-create --class AppVM --label red backend ; qvm-create --class AppVM --label red frontend ; qvm-start backend`
2. `echo 'policy.RegisterArgument +test.Service backend @anyvm allow target=dom0' | sudo tee /etc/qubes/policy.d/30-test.policy`
3. `ls /etc/qubes/policy.d/60-registered-arguments.policy ; qvm-run -p backend 'echo -n KEY1 | qrexec-client-vm frontend policy.RegisterArgument+test.Service; echo exit=$?' ; stat -c '%A %U:%G %n' /etc/qubes/policy.d/60-registered-arguments.policy ; cat /etc/qubes/policy.d/60-registered-arguments.policy`
4. `echo 'policy.RegisterArgument * backend @anyvm allow target=dom0' | sudo tee /etc/qubes/policy.d/30-test.policy`
5. `qvm-run -p backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?' ; qvm-run -p backend 'echo -n KEY2 | qrexec-client-vm frontend policy.RegisterArgument+test.Service+x; echo exit=$?' ; cat /etc/qubes/policy.d/60-registered-arguments.policy`
6. `qvm-run -p backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'`

To clean up, remove the two qubes, `/etc/qubes/policy.d/30-test.policy` and `/etc/qubes/policy.d/60-registered-arguments.policy`.

### Expected behavior

The registration in step 5 is refused, and step 6 prints the date.

### Actual behavior

The registration in step 5 succeeds, and step 6 prints "Request refused" and exits with code 126.

### Additional information

The service checks the argument, but it [writes the service name without checking it](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qubes-rpc-dom0/policy.RegisterArgument#L137-L147).  The journal shows the same error for `qubes.GetDate` and `qubes.Notifications`.

Workaround: in dom0, remove the line with the invalid service name, or the whole file `/etc/qubes/policy.d/60-registered-arguments.policy`. Removing both policy files made `qubes.GetDate` work again. Removing just that line should work because the error names only that line, but I didn't test it. To avoid the problem, don't allow `policy.RegisterArgument` with a wildcard service.

QubesOS/qubes-core-qrexec#262 fixes this by validating the service name and argument before writing them. The PR also creates the file with mode 0664 and group qubes, as the [policy admin API](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/policy/admin.py#L244-L248) does. Currently, the file is created `-rw-------`, owned by user.

The [proof page](PROOF_URL) has the steps, script and full log.

<details><summary>Decisive output</summary>

```
# step 5
exit=0
test.Service+x +KEY2 frontend backend allow

# step 6
Request refused
exit=126

# policy daemon journal
qrexec: qubes.GetDate: backend -> @default: error loading policy: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on a Qubes OS 4.3.2 test install and wrote this text, and nobody checked it by hand.
