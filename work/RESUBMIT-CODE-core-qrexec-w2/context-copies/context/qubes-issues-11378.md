# qubes-issues#11378: policy.RegisterArgument skips token validation and creates files under default umask [bug:mid]
author faycalbaklouti, state OPEN, labels ['C: core', 'P: default', 'needs diagnosis', 'pr submitted', 'affects-4.3']

### Qubes OS release

Qubes OS 4.3 (`qubes-core-qrexec` `main` `af105736`; file mode also checked on 4.3.2 with `qubes-core-qrexec-dom0-4.3.15`)

### Brief summary

`policy.RegisterArgument` writes the service name and target into `/etc/qubes/policy.d/60-registered-arguments.policy` without checking them. A bad service name (`u2f.Authenticate+injected`, `*` or an empty name) is written as is, and then the policy in `/etc/qubes/policy.d` no longer loads (`PolicySyntaxError`).

The script also creates that file with whatever umask it runs under instead of `0664`. On a real dom0 this gives `0600 user:user`, because `qrexec-daemon` runs services with `umask(0077)`, so the file isn't readable by the `qubes` group.

Corrected 12 Dec: an earlier version of this issue said a token containing spaces or newlines could be written. That was never tested, and qrexec restricts the characters of a service argument before the script runs, so that claim is withdrawn. It also said `0600` only happens under a restrictive umask; on a real dom0 it is the default.

### Steps to reproduce

1. With `/run/qubes/policy.d` present (a test dom0 or a container), call `main`'s `policy.RegisterArgument` with the service name `u2f.Authenticate+injected` (or `*`, or empty), then load the policy.
2. On a real dom0, let a qube register an argument through qrexec (a policy rule that allows `policy.RegisterArgument` for that service), then run `stat -c '%A %U:%G' /etc/qubes/policy.d/60-registered-arguments.policy`.

### Expected behavior

`policy.RegisterArgument` rejects invalid tokens and writes nothing, and the policy file it creates is mode `0664` (group-readable by `qubes`).

### Actual behavior

The bad service name is written into the policy file, and the policy then fails to parse. On a real dom0 the file is created as `0600 user:user`.

### Additional information

PR: https://github.com/QubesOS/qubes-core-qrexec/pull/262

Tested in Fedora 41 and Fedora 44 containers with `/run/qubes/policy.d` present (`405/405` `./run-tests`, `pylint 10.00/10`), and the file mode on bare-metal Qubes OS 4.3.2 (`qubes-core-qrexec-dom0-4.3.15`, Xen 4.19.6, KSM off).

The new test `test_register_argument_validation_and_mode` fails on `main` at the token check and passes with the fix (Fedora 44 container):

```text
# main af105736
E           Failed: DID NOT RAISE <class 'SystemExit'>
WARNING  root:policy.RegisterArgument:143 u2f.Authenticate+injected: work → sys-usb KEYHANDLE1 argument allowed
# PR #262 b63afa9a
11 passed in 0.27s
```

Calling `main`'s script directly with a bad service name writes the line, and the policy no longer loads:

```text
file mode=0o644 content='u2f.Authenticate+injected +KH2 work sys-usb allow\n'
policy parse: PolicySyntaxError: /etc/qubes/policy.d/60-registered-arguments.policy:1: service 'u2f.Authenticate+injected' contains invalid characters: ('+',)
```

