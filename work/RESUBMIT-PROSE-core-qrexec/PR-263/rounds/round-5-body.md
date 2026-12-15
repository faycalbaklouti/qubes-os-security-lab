A file copy fails with "Request refused" when the caller names no target and the user picks a RemoteVM in the dom0 prompt.

Security grounds: a compromised qube can send a call to the RemoteVM it names even when the user picks another one in the dom0 prompt or an `allow` rule redirects the call with `target=`. I reproduced this with the official packages on Qubes OS 4.3.2. For a file copy, dom0 logged the call as allowed to the RemoteVM picked in the prompt, but the file reached the RemoteVM the caller named. A test call redirected with `target=` also ran in the RemoteVM the caller named. RemoteVMs aren't configured by default. On the calling system, the compromised qube needs only the stock `ask` rule for file copies. Both RemoteVMs must use the same relay qube, and the other system must allow the call to the RemoteVM the caller named. A `deny` rule for that RemoteVM still stops the call if it is the first rule that matches ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/limits-official/limits.txt)).

When a call to a RemoteVM is allowed, `AllowResolution.execute()` gives the transport RPC the target the caller asks for (`@default` when it names none), not the one the policy resolves. Use the name of the resolved target instead. The relay looks RemoteVMs up by name, and a request or a policy can give the target as `uuid:...`. So a call now also works when it gives the RemoteVM by UUID.

I tested the `release4.3` form of this change as `qubes-core-qrexec` 4.3.15 RPMs in dom0 of Qubes OS 4.3.2. One system stood in for both the calling and the remote system. With the patched packages, each call reached the RemoteVM dom0 resolved: the file copies, the redirected calls and a call by UUID. I then reinstalled the official packages and repeated these calls, except the file copy that names no target. Each gave the old result again. The other calls I tested gave the same results before and after.

On `main` (4.4) I ran only container tests: the unit tests pass in a Fedora 41 container, and lint is clean. Both new tests fail without the parser change. `release4.3` builds the transport service inside the list of answer lines, so it needs its own form of the patch. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md) has that patch, the logs and a reproducer.

<details><summary>Test layout, policy and the regression script</summary>

`[...]` in a log header marks one host field that is cut here. The logs in the record have it. The policy printed in `setup.txt` is the one first installed. The runs used `kit/policy.in`, which has one more rule, for the same redirect by UUID (`+uuidredir`). Both files carry the comment "same five rules as the rerun kit". It counts the five rules that `kit/repro-setup.sh` writes. Each `regression-test.txt` below is a version header followed by the output of `kit/repro-run.sh`, the last block of this fold.

`logs/live/setup.txt`

```
date 2026-12-14T14:25:40Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py

free Xen memory before: 15244 MiB
setup done: prefix rvtest, template fedora-44-xfce
kit setup exit code 0
note written in the calling qube
policy lint exit code 0
--- qubes
rvtest-drop|AppVM|Running|fedora-44-xfce|500
rvtest-drop-remote|RemoteVM|Running|-|0
rvtest-dvm|AppVM|Halted|fedora-44-xfce|-
rvtest-relay|AppVM|Running|fedora-44-xfce|500
rvtest-vault|AppVM|Running|fedora-44-xfce|500
rvtest-vault-remote|RemoteVM|Running|-|0
rvtest-work|AppVM|Running|fedora-44-xfce|500
rvtest-work-remote|RemoteVM|Running|-|0
--- RemoteVM properties
rvtest-vault-remote: relayvm=rvtest-relay transport_rpc=test.Relay
rvtest-drop-remote: relayvm=rvtest-relay transport_rpc=test.Relay
rvtest-work-remote: relayvm=rvtest-relay transport_rpc=test.Relay
--- template packages
qubes-core-qrexec-4.3.15-1.fc44.x86_64
qubes-core-agent-4.3.48-1.fc44.x86_64
--- policy file
# Test policy for the RemoteVM transport-target check. Names only the rvtest-* qubes.
#
# One system plays both sides, as in qubes-core-admin's TC_10_RemoteVM test:
#   rvtest-work           calling qube
#   rvtest-relay          relay qube, transport RPC test.Relay (that test's script)
#   rvtest-vault-remote   RemoteVM standing for rvtest-vault on "the other system"
#   rvtest-drop-remote    RemoteVM standing for rvtest-drop on "the other system"
#   rvtest-work-remote    how "the other system" sees the calling qube

# what the calling qube may do (same five rules as the rerun kit)
test.Where  +direct    rvtest-work  rvtest-vault-remote  allow
test.Where  +redirect  rvtest-work  @anyvm           allow target=rvtest-drop-remote
test.Where  +default   rvtest-work  @default         allow target=rvtest-drop-remote
# what "the other system" accepts from the calling qube
test.Where      *  rvtest-work-remote  rvtest-vault  allow
test.Where      *  rvtest-work-remote  rvtest-drop   allow
qubes.Filecopy  *  rvtest-work-remote  rvtest-vault  allow
qubes.Filecopy  *  rvtest-work-remote  rvtest-drop   allow

# must keep working: calls between local qubes, to dom0 and to disposables
test.Where       +local       rvtest-work  rvtest-vault        allow
test.Where       +localdeny   rvtest-work  @anyvm           deny
test.Where       +localredir  rvtest-work  @anyvm           allow target=rvtest-drop
test.Where       +localask    rvtest-work  @anyvm           ask
test.Where       +dvm         rvtest-work  @dispvm          allow
test.Where       +dvmnamed    rvtest-work  @dispvm:rvtest-dvm  allow
rvtest.WhoAmI  +local       rvtest-work  dom0             allow
# file copy without a prompt: to a local qube, and to a RemoteVM as in TC_10_RemoteVM
qubes.Filecopy  *  rvtest-work  rvtest-drop         allow
qubes.Filecopy  *  rvtest-work  rvtest-drop-remote  allow
free Xen memory after: 14588 MiB
SETUP_DONE 2026-12-14T14:26:31Z
```

