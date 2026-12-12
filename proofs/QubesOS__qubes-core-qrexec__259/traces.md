<details><summary>Test script (dom0, bare-metal Qubes OS 4.3.2)</summary>

```sh
#!/bin/bash
# PR QubesOS/qubes-core-qrexec#259: idle qrexec-agent wakeups, stock vs PR build.
set -u
L=/root/e2e/L3/log259; mkdir -p $L
exec > >(tee $L/run.log) 2>&1
echo "== $(date -u +%FT%TZ) host $(hostname) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
rpm -q qubes-core-qrexec qubes-core-qrexec-dom0
for v in e2e-l3-astock e2e-l3-a259; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
qvm-create -q -C AppVM -t e2e-l3-tpl -l red --prop netvm= e2e-l3-astock
qvm-create -q -C AppVM -t e2e-l3-t259 -l red --prop netvm= e2e-l3-a259
for v in e2e-l3-astock e2e-l3-a259; do qvm-tags $v add e2e-l3; qvm-start $v; done
for v in e2e-l3-astock e2e-l3-a259; do
  echo "-- $v"; qvm-run -q -u root --pass-io $v 'rpm -q qubes-core-qrexec-vm; uname -r'
done
sleep 20
echo "== idle main-thread context switches per 60 s, sampled inside each qube by a detached sampler (no qrexec calls during the windows)"
cat > $L/sampler.sh <<'EOS'
p=$(systemctl show -P MainPID qubes-qrexec-agent)
sleep 5
for i in 0 1 2 3; do
  echo "$(date +%s) $(awk '/ctxt_switches/{s+=$2} END{print s}' /proc/$p/task/$p/status)"
  [ $i -lt 3 ] && sleep 60
done > /run/l3ctx.log
EOS
for v in e2e-l3-astock e2e-l3-a259; do
  qvm-run -q -u root --pass-io $v 'cat > /run/sampler.sh && systemd-run -q --unit=l3ctx sh /run/sampler.sh' < $L/sampler.sh
done
sleep 200
for v in e2e-l3-astock e2e-l3-a259; do
  echo "-- $v (epoch, cumulative main-thread ctxt switches)"; qvm-run -q -u root --pass-io $v 'cat /run/l3ctx.log' | awk 'NR>1{print "window " NR-1 ": " $2-prev " switches in " $1-pt " s"} {prev=$2; pt=$1}'
done
echo "== 200 sequential qvm-run calls each"
for v in e2e-l3-astock e2e-l3-a259; do
  s=$(date +%s.%N); fail=0
  for i in $(seq 200); do qvm-run -q --pass-io $v true >/dev/null 2>&1 || fail=$((fail+1)); done
  e=$(date +%s.%N); echo "$v: 200 calls, failures=$fail, $(awk -v a=$s -v b=$e "BEGIN{printf \"%.1f\", b-a}") s"
done
echo "== SIGTERM: systemctl restart qubes-qrexec-agent x3 (time inside qube)"
for v in e2e-l3-astock e2e-l3-a259; do
  for i in 1 2 3; do
    qvm-run -q -u root --pass-io $v 's=$(date +%s%N); systemctl restart qubes-qrexec-agent; e=$(date +%s%N); echo "restart $(( (e-s)/1000000 )) ms, active=$(systemctl is-active qubes-qrexec-agent)"' | sed "s/^/$v: /"
    sleep 2
  done
  qvm-run -q --pass-io $v 'echo agent answers after restarts' | sed "s/^/$v: /"
done
echo "== shutdown time"
for v in e2e-l3-astock e2e-l3-a259; do
  s=$(date +%s.%N); qvm-shutdown --wait $v; e=$(date +%s.%N); echo "$v shutdown $(awk -v a=$s -v b=$e "BEGIN{printf \"%.1f\", b-a}") s"
done
echo "== done $(date -u +%FT%TZ)"
```

</details>

<details><summary>Before and after: idle agent context switches (stock 4.3.15 qube vs this change)</summary>

```
== idle main-thread context switches per 60 s, sampled inside each qube by a detached sampler (no qrexec calls during the windows)
-- e2e-l3-astock (epoch, cumulative main-thread ctxt switches)
window 1: 60 switches in 60 s
window 2: 59 switches in 60 s
window 3: 62 switches in 60 s
-- e2e-l3-a259 (epoch, cumulative main-thread ctxt switches)
window 1: 0 switches in 60 s
window 2: 0 switches in 60 s
window 3: 0 switches in 60 s
```

</details>

<details><summary>Regression: 200 qvm-run calls, SIGTERM restarts, shutdown</summary>

```
== 200 sequential qvm-run calls each
e2e-l3-astock: 200 calls, failures=0, 74.4 s
e2e-l3-a259: 200 calls, failures=0, 77.8 s
== SIGTERM: systemctl restart qubes-qrexec-agent x3 (time inside qube)
e2e-l3-astock: restart 47 ms, active=active
e2e-l3-astock: restart 70 ms, active=active
e2e-l3-astock: restart 20 ms, active=active
e2e-l3-astock: agent answers after restarts
e2e-l3-a259: restart 65 ms, active=active
e2e-l3-a259: restart 36 ms, active=active
e2e-l3-a259: restart 20 ms, active=active
e2e-l3-a259: agent answers after restarts
== shutdown time
e2e-l3-astock shutdown 2.9 s
e2e-l3-a259 shutdown 3.2 s
== done 2026-12-12T09:57:30Z
```

</details>

<details><summary>Versions</summary>

```
== 2026-12-12T09:50:13Z host dom0 dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
-- e2e-l3-astock
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
6.18.64-1.qubes.fc41.x86_64
-- e2e-l3-a259
qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr259.x86_64
6.18.64-1.qubes.fc41.x86_64
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-core-qrexec#259 head 5bd4768654d828f09ce9b7fde9ecd246dce5ac76
check-run  success    codecov/patch  https://github.com/QubesOS/qubes-core-qrexec/runs/148867447653
check-run  success    codecov/project  https://github.com/QubesOS/qubes-core-qrexec/runs/148867439736
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    docs/readthedocs.org:qubes-core-qrexec  https://qubes-doc--259.org.readthedocs.build/projects/core-qrexec/en/259/
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-core-qrexec/-/pipelines/3178169481
```

</details>
