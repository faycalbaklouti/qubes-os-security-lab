<details><summary>Test script (dom0)</summary>

```sh
#!/bin/bash
# PR QubesOS/qubes-core-qrexec#257: second concurrent 1 MiB qrexec call at the gntalloc limit.
set -u
L=/root/e2e/L3/log257; mkdir -p $L
exec > >(tee $L/run.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
cat /etc/qubes/policy.d/30-e2e-l3.policy
for v in e2e-l3-cstock e2e-l3-c257 e2e-l3-b; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= e2e-l3-cstock
qvm-create -q -C AppVM -t e2e-l3-t257 -l red --prop netvm= e2e-l3-c257
qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= e2e-l3-b
for v in e2e-l3-cstock e2e-l3-c257 e2e-l3-b; do qvm-tags $v add e2e-l3; qvm-start $v; done
qvm-run -q -u root --pass-io e2e-l3-b 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nsleep 40\necho service-ran-in-\$(hostname)\n" > /usr/local/etc/qubes-rpc/test.L3Hold; chmod +x /usr/local/etc/qubes-rpc/test.L3Hold; printf "#!/bin/sh\nwc -c\n" > /usr/local/etc/qubes-rpc/test.L3Count; chmod +x /usr/local/etc/qubes-rpc/test.L3Count'
for c in e2e-l3-cstock e2e-l3-c257; do
  echo; echo "=== caller $c: $(qvm-run -q -u root --pass-io $c 'rpm -q qubes-core-qrexec-vm')"
  qvm-run -q -u root --pass-io $c 'echo 1024 > /sys/module/xen_gntalloc/parameters/limit; echo gntalloc limit=$(cat /sys/module/xen_gntalloc/parameters/limit)'
  qvm-run -q --pass-io $c 'qrexec-client-vm --buffer-size=1048576 e2e-l3-b test.L3Hold > /tmp/first.out 2>&1 < /dev/null & sleep 8
    s=$(date +%s); qrexec-client-vm --buffer-size=1048576 e2e-l3-b test.L3Hold < /dev/null > /tmp/second.out 2>&1; rc=$?; e=$(date +%s)
    echo "second 1 MiB call: exit=$rc after $((e-s)) s"; echo "second call output:"; sed "s/^/  /" /tmp/second.out
    wait; echo "first call output:"; sed "s/^/  /" /tmp/first.out'
  echo "caller agent log (warnings/errors during the test):"
  qvm-run -q -u root --pass-io $c 'journalctl -q -u qubes-qrexec-agent --since "-3 min" | grep -iE "vchan|retry|buffer|fail" | tail -5'
  echo "target agent log:"
  qvm-run -q -u root --pass-io e2e-l3-b 'journalctl -q -u qubes-qrexec-agent --since "-3 min" | grep -viE "^$" | tail -6'
done
echo; echo "=== regression: default-size calls and normal 1 MiB call with the default limit"
for c in e2e-l3-cstock e2e-l3-c257; do
  qvm-run -q -u root --pass-io $c 'echo 65536 > /sys/module/xen_gntalloc/parameters/limit'
  qvm-run -q --pass-io $c 'for i in 1 2 3; do echo -n "default-size call: $(head -c 1000000 /dev/zero | qrexec-client-vm e2e-l3-b test.L3Count 2>&1) rc=$? / "; done; echo -n "1 MiB-buffer call: $(head -c 50000000 /dev/zero | qrexec-client-vm --buffer-size=1048576 e2e-l3-b test.L3Count 2>&1) rc=$?"; echo' 2>&1 | sed "s/^/$c: /"
done
echo "== done $(date -u +%FT%TZ)"
```

</details>

<details><summary>Before: stock 4.3.15 caller</summary>

