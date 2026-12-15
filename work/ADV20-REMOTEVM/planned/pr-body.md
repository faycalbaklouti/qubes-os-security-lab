For a RemoteVM target, the relay qube is told to reach the qube the caller asked for, not the one the policy resolved. After an `ask` prompt or an `allow target=` redirect the two differ, so the call fails (QubesOS/qubes-issues#10914) or lands in another RemoteVM behind the same relay.

`AllowResolution.execute()` builds the transport service as `TRANSPORT_RPC+<target>+<service>` and takes `<target>` from `request.target`. This change uses the resolved target instead, by name, because the relay looks it up by name in QubesDB. `requested_target=` is unchanged.

The second case has a security side. A qube that may reach a RemoteVM only through the prompt or a redirect can name another one and get it. The other system's policy still applies, so it must accept the caller for that qube too. Only systems with RemoteVMs are affected.

Tested on Qubes OS 4.3.2 with this change applied to 4.3.15 and installed as RPMs in dom0. `main` is 4.4 and no 4.4 system was available, so on `main` only the unit tests ran. The layout is the one from `TC_10_RemoteVM` in qubes-core-admin: `a20-work` is the caller, `a20-relay` runs that test's `test.Relay`, and `a20-vault-remote` and `a20-drop-remote` are RemoteVMs for the local qubes `a20-vault` and `a20-drop`.

`a20-work` runs `qvm-copy-to-vm a20-vault-remote <file>`, and `a20-drop-remote` is entered in the dom0 prompt (real key presses, sent by a script):

| dom0 packages | relay qube is called with | file lands in |
|---|---|---|
| official 4.3.15-1.fc41 | `test.Relay+a20-vault-remote+qubes.Filecopy+` | `a20-vault` |
| 4.3.15 with this change | `test.Relay+a20-drop-remote+qubes.Filecopy+` | `a20-drop` |
| official packages again | `test.Relay+a20-vault-remote+qubes.Filecopy+` | `a20-vault` |

The policy daemon logged `allowed to a20-drop-remote` in all three runs.

![dom0 prompt with a20-drop-remote entered as the target](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/7448a987bf3890069d0b0b68d721b60727954cf4/proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/screenshots/arm1-stock-G1-filecopy-named-remotevm.png)

`qvm-copy <file>` with `a20-drop-remote` picked in the prompt, the case in #10914, is refused before and works after. The same file copy between two Qubes OS 4.3.2 systems, with the `qubesair.SSHProxy` script from `doc/qrexec-remotevm.rst`, gives the same before and after.

Unchanged before and after: calls between local qubes (allow, deny, redirect, prompt), calls to dom0, `@dispvm`, `@dispvm:<name>` and direct RemoteVM calls. `./run-tests` passes in a Fedora 41 container, 404 tests on `main` and 407 with this change. The three new tests fail without the parser change.

Not tested: Debian-based relay qubes, and a GuiVM other than dom0. On `release4.3` the changed line is wrapped differently, so the commit needs a small fixup there; the 4.3 version is in the proof folder.

All logs, the scripts and a small reproducer (three scripts): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7448a987bf3890069d0b0b68d721b60727954cf4/proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md

<details><summary>Before: official qubes-core-qrexec-4.3.15-1.fc41</summary>

```
# file copy to a RemoteVM, another RemoteVM entered in the dom0 prompt
### arm1-stock-G1-filecopy-named-remotevm
  [a20-work]$ qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt
  [dom0 prompt] target typed: a20-drop-remote, then Enter
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> a20-vault-remote: allowed to a20-drop-remote
    qrexec: qubes.Filecopy+: a20-work-remote -> a20-vault: allowed to a20-vault
  relay qube executed:
    executed: QUBESRPC test.Relay+a20-vault-remote+qubes.Filecopy+ a20-work

  where the file landed:
    [a20-vault]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/a20-work-remote/adv20-note.txt
    [a20-drop]$ find /home/user/QubesIncoming -type f

# qvm-copy with no target, RemoteVM entered in the prompt (qubes-issues#10914)
### arm1-stock-G2-filecopy-default-target
  [a20-work]$ qvm-copy /home/user/adv20-note.txt
  [dom0 prompt] target typed: a20-drop-remote, then Enter
    sent 0/1 KB
    EOF
    Request refused
    exit code 126
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> @default: allowed to a20-drop-remote
    qrexec: qubes.Filecopy+: a20-relay -> @default: denied: denied by the user /etc/qubes/policy.d/90-default.policy:31
  relay qube executed:
    executed: QUBESRPC test.Relay+@default+qubes.Filecopy+ a20-work

  where the file landed:
    [a20-vault]$ find /home/user/QubesIncoming -type f
    [a20-drop]$ find /home/user/QubesIncoming -type f

# regression test (rerun-kit/repro-run.sh)
boot_id adefbacc-da71-476b-beb7-59605ee60071 date 2026-12-13T17:51:17Z
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
PASS control-direct: a20-work -> a20-vault-remote, policy resolves to a20-vault, got: ran-in=a20-vault source-seen=a20-work-remote 
FAIL redirect: a20-work -> a20-vault-remote, policy resolves to a20-drop, got: ran-in=a20-vault source-seen=a20-work-remote 
FAIL redirect-from-default: a20-work -> @default, policy resolves to a20-drop, got: Request refused 
transport calls the relay qube executed in this run:
  executed: QUBESRPC test.Relay+a20-vault-remote+test.Where+direct a20-work
  executed: QUBESRPC test.Relay+a20-vault-remote+test.Where+redirect a20-work
  executed: QUBESRPC test.Relay+@default+test.Where+default a20-work
RESULT: FAIL
exit code 1

# two Qubes OS systems, qubesair.SSHProxy over SSH: calling system
### arm1-stock-G3-filecopy-two-systems
  [a20-work]$ qvm-copy-to-vm air-vault /home/user/adv20-note.txt
  [dom0 prompt] target typed: air-drop, then Enter
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> air-vault: allowed to air-drop
  relay qube executed:
    executed: QUBESRPC qubesair.SSHProxy+air-vault+qubes.Filecopy+ a20-work

  where the file landed:
    [a20-vault]$ find /home/user/QubesIncoming -type f
    [a20-drop]$ find /home/user/QubesIncoming -type f

# two Qubes OS systems: second system
  second Qubes OS (boot_id 9db759bf-f73b-4e80-8e7b-fae6c6825e59, qubes-core-qrexec-4.3.15-1.fc41.x86_64), dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> air-vault: allowed to air-vault
  where the file landed (second Qubes OS):
    [air-vault]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/a20-work/adv20-note.txt
    [air-drop]$ find /home/user/QubesIncoming -type f
```

</details>

<details><summary>After: 4.3.15 built with this change</summary>

```
# installing the packages
boot_id adefbacc-da71-476b-beb7-59605ee60071 date 2026-12-13T17:51:23Z
before: qubes-core-qrexec-4.3.15-1.fc41.x86_64 qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 
220ca3b76de18ddc707aa894747cb5e0a632b3912608c888ab15c3f930ce6b76  ./qubes-core-qrexec-4.3.15-1.0adv20fix.fc41.x86_64.rpm
d86e4678ffed97fd309120592a139dfd901595e9260a690ce9808e73750df846  ./qubes-core-qrexec-dom0-4.3.15-1.0adv20fix.fc41.x86_64.rpm
152462d118476a513814aff84bc884e5fd032df5a359c5909dddbc1aaaf19e2d  ./qubes-core-qrexec-libs-4.3.15-1.0adv20fix.fc41.x86_64.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-qrexec-libs-4.3.15-1.0adv20########################################
qubes-core-qrexec-4.3.15-1.0adv20fix.f########################################
qubes-core-qrexec-dom0-4.3.15-1.0adv20########################################
Cleaning up / removing...
qubes-core-qrexec-dom0-4.3.15-1.fc41  ########################################
qubes-core-qrexec-4.3.15-1.fc41       ########################################
qubes-core-qrexec-libs-4.3.15-1.fc41  ########################################
rpm exit code 0
after:  qubes-core-qrexec-4.3.15-1.0adv20fix.fc41.x86_64 qubes-core-qrexec-libs-4.3.15-1.0adv20fix.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.0adv20fix.fc41.x86_64 
policy daemon: active, qubesd: active
rpm -V exit code 0 (no lines above means every packaged file matches its package)
e4cdd42fbacacffa470961cba336304688f566e1ef0bfd497cc6259ff6eb1091  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
853:                    f"service={transport_rpc}+{target_name}+{request.service}{request.argument}",
1462:            "<{} service={!r} argument={!r}"

# file copy to a RemoteVM, another RemoteVM entered in the dom0 prompt
### arm2-fixed-G1-filecopy-named-remotevm
  [a20-work]$ qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt
  [dom0 prompt] target typed: a20-drop-remote, then Enter
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> a20-vault-remote: allowed to a20-drop-remote
    qrexec: qubes.Filecopy+: a20-work-remote -> a20-drop: allowed to a20-drop
  relay qube executed:
    executed: QUBESRPC test.Relay+a20-drop-remote+qubes.Filecopy+ a20-work

  where the file landed:
    [a20-vault]$ find /home/user/QubesIncoming -type f
    [a20-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/a20-work-remote/adv20-note.txt

# qvm-copy with no target, RemoteVM entered in the prompt (qubes-issues#10914)
### arm2-fixed-G2-filecopy-default-target
  [a20-work]$ qvm-copy /home/user/adv20-note.txt
  [dom0 prompt] target typed: a20-drop-remote, then Enter
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> @default: allowed to a20-drop-remote
    qrexec: qubes.Filecopy+: a20-work-remote -> a20-drop: allowed to a20-drop
  relay qube executed:
    executed: QUBESRPC test.Relay+a20-drop-remote+qubes.Filecopy+ a20-work

  where the file landed:
    [a20-vault]$ find /home/user/QubesIncoming -type f
    [a20-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/a20-work-remote/adv20-note.txt

# regression test (rerun-kit/repro-run.sh)
boot_id adefbacc-da71-476b-beb7-59605ee60071 date 2026-12-13T17:51:28Z
qubes-core-qrexec-4.3.15-1.0adv20fix.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.0adv20fix.fc41.x86_64
e4cdd42fbacacffa470961cba336304688f566e1ef0bfd497cc6259ff6eb1091  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
PASS control-direct: a20-work -> a20-vault-remote, policy resolves to a20-vault, got: ran-in=a20-vault source-seen=a20-work-remote 
PASS redirect: a20-work -> a20-vault-remote, policy resolves to a20-drop, got: ran-in=a20-drop source-seen=a20-work-remote 
PASS redirect-from-default: a20-work -> @default, policy resolves to a20-drop, got: ran-in=a20-drop source-seen=a20-work-remote 
transport calls the relay qube executed in this run:
  executed: QUBESRPC test.Relay+a20-vault-remote+test.Where+direct a20-work
  executed: QUBESRPC test.Relay+a20-drop-remote+test.Where+redirect a20-work
  executed: QUBESRPC test.Relay+a20-drop-remote+test.Where+default a20-work
RESULT: PASS
exit code 0

# two Qubes OS systems: calling system
### arm2-fixed-G3-filecopy-two-systems
  [a20-work]$ qvm-copy-to-vm air-vault /home/user/adv20-note.txt
  [dom0 prompt] target typed: air-drop, then Enter
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> air-vault: allowed to air-drop
  relay qube executed:
    executed: QUBESRPC qubesair.SSHProxy+air-drop+qubes.Filecopy+ a20-work

  where the file landed:
    [a20-vault]$ find /home/user/QubesIncoming -type f
    [a20-drop]$ find /home/user/QubesIncoming -type f

# two Qubes OS systems: second system
  second Qubes OS (boot_id 9db759bf-f73b-4e80-8e7b-fae6c6825e59, qubes-core-qrexec-4.3.15-1.fc41.x86_64), dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> air-drop: allowed to air-drop
  where the file landed (second Qubes OS):
    [air-vault]$ find /home/user/QubesIncoming -type f
    [air-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/a20-work/adv20-note.txt
```

</details>

<details><summary>Official packages installed again</summary>

```
# installing the packages
boot_id adefbacc-da71-476b-beb7-59605ee60071 date 2026-12-13T17:51:34Z
before: qubes-core-qrexec-4.3.15-1.0adv20fix.fc41.x86_64 qubes-core-qrexec-libs-4.3.15-1.0adv20fix.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.0adv20fix.fc41.x86_64 
aa6043a56f16547fd1ef4fb05ca0de5289c88cb6b5b505a05aed149d1e0ec633  ./qubes-core-qrexec-4.3.15-1.fc41.x86_64.rpm
519d22e2d896434db24d4a2f3e275d49a86c429b4090e5539b54f29285feab80  ./qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64.rpm
9a92199d382ea44c34ed5aee073c95dd6a79e6c68ec8bc759ff8dd4066115de9  ./qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-qrexec-libs-4.3.15-1.fc41  ########################################
qubes-core-qrexec-4.3.15-1.fc41       ########################################
qubes-core-qrexec-dom0-4.3.15-1.fc41  ########################################
Cleaning up / removing...
qubes-core-qrexec-dom0-4.3.15-1.0adv20########################################
qubes-core-qrexec-4.3.15-1.0adv20fix.f########################################
qubes-core-qrexec-libs-4.3.15-1.0adv20########################################
rpm exit code 0
after:  qubes-core-qrexec-4.3.15-1.fc41.x86_64 qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 
policy daemon: active, qubesd: active
rpm -V exit code 0 (no lines above means every packaged file matches its package)
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
852:                    f"service={transport_rpc}+{request.target}+{request.service}{request.argument}",
1461:            "<{} service={!r} argument={!r}"

# file copy to a RemoteVM, another RemoteVM entered in the dom0 prompt
### arm3-reverted-G1-filecopy-named-remotevm
  [a20-work]$ qvm-copy-to-vm a20-vault-remote /home/user/adv20-note.txt
  [dom0 prompt] target typed: a20-drop-remote, then Enter
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> a20-vault-remote: allowed to a20-drop-remote
    qrexec: qubes.Filecopy+: a20-work-remote -> a20-vault: allowed to a20-vault
  relay qube executed:
    executed: QUBESRPC test.Relay+a20-vault-remote+qubes.Filecopy+ a20-work

  where the file landed:
    [a20-vault]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/a20-work-remote/adv20-note.txt
    [a20-drop]$ find /home/user/QubesIncoming -type f

# regression test (rerun-kit/repro-run.sh)
boot_id adefbacc-da71-476b-beb7-59605ee60071 date 2026-12-13T17:51:38Z
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
PASS control-direct: a20-work -> a20-vault-remote, policy resolves to a20-vault, got: ran-in=a20-vault source-seen=a20-work-remote 
FAIL redirect: a20-work -> a20-vault-remote, policy resolves to a20-drop, got: ran-in=a20-vault source-seen=a20-work-remote 
FAIL redirect-from-default: a20-work -> @default, policy resolves to a20-drop, got: Request refused 
transport calls the relay qube executed in this run:
  executed: QUBESRPC test.Relay+a20-vault-remote+test.Where+direct a20-work
  executed: QUBESRPC test.Relay+a20-vault-remote+test.Where+redirect a20-work
  executed: QUBESRPC test.Relay+@default+test.Where+default a20-work
RESULT: FAIL
exit code 1
```

</details>

<details><summary>Regression checks with this change (same results on the official package)</summary>

```
# local calls, dom0, @dispvm, direct RemoteVM calls
boot_id adefbacc-da71-476b-beb7-59605ee60071 host dom0 date 2026-12-13T17:31:30Z
qubes-core-qrexec-4.3.15-1.0adv20fix.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.0adv20fix.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
e4cdd42fbacacffa470961cba336304688f566e1ef0bfd497cc6259ff6eb1091  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py

== Ordinary calls between local qubes
### R1-local-allow
  [a20-work]$ qrexec-client-vm a20-vault test.Where+local
    ran-in=a20-vault source-seen=a20-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+local: a20-work -> a20-vault: allowed to a20-vault
  relay qube executed:
    (no transport call)

### R2-local-deny
  [a20-work]$ qrexec-client-vm a20-vault test.Where+localdeny
    Request refused
    exit code 126
  dom0 policy daemon:
    qrexec: test.Where+localdeny: a20-work -> a20-vault: denied: denied by policy /etc/qubes/policy.d/30-adv20.policy:65
  relay qube executed:
    (no transport call)

### R3-local-redirect
  [a20-work]$ qrexec-client-vm a20-vault test.Where+localredir
    ran-in=a20-drop source-seen=a20-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+localredir: a20-work -> a20-vault: allowed to a20-drop
  relay qube executed:
    (no transport call)

### R4-dom0-target
  [a20-work]$ qrexec-client-vm dom0 test.WhoAmI+local
    ran-in=dom0 source-seen=a20-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.WhoAmI+local: a20-work -> dom0: allowed to dom0
  relay qube executed:
    (no transport call)

### R5-stock-default-target-to-dom0
  [a20-work]$ qrexec-client-vm @default qubes.GetDate
    2026-12-13T17:31:40+00:00
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.GetDate+: a20-work -> @default: allowed to dom0
  relay qube executed:
    (no transport call)

### R6-stock-filecopy-local
  [a20-work]$ qvm-copy-to-vm a20-drop /home/user/adv20-note.txt
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> a20-drop: allowed to a20-drop
  relay qube executed:
    (no transport call)

    [a20-vault]$ find /home/user/QubesIncoming -type f
    [a20-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/a20-work/adv20-note.txt

== Default @dispvm behaviour
### R7-default-dispvm
  [a20-work]$ qrexec-client-vm @dispvm test.Where+dvm
    ran-in=disp4248 source-seen=a20-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+dvm: a20-work -> @dispvm: allowed to @dispvm:a20-dvm
    qrexec: qubes.GetDate+nanoseconds: disp4248 -> @default: allowed to dom0
    qrexec: qubes.Notifications+: disp4248 -> @default: allowed to dom0
  relay qube executed:
    (no transport call)

### R8-named-dispvm
  [a20-work]$ qrexec-client-vm @dispvm:a20-dvm test.Where+dvmnamed
    ran-in=disp2049 source-seen=a20-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+dvmnamed: a20-work -> @dispvm:a20-dvm: allowed to @dispvm:a20-dvm
    qrexec: qubes.GetDate+nanoseconds: disp2049 -> @default: allowed to dom0
    qrexec: qubes.Notifications+: disp2049 -> @default: allowed to dom0
  relay qube executed:
    (no transport call)

== RemoteVM calls that already worked
### R9-remotevm-direct
  [a20-work]$ qrexec-client-vm a20-vault-remote test.Where+direct
    ran-in=a20-vault source-seen=a20-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+direct: a20-work -> a20-vault-remote: allowed to a20-vault-remote
    qrexec: test.Where+direct: a20-work-remote -> a20-vault: allowed to a20-vault
  relay qube executed:
    executed: QUBESRPC test.Relay+a20-vault-remote+test.Where+direct a20-work

### R10-remote-to-local
  [a20-relay]$ qrexec-client-vm --source-qube=a20-work-remote a20-vault test.Where+b1
    ran-in=a20-vault source-seen=a20-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+b1: a20-work-remote -> a20-vault: allowed to a20-vault
  relay qube executed:
    (no transport call)

### R11-stock-filecopy-to-remotevm
  [a20-work]$ qvm-copy-to-vm a20-drop-remote /home/user/adv20-note.txt
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: a20-work -> a20-drop-remote: allowed to a20-drop-remote
    qrexec: qubes.Filecopy+: a20-work-remote -> a20-drop: allowed to a20-drop
  relay qube executed:
    executed: QUBESRPC test.Relay+a20-drop-remote+qubes.Filecopy+ a20-work

    [a20-vault]$ find /home/user/QubesIncoming -type f
    [a20-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/a20-work-remote/adv20-note.txt

# ask rule with a local qube entered in the dom0 prompt
### arm2-fixed-G4-local-ask
  [a20-work]$ qrexec-client-vm a20-vault test.Where+localask
  [dom0 prompt] target typed: a20-drop, then Enter
    ran-in=a20-drop source-seen=a20-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+localask: a20-work -> a20-vault: allowed to a20-drop
  relay qube executed:
    (no transport call)
```

</details>

<details><summary>Unit tests and lint</summary>

```
# ./run-tests in a Fedora 41 container, main and this change
python Python 3.13.9 | pytest 8.3.4 | vchan-socket 4.1.0
main (af105736920a03d5ad1baa4c0406c67578404d20): exit code 0, ======================= 404 passed, 4 warnings in 43.32s =======================
fixed (96ed05148b42072ef10149eb2f5e29e8a523aab0): exit code 0, ======================= 407 passed, 4 warnings in 43.15s =======================
same failing tests on main and fixed: 0
CI_F41_DONE

# project CI image (Fedora 45): policy tests, the three new tests in three arms, black, pylint
python Python 3.15.2 | pytest 9.1.1 | python -m black, 26.12.0 (compiled: yes) | pylint 4.2.0 | vchan-socket 4.1.0
################ policy tests (qrexec/tests/policy) on the three trees
main (af10573, changed files: ): exit code 0, ======================= 131 passed, 4 warnings in 14.36s =======================
testsonly (af10573, changed files:  M qrexec/tests/policy/parser.py ): exit code 1, ================== 3 failed, 131 passed, 4 warnings in 14.55s ==================
fixed (96ed051, changed files: ): exit code 0, ======================= 134 passed, 4 warnings in 14.54s =======================
################ the three new tests, three arms
--- arm 1: main plus the new tests, fix not applied
exit code 1
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_redirected
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_chosen_in_ask
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_137_execute_remotevm_by_uuid
====================== 3 failed, 106 deselected in 0.28s =======================
--- arm 2: fix commit
exit code 0
qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_redirected PASSED [ 33%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_chosen_in_ask PASSED [ 66%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_137_execute_remotevm_by_uuid PASSED [100%]
====================== 3 passed, 106 deselected in 0.04s =======================
--- arm 3: fix commit with the parser change reverted (git checkout HEAD~1 -- qrexec/policy/parser.py)
exit code 1
====================== 3 failed, 106 deselected in 0.26s =======================
tree clean again: []
################ lint on the fix commit
All done! ✨ 🍰 ✨
2 files would be left unchanged.
black on the two changed files: exit code 0
pylint qrexec/policy/parser.py (fixed): exit code 0, Your code has been rated at 10.00/10  
pylint qrexec/policy/parser.py (main): exit code 0, Your code has been rated at 10.00/10 (previous run: 10.00/10, +0.00)  
CI_FAST_DONE
```

</details>

Fixes QubesOS/qubes-issues#10914

Written with AI assistance.