`kit/policy.in`

```
# Test policy for the RemoteVM transport-target check. Names only the @P@-* qubes.
#
# One system plays both sides, as in qubes-core-admin's TC_10_RemoteVM test:
#   @P@-work           calling qube
#   @P@-relay          relay qube, transport RPC test.Relay (that test's script)
#   @P@-vault-remote   RemoteVM standing for @P@-vault on "the other system"
#   @P@-drop-remote    RemoteVM standing for @P@-drop on "the other system"
#   @P@-work-remote    how "the other system" sees the calling qube

# what the calling qube may do (same five rules as the rerun kit)
test.Where  +direct    @P@-work  @P@-vault-remote  allow
test.Where  +redirect  @P@-work  @anyvm           allow target=@P@-drop-remote
test.Where  +default   @P@-work  @default         allow target=@P@-drop-remote
# the same redirect with the RemoteVM given by UUID (@P@-drop-remote)
test.Where  +uuidredir  @P@-work  @anyvm          allow target=uuid:@DROPUUID@
# what "the other system" accepts from the calling qube
test.Where      *  @P@-work-remote  @P@-vault  allow
test.Where      *  @P@-work-remote  @P@-drop   allow
qubes.Filecopy  *  @P@-work-remote  @P@-vault  allow
qubes.Filecopy  *  @P@-work-remote  @P@-drop   allow

# must keep working: calls between local qubes, to dom0 and to disposables
test.Where       +local       @P@-work  @P@-vault        allow
test.Where       +localdeny   @P@-work  @anyvm           deny
test.Where       +localredir  @P@-work  @anyvm           allow target=@P@-drop
test.Where       +localask    @P@-work  @anyvm           ask
test.Where       +dvm         @P@-work  @dispvm          allow
test.Where       +dvmnamed    @P@-work  @dispvm:@P@-dvm  allow
@WHO@  +local       @P@-work  dom0             allow
# file copy without a prompt: to a local qube, and to a RemoteVM as in TC_10_RemoteVM
qubes.Filecopy  *  @P@-work  @P@-drop         allow
qubes.Filecopy  *  @P@-work  @P@-drop-remote  allow
```

`kit/repro-run.sh`

```
#!/bin/bash
# Rerun kit, step 2 of 3: the regression test. Exit code 0 when every call ran in
# the qube the policy resolved, 1 otherwise.
P=${P:-rvtest}
RUN="rvtest-run-$(date +%s)-$$"
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
rpm -q qubes-core-qrexec qubes-core-qrexec-dom0
sha256sum /usr/lib/python3*/site-packages/qrexec/policy/parser.py
qvm-run -q -u root --no-gui "$P-relay" "logger -t rvtest '$RUN'" < /dev/null
fail=0

check() {
    local name=$1 target=$2 arg=$3 want=$4 out
    out=$(qvm-run -q -p --no-gui "$P-work" "qrexec-client-vm $target test.Where+$arg" < /dev/null 2>&1 | tr '\n' ' ')
    if [ "${out%% *}" = "ran-in=$want" ]; then
        echo "PASS $name: $P-work -> $target, policy resolves to $want, got: $out"
    else
        echo "FAIL $name: $P-work -> $target, policy resolves to $want, got: $out"
        fail=1
    fi
}

check control-direct "$P-vault-remote" direct "$P-vault"
check redirect "$P-vault-remote" redirect "$P-drop"
check redirect-from-default @default default "$P-drop"
sleep 2
echo "transport calls the relay qube executed in this run:"
qvm-run -q -p -u root --no-gui "$P-relay" \
    "journalctl -b --no-pager -o cat | awk -v m='$RUN' 'index(\$0, m) {f = 1; next} f' | grep -o 'executed: .*QUBESRPC test.Relay[^ ]* [^ ]*'" < /dev/null | sed 's/^/  /'
[ "$fail" = 0 ] && echo "RESULT: PASS" || echo "RESULT: FAIL"
exit $fail
```

</details>

<details><summary>Before: official qubes-core-qrexec 4.3.15-1.fc41</summary>

`logs/live/1-official/regression-test.txt`

```
date 2026-12-14T15:01:50Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
3092ac03aa0cd5836643083b59e4f77b024e3b839d09af6d0cb4ea8eda4bd8b7  /etc/qubes/policy.d/29-rvtest.policy
policy daemon lines below: only those naming a rvtest-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls

date 2026-12-14T15:01:50Z
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
PASS control-direct: rvtest-work -> rvtest-vault-remote, policy resolves to rvtest-vault, got: ran-in=rvtest-vault source-seen=rvtest-work-remote 
FAIL redirect: rvtest-work -> rvtest-vault-remote, policy resolves to rvtest-drop, got: ran-in=rvtest-vault source-seen=rvtest-work-remote 
FAIL redirect-from-default: rvtest-work -> @default, policy resolves to rvtest-drop, got: Request refused 
transport calls the relay qube executed in this run:
  executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+direct rvtest-work
  executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+redirect rvtest-work
  executed: user:QUBESRPC test.Relay+@default+test.Where+default rvtest-work
RESULT: FAIL
exit code 1
```

