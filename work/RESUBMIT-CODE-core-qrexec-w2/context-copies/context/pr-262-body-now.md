A qube allowed to call `policy.RegisterArgument` can make it write a rule that qrexec's parser rejects, and a single `PolicySyntaxError` in `/etc/qubes/policy.d` makes every qrexec call fail until the line is removed. The service writes tokens without checking them (for example a `+` in the service name, or `dom0` as the source) and creates the file under the process umask instead of `0664`.

Validate tokens before writing and set mode `0664` so policy files remain readable by the `qubes` group.

Tested on Fedora 41 and Fedora 44 (`405/405` `./run-tests`, `black`, `pylint 10.00/10`, behavioral test fails on `main` and passes with fix). Fixes QubesOS/qubes-issues#11378

Tested end to end on bare-metal Qubes OS 4.3.2 (dom0 qrexec 4.3.15, Fedora 44 qubes): this head's `policy.RegisterArgument` in a 4.3.15 dom0 RPM, called from a qube over real qrexec. With stock 4.3.15, a service argument containing `+` writes `test.L3Reg+X +L3ARG ...`, after which qrexec's parser fails with `PolicySyntaxError` (which in `/etc/qubes/policy.d` would deny every call), and a `dom0` target writes a rule with dom0 as the source; this change refuses both and writes nothing. A valid registration still works; the file is now `0664 user:qubes` instead of `0600 user:user` (dom0 services run as `user`, so the stock file was not root-only). The malformed cases ran against a scratch policy directory so the shared host's policy stayed valid. Only the script was tested live (the PR's test change doesn't apply to 4.3; its unit tests run in CI), and setups where dom0 services run as another account were not tried. Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/35e3b7fc3ab00392af41e8d5850f6a2d35932a11/proofs/QubesOS__qubes-core-qrexec__262/README.md

```text
# stock, service argument test.L3Reg+X
file: -rw------- user:qubes content: test.L3Reg+X +L3ARG e2e-l3-b e2e-l3-reg allow$
parse as root: qrexec.exc.PolicySyntaxError: ...: service 'test.L3Reg+X' contains invalid characters: ('+',)
# PR, same calls (policy-register.log)
'test.L3Reg+X': e2e-l3-b → e2e-l3-reg request refused: invalid service name
test.L3Reg: 'dom0' → e2e-l3-reg request refused: invalid frontend domain
# real policy.RegisterArgument, valid call
stock: file: -rw------- user:user
PR:    file: -rw-rw-r-- user:qubes
```



Full traces of the end-to-end runs (verbatim; lab host names removed):

<details><summary>Before: real policy.RegisterArgument call with the stock 4.3.15 package</summary>

```text
== 2026-12-12T10:11:48Z mode=real qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 policy.RegisterArgument e56e32671e54ff84
  call exit=0
  file: -rw------- user:user content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
  qrexec-policy-graph as dom0 user: }
  removed /etc/qubes/policy.d/60-registered-arguments.policy
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/35e3b7fc3ab00392af41e8d5850f6a2d35932a11/proofs/QubesOS__qubes-core-qrexec__262/traces/02-before-real-policy-registerargument-call.txt

</details>

<details><summary>After: real call with the PR package installed in dom0</summary>

```text
== 2026-12-12T11:01:45Z mode=real qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262.x86_64 policy.RegisterArgument e99f1050acf06474
  call exit=0
  file: -rw-rw-r-- user:qubes content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
  qrexec-policy-graph as dom0 user: }
  removed /etc/qubes/policy.d/60-registered-arguments.policy

(stock package reinstalled afterwards, final rpm -V: clean)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/35e3b7fc3ab00392af41e8d5850f6a2d35932a11/proofs/QubesOS__qubes-core-qrexec__262/traces/03-after-real-call-with-the-pr-package-inst.txt

</details>

<details><summary>Before and after: malformed tokens, stock and PR scripts via real qrexec calls (scratch policy dir)</summary>

```text
== 2026-12-12T10:26:07Z mode=sandbox qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 policy.RegisterArgument e56e32671e54ff84

######## stock script from qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64.rpm: sha256 e56e32671e54ff84
-- from e2e-l3-reg: qrexec-client-vm e2e-l3-b test.L3RegStock+test.L3Reg, argument L3ARG
    call exit=0
  file: -rw------- user:qubes content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
-- from e2e-l3-reg: qrexec-client-vm @default test.L3RegStock+test.L3Reg, argument L3ARG
    call exit=1
  file: not written
-- from e2e-l3-reg: qrexec-client-vm dom0 test.L3RegStock+test.L3Reg, argument L3ARG
    call exit=0
  file: -rw------- user:qubes content: test.L3Reg +L3ARG dom0 e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
-- from e2e-l3-reg: qrexec-client-vm e2e-l3-b test.L3RegStock+test.L3Reg+X, argument L3ARG
    call exit=0
  file: -rw------- user:qubes content: test.L3Reg+X +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: qrexec.exc.PolicySyntaxError: /var/tmp/e2e-l3-reg/stock/policy/60-registered-arguments.policy:1: service 'test.L3Reg+X' contains invalid characters: ('+',)
  read as dom0 user: qrexec.exc.PolicySyntaxError: /var/tmp/e2e-l3-reg/stock/policy/60-registered-arguments.policy:1: service 'test.L3Reg+X' contains invalid characters: ('+',)

######## pr script from qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr262.x86_64.rpm: sha256 e99f1050acf06474
-- from e2e-l3-reg: qrexec-client-vm e2e-l3-b test.L3RegPR+test.L3Reg, argument L3ARG
    call exit=0
  file: -rw-rw-r-- user:qubes content: test.L3Reg +L3ARG e2e-l3-b e2e-l3-reg allow$ 
  parse as root: OK
  read as dom0 user: OK
-- from e2e-l3-reg: qrexec-client-vm @default test.L3RegPR+test.L3Reg, argument L3ARG
    call exit=1
  file: not written
-- from e2e-l3-reg: qrexec-client-vm dom0 test.L3RegPR+test.L3Reg, argument L3ARG
    call exit=1
  file: not written
-- from e2e-l3-reg: qrexec-client-vm e2e-l3-b test.L3RegPR+test.L3Reg+X, argument L3ARG
    call exit=1
  file: not written
policy-register.log tail:
  2026-12-12 10:11:49,496 warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
  2026-12-12 10:11:49,514 test.L3Reg: e2e-l3-b → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:08,395 test.L3Reg: e2e-l3-b → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:08,960 test.L3Reg: dom0 → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:09,397 test.L3Reg+X: e2e-l3-b → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:09,813 test.L3Reg: e2e-l3-b → e2e-l3-reg L3ARG argument allowed
  2026-12-12 10:26:10,257 test.L3Reg: '' → e2e-l3-reg request refused: invalid frontend domain
  2026-12-12 10:26:10,543 test.L3Reg: 'dom0' → e2e-l3-reg request refused: invalid frontend domain
  2026-12-12 10:26:10,813 'test.L3Reg+X': e2e-l3-b → e2e-l3-reg request refused: invalid service name
== done 2026-12-12T10:26:10Z
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/35e3b7fc3ab00392af41e8d5850f6a2d35932a11/proofs/QubesOS__qubes-core-qrexec__262/traces/04-before-and-after-malformed-tokens-stock-.txt

</details>

Written with AI assistance.