On a real dom0, a qube registering an argument through qrexec gets this file (stock 4.3.15 script, then the PR's script):

```text
stock: -rw------- user:user /etc/qubes/policy.d/60-registered-arguments.policy
PR:    -rw-rw-r-- user:qubes /etc/qubes/policy.d/60-registered-arguments.policy
```

Not tested against the live dom0's own policy: the bad-token cases, because one bad line breaks the whole policy on that shared host. (The PR description shows the `+` case through real qrexec against a scratch policy directory.) A bad service name only reaches the script if a policy rule allows `policy.RegisterArgument` with that argument; the shipped policy allows only specific arguments, so this needs a non-default rule.

<details><summary>Live run on bare-metal Qubes OS 4.3.2: stock script, then the PR's script (verbatim; throwaway qube names shortened)</summary>

```text
== Qubes release 4.3.2 (R4.3); qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64; xen 4.19.6
+ flock /root/e2e/LOCK (13:27:00)
+ cat /etc/qubes/policy.d/29-test.policy
policy.RegisterArgument +e2e.QIfix test-be @anyvm allow target=dom0

########## stock
+ sha256sum /etc/qubes-rpc/policy.RegisterArgument
e56e32671e54ff84c7a739acbb291e1724c35db175f755a807df516b29757f68  /etc/qubes-rpc/policy.RegisterArgument
+ [test-be] echo -n KEYHANDLE1 | qrexec-client-vm test-fe policy.RegisterArgument+e2e.QIfix; echo exit=$?
exit=0
+ stat -c '%A %U:%G %n' /etc/qubes/policy.d/60-registered-arguments.policy; cat /etc/qubes/policy.d/60-registered-arguments.policy
-rw------- user:user /etc/qubes/policy.d/60-registered-arguments.policy
e2e.QIfix +KEYHANDLE1 test-fe test-be allow
+ tail -3 /var/log/qubes/policy-register.log
2026-12-12 11:02:01,573 test.L3Reg: test-b → test-reg L3ARG argument allowed
2026-12-12 13:39:40,402 warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
2026-12-12 13:39:40,418 e2e.QIfix: test-fe → test-be KEYHANDLE1 argument allowed
+ python3 -c "from qrexec.policy.parser import FilePolicy; FilePolicy()"
policy parses OK, 1 e2e.QIfix rule(s)
+ [test-be] echo -n KEYHANDLE2 | qrexec-client-vm dom0 policy.RegisterArgument+e2e.QIfix; echo exit=$?
Request refused
exit=126
+ cat /etc/qubes/policy.d/60-registered-arguments.policy
e2e.QIfix +KEYHANDLE1 test-fe test-be allow

########## pr
+ sha256sum /etc/qubes-rpc/policy.RegisterArgument
0229b0d2547502434a610098e0d9a94c11a178ba1b624713b213e1e99948eac6  /etc/qubes-rpc/policy.RegisterArgument
+ [test-be] echo -n KEYHANDLE1 | qrexec-client-vm test-fe policy.RegisterArgument+e2e.QIfix; echo exit=$?
exit=0
+ stat -c '%A %U:%G %n' /etc/qubes/policy.d/60-registered-arguments.policy; cat /etc/qubes/policy.d/60-registered-arguments.policy
-rw-rw-r-- user:qubes /etc/qubes/policy.d/60-registered-arguments.policy
e2e.QIfix +KEYHANDLE1 test-fe test-be allow
+ tail -3 /var/log/qubes/policy-register.log
2026-12-12 13:39:40,418 e2e.QIfix: test-fe → test-be KEYHANDLE1 argument allowed
2026-12-12 13:39:42,903 warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
2026-12-12 13:39:42,925 e2e.QIfix: test-fe → test-be KEYHANDLE1 argument allowed
+ python3 -c "from qrexec.policy.parser import FilePolicy; FilePolicy()"
policy parses OK, 1 e2e.QIfix rule(s)
+ [test-be] echo -n KEYHANDLE2 | qrexec-client-vm dom0 policy.RegisterArgument+e2e.QIfix; echo exit=$?
Request refused
exit=126
+ cat /etc/qubes/policy.d/60-registered-arguments.policy
e2e.QIfix +KEYHANDLE1 test-fe test-be allow

########## restore
+ lock released (13:39:45)
e56e32671e54ff84c7a739acbb291e1724c35db175f755a807df516b29757f68  /etc/qubes-rpc/policy.RegisterArgument
.......T.    /etc/qubes-rpc/policy.RegisterArgument
ls: cannot access '/etc/qubes/policy.d/60-registered-arguments.policy': No such file or directory
ls: cannot access '/etc/qubes/policy.d/29-test.policy': No such file or directory
throwaway qubes removed
```

</details>

Full runs: [re-run record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/474110a6c5f66731c6f738f579833bce4cdbd383/proofs/QubesOS__qubes-issues__11378/README.md) (container logs and the live log above), earlier [tests and CI run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11377-11378/01-02-qrexec-fc41.log), [pylint](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11377-11378/01-02-pylint-fc41.log).

Written with AI assistance.


## Comments