`logs/live/1-official/G1-filecopy-named-remotevm.txt`

```
### G1-filecopy-named-remotevm
  [rvtest-work]$ qvm-copy-to-vm rvtest-vault-remote /home/user/note.txt
  [dom0 screen] saved screenshots/1-official-G1-filecopy-named-remotevm.png 1024x768, 456 distinct colours sampled
  [dom0 prompt] target typed: rvtest-drop-remote, then Enter (pressed 1 time(s))
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> rvtest-vault-remote: allowed to rvtest-drop-remote
    qrexec: qubes.Filecopy+: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-vault-remote+qubes.Filecopy+ rvtest-work

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/rvtest-work-remote/note.txt
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
```

`logs/live/1-official/G2-filecopy-default-target.txt`

```
### G2-filecopy-default-target
  [rvtest-work]$ qvm-copy /home/user/note.txt
  [dom0 screen] saved screenshots/1-official-G2-filecopy-default-target.png 1024x768, 396 distinct colours sampled
  [dom0 prompt] target typed: rvtest-drop-remote, then Enter (pressed 1 time(s))
    sent 0/1 KB
    Request refused
    EOF
    exit code 126
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> @default: allowed to rvtest-drop-remote
    qrexec: qubes.Filecopy+: rvtest-relay -> @default: denied: denied by the user /etc/qubes/policy.d/90-default.policy:31
  relay qube executed:
    executed: user:QUBESRPC test.Relay+@default+qubes.Filecopy+ rvtest-work

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
```

`logs/live/1-official/uuid-target.txt`

```
date 2026-12-14T15:01:54Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
3092ac03aa0cd5836643083b59e4f77b024e3b839d09af6d0cb4ea8eda4bd8b7  /etc/qubes/policy.d/29-rvtest.policy
policy daemon lines below: only those naming a rvtest-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls

### remotevm-by-uuid
  [rvtest-work]$ qrexec-client-vm uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b test.Where+direct
    Request refused
    exit code 126
  dom0 policy daemon:
    qrexec: test.Where+direct: rvtest-work -> uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b: allowed to uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b
    qrexec: test.Where+direct: rvtest-relay -> uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b: denied: no matching rule found
  relay qube executed:
    executed: user:QUBESRPC test.Relay+uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b+test.Where+direct rvtest-work

### redirect-by-uuid
  [rvtest-work]$ qrexec-client-vm rvtest-vault-remote test.Where+uuidredir
    ran-in=rvtest-vault source-seen=rvtest-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+uuidredir: rvtest-work -> rvtest-vault-remote: allowed to uuid:2d0db064-3a54-441d-a9f2-7ed2d81e66a8
    qrexec: test.Where+uuidredir: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+uuidredir rvtest-work
```

</details>

<details><summary>After: 4.3.15-1 built with this change</summary>

`logs/live/2-patched/install.txt`

```
date 2026-12-14T15:03:05Z
before: qubes-core-qrexec-4.3.15-1.fc41.x86_64 qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 
97b4ba2cc506720c52b5007a788cc7cf2932a2320e130faa1851bc58ad1d3887  ./qubes-core-qrexec-4.3.15-1.pr263.fc41.x86_64.rpm
4cca1f70a937c59cd71b1925013fc393c182adca3b26f565dc8339e01e8216f7  ./qubes-core-qrexec-dom0-4.3.15-1.pr263.fc41.x86_64.rpm
fff4edbced29c5a7ee1129f6bbede591a9d2220165da2b5a677e114f98627093  ./qubes-core-qrexec-libs-4.3.15-1.pr263.fc41.x86_64.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-qrexec-libs-4.3.15-1.pr263.########################################
qubes-core-qrexec-4.3.15-1.pr263.fc41 ########################################
qubes-core-qrexec-dom0-4.3.15-1.pr263.########################################
Cleaning up / removing...
qubes-core-qrexec-dom0-4.3.15-1.fc41  ########################################
qubes-core-qrexec-4.3.15-1.fc41       ########################################
qubes-core-qrexec-libs-4.3.15-1.fc41  ########################################
rpm exit code 0
after:  qubes-core-qrexec-4.3.15-1.pr263.fc41.x86_64 qubes-core-qrexec-libs-4.3.15-1.pr263.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.pr263.fc41.x86_64 
policy daemon: active, qubesd: active
rpm -V exit code 0 (no lines above means every packaged file matches its package)
579efdf29a37c95c74a3f7bde82ef480ce1dc03ba17b4e33582c1feb83bdfe41  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
852:                    f"service={transport_rpc}+{target_info['name']}+{request.service}{request.argument}",
1461:            "<{} service={!r} argument={!r}"
```

`logs/live/2-patched/regression-test.txt`