```
=== caller e2e-l3-cstock: qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
gntalloc limit=1024
second 1 MiB call: exit=1 after 0 s
second call output:
  gntshr: error: ioctl failed: No space left on device
  2026-12-12 09:57:29.135 qrexec-client-vm[987]: qrexec-agent-data.c:366:handle_data_client: Data vchan connection failed
first call output:
  service-ran-in-e2e-l3-b
caller agent log (warnings/errors during the test):
target agent log:
Dec 12 09:57:19 e2e-l3-b qrexec-agent[636]: 2026-12-12 09:57:19.670 qrexec-agent[636]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.SetMonitorLayout+ dom0 (pid 638)
Dec 12 09:57:19 e2e-l3-b qrexec-agent[630]: 2026-12-12 09:57:19.825 qrexec-agent[630]: qrexec-agent-data.c:309:handle_new_process_common: pid 632 exited with 0
Dec 12 09:57:20 e2e-l3-b qrexec-agent[636]: 2026-12-12 09:57:20.592 qrexec-agent[636]: qrexec-agent-data.c:309:handle_new_process_common: pid 638 exited with 0
Dec 12 09:57:20 e2e-l3-b qrexec-agent[823]: 2026-12-12 09:57:20.920 qrexec-agent[823]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC test.L3Hold+ e2e-l3-cstock (pid 825)
Dec 12 09:58:01 e2e-l3-b qrexec-agent[823]: 2026-12-12 09:58:01.009 qrexec-agent[823]: qrexec-agent-data.c:309:handle_new_process_common: pid 825 exited with 0
Dec 12 09:58:01 e2e-l3-b qrexec-agent[995]: 2026-12-12 09:58:01.374 qrexec-agent[995]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.VMRootShell+ dom0 (pid 997)
```

</details>

<details><summary>After: caller with this change</summary>

```
=== caller e2e-l3-c257: qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr257.x86_64
gntalloc limit=1024
second 1 MiB call: exit=0 after 40 s
second call output:
  gntshr: error: ioctl failed: No space left on device
  2026-12-12 09:58:10.113 qrexec-client-vm[993]: qrexec-agent-data.c:369:handle_data_client: Cannot create a data vchan with 1048576-byte buffers, retrying with 65536 bytes
  service-ran-in-e2e-l3-b
first call output:
  service-ran-in-e2e-l3-b
caller agent log (warnings/errors during the test):
target agent log:
Dec 12 09:57:20 e2e-l3-b qrexec-agent[636]: 2026-12-12 09:57:20.592 qrexec-agent[636]: qrexec-agent-data.c:309:handle_new_process_common: pid 638 exited with 0
Dec 12 09:57:20 e2e-l3-b qrexec-agent[823]: 2026-12-12 09:57:20.920 qrexec-agent[823]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC test.L3Hold+ e2e-l3-cstock (pid 825)
Dec 12 09:58:01 e2e-l3-b qrexec-agent[823]: 2026-12-12 09:58:01.009 qrexec-agent[823]: qrexec-agent-data.c:309:handle_new_process_common: pid 825 exited with 0
Dec 12 09:58:01 e2e-l3-b qrexec-agent[995]: 2026-12-12 09:58:01.374 qrexec-agent[995]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.VMRootShell+ dom0 (pid 997)
Dec 12 09:58:01 e2e-l3-b qrexec-agent[995]: 2026-12-12 09:58:01.475 qrexec-agent[995]: qrexec-agent-data.c:309:handle_new_process_common: pid 997 exited with 0
Dec 12 09:58:50 e2e-l3-b qrexec-agent[1051]: 2026-12-12 09:58:50.554 qrexec-agent[1051]: qrexec-agent-data.c:274:handle_new_process_common: executed: user:QUBESRPC qubes.VMRootShell+ dom0 (pid 1053)
```

</details>

<details><summary>Regression: default-size and normal 1 MiB calls</summary>

```
=== regression: default-size calls and normal 1 MiB call with the default limit
e2e-l3-cstock: default-size call: 1000000 rc=0 / default-size call: 1000000 rc=0 / default-size call: 1000000 rc=0 / 1 MiB-buffer call: 50000000 rc=0
e2e-l3-c257: default-size call: 1000000 rc=0 / default-size call: 1000000 rc=0 / default-size call: 1000000 rc=0 / 1 MiB-buffer call: 50000000 rc=0
== done 2026-12-12T09:58:51Z
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-core-qrexec#257 head 3f4e0451f6a05d207c8521e2e2ef2f38ed485b8c
check-run  success    codecov/patch  https://github.com/QubesOS/qubes-core-qrexec/runs/146571814255
check-run  success    codecov/project  https://github.com/QubesOS/qubes-core-qrexec/runs/146571808355
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    docs/readthedocs.org:qubes-core-qrexec  https://qubes-doc--257.org.readthedocs.build/projects/core-qrexec/en/257/
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-core-qrexec/-/pipelines/3161908060
```

</details>
