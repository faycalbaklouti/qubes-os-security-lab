### Qubes OS release

R4.3 (`qubes-core-qrexec-dom0` 4.3.15)

### Brief summary

The qrexec policy daemon stops loading the policy, and qrexec refuses calls from qubes, once a qube registers an argument for a service name that contains a plus sign. Registration is [disabled by default](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qubes-rpc-dom0/policy.RegisterArgument#L36-L38). My test used a custom rule that allows it for any service name. Any registration also creates the file of registered arguments readable only by its owner.

### Steps to reproduce

Run these in dom0 of a test system. Step 3 expects no registered arguments yet, and the cleanup removes the file it creates.

1. Create two qubes and start the first:

   ```sh
   qvm-create --class AppVM --label red backend
   qvm-create --class AppVM --label red frontend
   qvm-start backend
   ```

2. Allow `backend` to register arguments for a test service:

   ```sh
   echo 'policy.RegisterArgument +test.Service backend @anyvm allow target=dom0' | sudo tee /etc/qubes/policy.d/30-test.policy
   ```

3. Check that the file for registered arguments doesn't exist yet, register an argument from `backend`, and look at the file:

   ```sh
   ls /etc/qubes/policy.d/60-registered-arguments.policy
   qvm-run -p backend 'echo -n KEY1 | qrexec-client-vm frontend policy.RegisterArgument+test.Service; echo exit=$?'
   stat -c '%A %U:%G %n' /etc/qubes/policy.d/60-registered-arguments.policy
   cat /etc/qubes/policy.d/60-registered-arguments.policy
   ```

4. Allow `backend` to register arguments for any service name:

   ```sh
   echo 'policy.RegisterArgument * backend @anyvm allow target=dom0' | sudo tee /etc/qubes/policy.d/30-test.policy
   ```

5. Call `qubes.GetDate` from `backend`, then register an argument for a service name with a plus sign:

   ```sh
   qvm-run -p backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
   qvm-run -p backend 'echo -n KEY2 | qrexec-client-vm frontend policy.RegisterArgument+test.Service+x; echo exit=$?'
   cat /etc/qubes/policy.d/60-registered-arguments.policy
   ```

6. Call `qubes.GetDate` from `backend` again:

   ```sh
   qvm-run -p backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
   ```

Afterwards, remove the two qubes, `/etc/qubes/policy.d/30-test.policy` and the file of registered arguments.

### Expected behavior

`policy.RegisterArgument` should refuse the registration in step 5, and the call in step 6 should print the date. The file of registered arguments should be readable by the `qubes` group. The policy admin API of qrexec [writes its files with mode `0664` for that group](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/policy/admin.py#L210-L219).

### Actual behavior

Step 3 creates the file readable only by its owner:

```
-rw------- user:user /etc/qubes/policy.d/60-registered-arguments.policy
```

The registration in step 5 succeeds and adds the invalid name to the file:

```
test.Service +KEY1 frontend backend allow
test.Service+x +KEY2 frontend backend allow
```

qrexec then refuses the call in step 6:

```
Request refused
exit=126
```

The policy daemon recorded this error:

```
qrexec: qubes.GetDate: backend -> @default: error loading policy: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
```

### Additional information

`policy.RegisterArgument` checks the argument, but it [writes the service name](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qubes-rpc-dom0/policy.RegisterArgument#L137-L147) into the file without checking it. The code on `main` doesn't check it either. The service inherits [`umask(0077)`](https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/daemon/qrexec-daemon.c#L206) from `qrexec-daemon`. QubesOS/qubes-core-qrexec#262 validates the tokens and creates the file with mode `0664` for the `qubes` group.

In my run, the calls worked again after I removed the file of registered arguments and the test policy file. Removing only the line with the invalid name should also work, because the error names only that line. The proof folder has the [run logs and the modes of the packaged policy files](PROOF_URL).

<details><summary>Test run and recovery</summary>

```
# 2026-12-14T21:59:35Z QubesOS/qubes-issues#11378: steps run as written, as the dom0 user
# Qubes release 4.3.2 (R4.3); qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch ; xen 4.19.6; dom0 kernel 6.18.64-1.qubes.fc41.x86_64
# 1. Create two qubes and start the first
$ qvm-create --class AppVM --label red backend
$ qvm-create --class AppVM --label red frontend
# test system setup, not part of the steps: qvm-prefs backend qrexec_timeout 1800; qvm-prefs frontend qrexec_timeout 1800
$ qvm-start backend
# 2. Allow backend to register arguments for a test service
$ echo 'policy.RegisterArgument +test.Service backend @anyvm allow target=dom0' | sudo tee /etc/qubes/policy.d/30-test.policy
policy.RegisterArgument +test.Service backend @anyvm allow target=dom0
# 3. Register an argument from backend and look at the file it creates
$ ls /etc/qubes/policy.d/60-registered-arguments.policy
ls: cannot access '/etc/qubes/policy.d/60-registered-arguments.policy': No such file or directory
[exit status 2]
$ qvm-run -p backend 'echo -n KEY1 | qrexec-client-vm frontend policy.RegisterArgument+test.Service; echo exit=$?'
exit=0
$ stat -c '%A %U:%G %n' /etc/qubes/policy.d/60-registered-arguments.policy
-rw------- user:user /etc/qubes/policy.d/60-registered-arguments.policy
$ cat /etc/qubes/policy.d/60-registered-arguments.policy
test.Service +KEY1 frontend backend allow
# 4. Allow backend to register arguments for any service name
$ echo 'policy.RegisterArgument * backend @anyvm allow target=dom0' | sudo tee /etc/qubes/policy.d/30-test.policy
policy.RegisterArgument * backend @anyvm allow target=dom0
# 5. Check that an ordinary call from backend works, then register an argument for a name with a plus sign
$ qvm-run -p backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
2026-12-14T22:00:36+00:00
exit=0
$ qvm-run -p backend 'echo -n KEY2 | qrexec-client-vm frontend policy.RegisterArgument+test.Service+x; echo exit=$?'
exit=0
$ cat /etc/qubes/policy.d/60-registered-arguments.policy
test.Service +KEY1 frontend backend allow
test.Service+x +KEY2 frontend backend allow
# 6. Make the ordinary call again
$ qvm-run -p backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
Request refused
exit=126
# after the steps, in dom0:
$ sudo journalctl -u qubes-qrexec-policy-daemon -n 6 --no-pager -o cat
qrexec: qubes.Notifications+: sys-net -> @default: allowed to dom0
qrexec: policy.RegisterArgument+test.Service+x: backend -> frontend: allowed to dom0
warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qrexec: qubes.Notifications: backend -> : error loading policy: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qrexec: qubes.GetDate: backend -> @default: error loading policy: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
$ sudo tail -n 4 /var/log/qubes/policy-register.log
2026-12-14 22:00:34,991 warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
2026-12-14 22:00:35,016 test.Service: frontend → backend KEY1 argument allowed
2026-12-14 22:00:36,946 warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
2026-12-14 22:00:36,964 test.Service+x: frontend → backend KEY2 argument allowed
$ python3 -c "from qrexec.policy.parser import FilePolicy; FilePolicy()"
qrexec.exc.PolicySyntaxError: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
# 2026-12-14T22:00:37Z end
```

```
# 2026-12-14T22:03:07Z QubesOS/qubes-issues#11378: after the steps
# recovery: remove the two files, then make the ordinary call again
$ sudo rm /etc/qubes/policy.d/60-registered-arguments.policy /etc/qubes/policy.d/30-test.policy
$ qvm-run -p backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
2026-12-14T22:03:10+00:00
exit=0
# 2026-12-14T22:03:10Z end
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5 and Gemini 4 Neon.

Written with AI assistance.