```
date 2026-12-14T15:03:10Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.pr263.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.pr263.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.pr263.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
579efdf29a37c95c74a3f7bde82ef480ce1dc03ba17b4e33582c1feb83bdfe41  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
3092ac03aa0cd5836643083b59e4f77b024e3b839d09af6d0cb4ea8eda4bd8b7  /etc/qubes/policy.d/29-rvtest.policy
policy daemon lines below: only those naming a rvtest-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls

date 2026-12-14T15:03:10Z
qubes-core-qrexec-4.3.15-1.pr263.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.pr263.fc41.x86_64
579efdf29a37c95c74a3f7bde82ef480ce1dc03ba17b4e33582c1feb83bdfe41  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
PASS control-direct: rvtest-work -> rvtest-vault-remote, policy resolves to rvtest-vault, got: ran-in=rvtest-vault source-seen=rvtest-work-remote 
PASS redirect: rvtest-work -> rvtest-vault-remote, policy resolves to rvtest-drop, got: ran-in=rvtest-drop source-seen=rvtest-work-remote 
PASS redirect-from-default: rvtest-work -> @default, policy resolves to rvtest-drop, got: ran-in=rvtest-drop source-seen=rvtest-work-remote 
transport calls the relay qube executed in this run:
  executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+direct rvtest-work
  executed: user:QUBESRPC test.Relay+rvtest-drop-remote+test.Where+redirect rvtest-work
  executed: user:QUBESRPC test.Relay+rvtest-drop-remote+test.Where+default rvtest-work
RESULT: PASS
exit code 0
```

`logs/live/2-patched/G1-filecopy-named-remotevm.txt`

```
### G1-filecopy-named-remotevm
  [rvtest-work]$ qvm-copy-to-vm rvtest-vault-remote /home/user/note.txt
  [dom0 screen] saved screenshots/2-patched-G1-filecopy-named-remotevm.png 1024x768, 352 distinct colours sampled
  [dom0 prompt] target typed: rvtest-drop-remote, then Enter (pressed 1 time(s))
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> rvtest-vault-remote: allowed to rvtest-drop-remote
    qrexec: qubes.Filecopy+: rvtest-work-remote -> rvtest-drop: allowed to rvtest-drop
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-drop-remote+qubes.Filecopy+ rvtest-work

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/rvtest-work-remote/note.txt
```

`logs/live/2-patched/G2-filecopy-default-target.txt`

```
### G2-filecopy-default-target
  [rvtest-work]$ qvm-copy /home/user/note.txt
  [dom0 screen] saved screenshots/2-patched-G2-filecopy-default-target.png 1024x768, 352 distinct colours sampled
  [dom0 prompt] target typed: rvtest-drop-remote, then Enter (pressed 1 time(s))
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> @default: allowed to rvtest-drop-remote
    qrexec: qubes.Filecopy+: rvtest-work-remote -> rvtest-drop: allowed to rvtest-drop
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-drop-remote+qubes.Filecopy+ rvtest-work

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/rvtest-work-remote/note.txt
```

`logs/live/2-patched/uuid-target.txt`

```
date 2026-12-14T15:03:14Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.pr263.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.pr263.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.pr263.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
579efdf29a37c95c74a3f7bde82ef480ce1dc03ba17b4e33582c1feb83bdfe41  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
3092ac03aa0cd5836643083b59e4f77b024e3b839d09af6d0cb4ea8eda4bd8b7  /etc/qubes/policy.d/29-rvtest.policy
policy daemon lines below: only those naming a rvtest-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls

### remotevm-by-uuid
  [rvtest-work]$ qrexec-client-vm uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b test.Where+direct
    ran-in=rvtest-vault source-seen=rvtest-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+direct: rvtest-work -> uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b: allowed to uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b
    qrexec: test.Where+direct: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+direct rvtest-work

### redirect-by-uuid
  [rvtest-work]$ qrexec-client-vm rvtest-vault-remote test.Where+uuidredir
    ran-in=rvtest-drop source-seen=rvtest-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+uuidredir: rvtest-work -> rvtest-vault-remote: allowed to uuid:2d0db064-3a54-441d-a9f2-7ed2d81e66a8
    qrexec: test.Where+uuidredir: rvtest-work-remote -> rvtest-drop: allowed to rvtest-drop
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-drop-remote+test.Where+uuidredir rvtest-work
```

</details>

<details><summary>Official packages installed again</summary>

`logs/live/3-official-again/install.txt`

```
date 2026-12-14T15:04:24Z
before: qubes-core-qrexec-4.3.15-1.pr263.fc41.x86_64 qubes-core-qrexec-libs-4.3.15-1.pr263.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.pr263.fc41.x86_64 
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
qubes-core-qrexec-dom0-4.3.15-1.pr263.########################################
qubes-core-qrexec-4.3.15-1.pr263.fc41 ########################################
qubes-core-qrexec-libs-4.3.15-1.pr263.########################################
rpm exit code 0
after:  qubes-core-qrexec-4.3.15-1.fc41.x86_64 qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 
policy daemon: active, qubesd: active
rpm -V exit code 0 (no lines above means every packaged file matches its package)
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
852:                    f"service={transport_rpc}+{request.target}+{request.service}{request.argument}",
1461:            "<{} service={!r} argument={!r}"
```

`logs/live/3-official-again/regression-test.txt`

```
date 2026-12-14T15:04:29Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
3092ac03aa0cd5836643083b59e4f77b024e3b839d09af6d0cb4ea8eda4bd8b7  /etc/qubes/policy.d/29-rvtest.policy
policy daemon lines below: only those naming a rvtest-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls

date 2026-12-14T15:04:29Z
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
PASS control-direct: rvtest-work -> rvtest-vault-remote, policy resolves to rvtest-vault, got: ran-in=rvtest-vault source-seen=rvtest-work-remote 
FAIL redirect: rvtest-work -> rvtest-vault-remote, policy resolves to rvtest-drop, got: ran-in=rvtest-vault source-seen=rvtest-work-remote 
FAIL redirect-from-default: rvtest-work -> @default, policy resolves to rvtest-drop, got: Request refused 
transport calls the relay qube executed in this run:
  executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+direct rvtest-work
  executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+redirect rvtest-work
  executed: user:QUBESRPC test.Relay+@default+test.Where+default rvtest-work
RESULT: FAIL
exit code 1
```

`logs/live/3-official-again/G1-filecopy-named-remotevm.txt`

```
### G1-filecopy-named-remotevm
  [rvtest-work]$ qvm-copy-to-vm rvtest-vault-remote /home/user/note.txt
  [dom0 screen] saved screenshots/3-official-again-G1-filecopy-named-remotevm.png 1024x768, 389 distinct colours sampled
  [dom0 prompt] target typed: rvtest-drop-remote, then Enter (pressed 1 time(s))
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> rvtest-vault-remote: allowed to rvtest-drop-remote
    qrexec: qubes.Filecopy+: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-vault-remote+qubes.Filecopy+ rvtest-work

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/rvtest-work-remote/note.txt
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
```

`logs/live/3-official-again/uuid-target.txt`

```
date 2026-12-14T15:04:32Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
3092ac03aa0cd5836643083b59e4f77b024e3b839d09af6d0cb4ea8eda4bd8b7  /etc/qubes/policy.d/29-rvtest.policy
policy daemon lines below: only those naming a rvtest-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls

### remotevm-by-uuid
  [rvtest-work]$ qrexec-client-vm uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b test.Where+direct
    Request refused
    exit code 126
  dom0 policy daemon:
    qrexec: test.Where+direct: rvtest-work -> uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b: allowed to uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b
    qrexec: test.Where+direct: rvtest-relay -> uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b: denied: no matching rule found
  relay qube executed:
    executed: user:QUBESRPC test.Relay+uuid:6a2453ed-3d2f-4626-9d3f-f69cb337fc5b+test.Where+direct rvtest-work

### redirect-by-uuid
  [rvtest-work]$ qrexec-client-vm rvtest-vault-remote test.Where+uuidredir
    ran-in=rvtest-vault source-seen=rvtest-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+uuidredir: rvtest-work -> rvtest-vault-remote: allowed to uuid:2d0db064-3a54-441d-a9f2-7ed2d81e66a8
    qrexec: test.Where+uuidredir: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+uuidredir rvtest-work
```

</details>

<details><summary>Must keep working: official packages, then with this change</summary>

`logs/live/1-official/must-keep-working.txt`

```
date 2026-12-14T15:01:57Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
3092ac03aa0cd5836643083b59e4f77b024e3b839d09af6d0cb4ea8eda4bd8b7  /etc/qubes/policy.d/29-rvtest.policy
policy daemon lines below: only those naming a rvtest-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls

== Calls between local qubes
### R1-local-allow
  [rvtest-work]$ qrexec-client-vm rvtest-vault test.Where+local
    ran-in=rvtest-vault source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+local: rvtest-work -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    (no transport call)

### R2-local-deny
  [rvtest-work]$ qrexec-client-vm rvtest-vault test.Where+localdeny
    Request refused
    exit code 126
  dom0 policy daemon:
    qrexec: test.Where+localdeny: rvtest-work -> rvtest-vault: denied: denied by policy /etc/qubes/policy.d/29-rvtest.policy:24
  relay qube executed:
    (no transport call)

### R3-local-redirect
  [rvtest-work]$ qrexec-client-vm rvtest-vault test.Where+localredir
    ran-in=rvtest-drop source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+localredir: rvtest-work -> rvtest-vault: allowed to rvtest-drop
  relay qube executed:
    (no transport call)

### R4-dom0-target
  [rvtest-work]$ qrexec-client-vm dom0 rvtest.WhoAmI+local
    ran-in=dom0 source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: rvtest.WhoAmI+local: rvtest-work -> dom0: allowed to dom0
  relay qube executed:
    (no transport call)

### R5-default-target-to-dom0
  [rvtest-work]$ qrexec-client-vm @default qubes.GetDate
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.GetDate+: rvtest-work -> @default: allowed to dom0
  relay qube executed:
    (no transport call)

### R6-filecopy-local
  [rvtest-work]$ qvm-copy-to-vm rvtest-drop /home/user/note.txt
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> rvtest-drop: allowed to rvtest-drop
  relay qube executed:
    (no transport call)

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/rvtest-work/note.txt

== Disposables
### R7-default-dispvm
  [rvtest-work]$ qrexec-client-vm @dispvm test.Where+dvm
    ran-in=disp9418 source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+dvm: rvtest-work -> @dispvm: allowed to @dispvm:rvtest-dvm
  relay qube executed:
    (no transport call)

### R8-named-dispvm
  [rvtest-work]$ qrexec-client-vm @dispvm:rvtest-dvm test.Where+dvmnamed
    ran-in=disp2413 source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+dvmnamed: rvtest-work -> @dispvm:rvtest-dvm: allowed to @dispvm:rvtest-dvm
  relay qube executed:
    (no transport call)

== RemoteVM calls that already worked
### R9-remotevm-direct
  [rvtest-work]$ qrexec-client-vm rvtest-vault-remote test.Where+direct
    ran-in=rvtest-vault source-seen=rvtest-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+direct: rvtest-work -> rvtest-vault-remote: allowed to rvtest-vault-remote
    qrexec: test.Where+direct: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+direct rvtest-work

### R10-remote-to-local
  [rvtest-relay]$ qrexec-client-vm --source-qube=rvtest-work-remote rvtest-vault test.Where+b1
    ran-in=rvtest-vault source-seen=rvtest-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+b1: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    (no transport call)

### R11-filecopy-to-remotevm
  [rvtest-work]$ qvm-copy-to-vm rvtest-drop-remote /home/user/note.txt
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> rvtest-drop-remote: allowed to rvtest-drop-remote
    qrexec: qubes.Filecopy+: rvtest-work-remote -> rvtest-drop: allowed to rvtest-drop
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-drop-remote+qubes.Filecopy+ rvtest-work

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/rvtest-work-remote/note.txt
```

`logs/live/1-official/G4-local-ask.txt`

```
### G4-local-ask
  [rvtest-work]$ qrexec-client-vm rvtest-vault test.Where+localask
  [dom0 screen] saved screenshots/1-official-G4-local-ask.png 1024x768, 352 distinct colours sampled
  [dom0 prompt] target typed: rvtest-drop, then Enter (pressed 1 time(s))
    ran-in=rvtest-drop source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+localask: rvtest-work -> rvtest-vault: allowed to rvtest-drop
  relay qube executed:
    (no transport call)
```

`logs/live/2-patched/must-keep-working.txt`

```
date 2026-12-14T15:03:17Z
Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41.x86_64 [...]
qubes-core-qrexec-4.3.15-1.pr263.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.pr263.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.pr263.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
579efdf29a37c95c74a3f7bde82ef480ce1dc03ba17b4e33582c1feb83bdfe41  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
3092ac03aa0cd5836643083b59e4f77b024e3b839d09af6d0cb4ea8eda4bd8b7  /etc/qubes/policy.d/29-rvtest.policy
policy daemon lines below: only those naming a rvtest-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls

== Calls between local qubes
### R1-local-allow
  [rvtest-work]$ qrexec-client-vm rvtest-vault test.Where+local
    ran-in=rvtest-vault source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+local: rvtest-work -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    (no transport call)

### R2-local-deny
  [rvtest-work]$ qrexec-client-vm rvtest-vault test.Where+localdeny
    Request refused
    exit code 126
  dom0 policy daemon:
    qrexec: test.Where+localdeny: rvtest-work -> rvtest-vault: denied: denied by policy /etc/qubes/policy.d/29-rvtest.policy:24
  relay qube executed:
    (no transport call)

### R3-local-redirect
  [rvtest-work]$ qrexec-client-vm rvtest-vault test.Where+localredir
    ran-in=rvtest-drop source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+localredir: rvtest-work -> rvtest-vault: allowed to rvtest-drop
  relay qube executed:
    (no transport call)

### R4-dom0-target
  [rvtest-work]$ qrexec-client-vm dom0 rvtest.WhoAmI+local
    ran-in=dom0 source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: rvtest.WhoAmI+local: rvtest-work -> dom0: allowed to dom0
  relay qube executed:
    (no transport call)

### R5-default-target-to-dom0
  [rvtest-work]$ qrexec-client-vm @default qubes.GetDate
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.GetDate+: rvtest-work -> @default: allowed to dom0
  relay qube executed:
    (no transport call)

### R6-filecopy-local
  [rvtest-work]$ qvm-copy-to-vm rvtest-drop /home/user/note.txt
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> rvtest-drop: allowed to rvtest-drop
  relay qube executed:
    (no transport call)

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/rvtest-work/note.txt

== Disposables
### R7-default-dispvm
  [rvtest-work]$ qrexec-client-vm @dispvm test.Where+dvm
    ran-in=disp996 source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+dvm: rvtest-work -> @dispvm: allowed to @dispvm:rvtest-dvm
  relay qube executed:
    (no transport call)

### R8-named-dispvm
  [rvtest-work]$ qrexec-client-vm @dispvm:rvtest-dvm test.Where+dvmnamed
    ran-in=disp1837 source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+dvmnamed: rvtest-work -> @dispvm:rvtest-dvm: allowed to @dispvm:rvtest-dvm
  relay qube executed:
    (no transport call)

== RemoteVM calls that already worked
### R9-remotevm-direct
  [rvtest-work]$ qrexec-client-vm rvtest-vault-remote test.Where+direct
    ran-in=rvtest-vault source-seen=rvtest-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+direct: rvtest-work -> rvtest-vault-remote: allowed to rvtest-vault-remote
    qrexec: test.Where+direct: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-vault-remote+test.Where+direct rvtest-work

### R10-remote-to-local
  [rvtest-relay]$ qrexec-client-vm --source-qube=rvtest-work-remote rvtest-vault test.Where+b1
    ran-in=rvtest-vault source-seen=rvtest-work-remote
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+b1: rvtest-work-remote -> rvtest-vault: allowed to rvtest-vault
  relay qube executed:
    (no transport call)

### R11-filecopy-to-remotevm
  [rvtest-work]$ qvm-copy-to-vm rvtest-drop-remote /home/user/note.txt
    In order to avoid typing target qube name twice, use qvm-copy/qvm-move instead of qvm-copy-to-vm/qvm-move-to-vm.
    sent 0/1 KB
    sent 1/1 KB
    exit code 0
  dom0 policy daemon:
    qrexec: qubes.Filecopy+: rvtest-work -> rvtest-drop-remote: allowed to rvtest-drop-remote
    qrexec: qubes.Filecopy+: rvtest-work-remote -> rvtest-drop: allowed to rvtest-drop
  relay qube executed:
    executed: user:QUBESRPC test.Relay+rvtest-drop-remote+qubes.Filecopy+ rvtest-work

  where the file landed:
    [rvtest-vault]$ find /home/user/QubesIncoming -type f
    [rvtest-drop]$ find /home/user/QubesIncoming -type f
      /home/user/QubesIncoming/rvtest-work-remote/note.txt
```

`logs/live/2-patched/G4-local-ask.txt`

```
### G4-local-ask
  [rvtest-work]$ qrexec-client-vm rvtest-vault test.Where+localask
  [dom0 screen] saved screenshots/2-patched-G4-local-ask.png 1024x768, 352 distinct colours sampled
  [dom0 prompt] target typed: rvtest-drop, then Enter (pressed 1 time(s))
    ran-in=rvtest-drop source-seen=rvtest-work
    exit code 0
  dom0 policy daemon:
    qrexec: test.Where+localask: rvtest-work -> rvtest-vault: allowed to rvtest-drop
  relay qube executed:
    (no transport call)
```

</details>

<details><summary>Unit tests and lint</summary>

In the CI image of the project (Fedora 45) the same 47 tests of the GTK prompt fail on `main` and on the commit, because the container can't start the sandboxed icon loader. An earlier run there failed one more test on the commit, a socket test of the C agent (`BrokenPipeError`, [full log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/logs/unit/ci-image-earlier-run-run-tests-commit.log)). That test passed 30 of 30 repeats on each tree. In the Fedora 41 container every test passes.

`logs/unit/ci-image.txt`

```
NAME="Fedora Linux"
VERSION="45 (Container Image)"
uid=11000(gitlab-runner) gid=11000(gitlab-runner) groups=11000(gitlab-runner)
python Python 3.15.2 | pytest 9.1.1 | vchan-socket 4.1.0
main: commit af105736920a03d5ad1baa4c0406c67578404d20, tree 5ab0447bc3d1e6d74ce3cc2da921cdf00a548d75, changed files: []
testsonly: commit af105736920a03d5ad1baa4c0406c67578404d20, tree 5ab0447bc3d1e6d74ce3cc2da921cdf00a548d75, changed files: [ M qrexec/tests/policy/parser.py ]
fixed: commit f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1, tree ce404c673990757b8aa7b1de00735face6451a8a, changed files: []
################ policy tests (qrexec/tests/policy) on the three trees
main: exit code 0, ======================= 131 passed, 4 warnings in 14.58s =======================
testsonly: exit code 1, ================== 2 failed, 131 passed, 4 warnings in 14.80s ==================
fixed: exit code 0, ======================= 133 passed, 4 warnings in 14.51s =======================
################ the new tests, three runs (-k 'test_135 or test_136')
--- run 1: main plus the new tests, parser.py unchanged
exit code 1
qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask FAILED [ 50%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid FAILED [100%]
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid
====================== 2 failed, 106 deselected in 0.18s =======================
--- run 2: the commit
exit code 0
qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask PASSED [ 50%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid PASSED [100%]
====================== 2 passed, 106 deselected in 0.04s =======================
--- run 3: the commit with the parser change reverted (git checkout HEAD~1 -- qrexec/policy/parser.py)
exit code 1
qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask FAILED [ 50%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid FAILED [100%]
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid
====================== 2 failed, 106 deselected in 0.21s =======================
tree clean again: []
CI_FAST_DONE
################ full xvfb-run ./run-tests, as the checks:tests job runs it
main: exit code 1, ======= 47 failed, 357 passed, 40 warnings, 42 subtests passed in 41.34s =======
main: env TERM=dumb ./run-vim-tests exit code 0
fixed: exit code 1, ======= 47 failed, 359 passed, 40 warnings, 42 subtests passed in 42.10s =======
fixed: env TERM=dumb ./run-vim-tests exit code 0
same failing tests on main and fixed: 47
     11 FAILED qrexec/tests/gtkhelpers.py::VMListModelerTest
      9 FAILED qrexec/tests/rpcconfirmation.py::RPCConfirmationWindowTestBase
      4 FAILED qrexec/tests/rpcconfirmation.py::RPCConfirmationWindowTestWhitelist
     10 FAILED qrexec/tests/rpcconfirmation.py::RPCConfirmationWindowTestWithDispVMTarget
     10 FAILED qrexec/tests/rpcconfirmation.py::RPCConfirmationWindowTestWithTarget
      3 FAILED qrexec/tests/rpcconfirmation.py::RPCConfirmationWindowTestWithTargetInvalid
CI_INNER_DONE
```

`logs/unit/ci-image-earlier-run.txt`

```
NAME="Fedora Linux"
VERSION="45 (Container Image)"
uid=11000(gitlab-runner) gid=11000(gitlab-runner) groups=11000(gitlab-runner)
python Python 3.15.2 | pytest 9.1.1 | vchan-socket 4.1.0
main: commit af105736920a03d5ad1baa4c0406c67578404d20, tree 5ab0447bc3d1e6d74ce3cc2da921cdf00a548d75, changed files: []
testsonly: commit af105736920a03d5ad1baa4c0406c67578404d20, tree 5ab0447bc3d1e6d74ce3cc2da921cdf00a548d75, changed files: [ M qrexec/tests/policy/parser.py ]
fixed: commit f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1, tree ce404c673990757b8aa7b1de00735face6451a8a, changed files: []
################ policy tests (qrexec/tests/policy) on the three trees
main: exit code 0, ======================= 131 passed, 4 warnings in 14.63s =======================
testsonly: exit code 1, ================== 2 failed, 131 passed, 4 warnings in 14.57s ==================
fixed: exit code 0, ======================= 133 passed, 4 warnings in 14.75s =======================
################ the new tests, three runs (-k 'test_135 or test_136')
--- run 1: main plus the new tests, parser.py unchanged
exit code 1
qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask FAILED [ 50%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid FAILED [100%]
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid
====================== 2 failed, 106 deselected in 0.20s =======================
--- run 2: the commit
exit code 0
qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask PASSED [ 50%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid PASSED [100%]
====================== 2 passed, 106 deselected in 0.04s =======================
--- run 3: the commit with the parser change reverted (git checkout HEAD~1 -- qrexec/policy/parser.py)
exit code 1
qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask FAILED [ 50%]
qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid FAILED [100%]
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_135_execute_remotevm_chosen_in_ask
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_136_execute_remotevm_redirected_by_uuid
====================== 2 failed, 106 deselected in 0.27s =======================
tree clean again: []
CI_FAST_DONE
################ full xvfb-run ./run-tests, as the checks:tests job runs it
main: exit code 1, ======= 47 failed, 357 passed, 40 warnings, 42 subtests passed in 41.97s =======
main: env TERM=dumb ./run-vim-tests exit code 0
fixed: exit code 1, ======= 48 failed, 358 passed, 40 warnings, 42 subtests passed in 42.10s =======
fixed: env TERM=dumb ./run-vim-tests exit code 0
failing tests differ:
47a48
> FAILED qrexec/tests/socket/agent.py::TestAgentExecQubesRpc::test_connect_socket_tcp_unexpected_host
CI_INNER_DONE
```

`logs/unit/ci-image-socket-test-30-runs.txt`

```
NAME="Fedora Linux"
VERSION="45 (Container Image)"
main (af10573, tree 5ab0447bc3d1e6d74ce3cc2da921cdf00a548d75): test_connect_socket_tcp_unexpected_host, 30 runs: 30 passed, 0 failed
fixed (f2ac6b7, tree ce404c673990757b8aa7b1de00735face6451a8a): test_connect_socket_tcp_unexpected_host, 30 runs: 30 passed, 0 failed
FLAKY_DONE
```

`logs/unit/fedora41-main.txt`

```
NAME="Fedora Linux"
VERSION="41 (Container Image)"
tree main: commit af105736920a03d5ad1baa4c0406c67578404d20 ci: switch to devel, add openqa build, tree 5ab0447bc3d1e6d74ce3cc2da921cdf00a548d75, status []
python Python 3.13.9 | pytest 8.3.4 | vchan-socket 4.1.0 (vchan-socket e1da6dacf19056bfd4be4ecc43521bcba14e206d)
xvfb-run ./run-tests (main): exit code 0, ======================= 404 passed, 4 warnings in 44.49s =======================
failed or errored tests: 0
env TERM=dumb ./run-vim-tests (main): exit code 0, endfunction
F41_DONE main
```

`logs/unit/fedora41-commit.txt`

```
NAME="Fedora Linux"
VERSION="41 (Container Image)"
tree fixed: commit f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1 policy: pass the resolved target to the RemoteVM transport, tree ce404c673990757b8aa7b1de00735face6451a8a, status []
python Python 3.13.9 | pytest 8.3.4 | vchan-socket 4.1.0 (vchan-socket e1da6dacf19056bfd4be4ecc43521bcba14e206d)
xvfb-run ./run-tests (fixed): exit code 0, ======================= 406 passed, 4 warnings in 44.79s =======================
failed or errored tests: 0
env TERM=dumb ./run-vim-tests (fixed): exit code 0, endfunction
make -C fuzz test (fixed): exit code 0, 3 fuzzers finished
Done 100000 runs in 0 second(s)
Done 100000 runs in 0 second(s)
Done 100000 runs in 0 second(s)
F41_DONE fixed
```

`logs/unit/lint-main.txt`

```
NAME="Fedora Linux"
VERSION="45 (Container Image)"
tree main: commit af105736920a03d5ad1baa4c0406c67578404d20 ci: switch to devel, add openqa build, tree 5ab0447bc3d1e6d74ce3cc2da921cdf00a548d75, status []
black, 26.5.1 (compiled: no) | pylint 4.0.10 astroid 4.1.2 Python 3.15.2 (3.15.2-1.fc45.x86_64, Oct 26 2026, 00:00:00) [GCC 16.2.1 20260819 (Red Hat 16.2.1-2)] 
black -l80 -v --diff --color --check --extend-exclude artifacts/ qrexec (main): exit code 0, 43 files would be left unchanged.
pylint-3 --ignore=artifacts qrexec (main): exit code 0, 0 messages, Your code has been rated at 10.00/10
LINT_DONE main
```

`logs/unit/lint-commit.txt`

```
NAME="Fedora Linux"
VERSION="45 (Container Image)"
tree fixed: commit f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1 policy: pass the resolved target to the RemoteVM transport, tree ce404c673990757b8aa7b1de00735face6451a8a, status []
black, 26.5.1 (compiled: no) | pylint 4.0.10 astroid 4.1.2 Python 3.15.2 (3.15.2-1.fc45.x86_64, Oct 26 2026, 00:00:00) [GCC 16.2.1 20260819 (Red Hat 16.2.1-2)] 
black -l80 -v --diff --color --check --extend-exclude artifacts/ qrexec (fixed): exit code 0, 43 files would be left unchanged.
pylint-3 --ignore=artifacts qrexec (fixed): exit code 0, 0 messages, Your code has been rated at 10.00/10
LINT_DONE fixed
```

</details>

Fixes QubesOS/qubes-issues#10914

Models used: finding of the redirect case by Gemini 4 Carbon, verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
