<details><summary>Build: how the tested packages were made</summary>

```
# Packages built the way they ship: rpmbuild of rpm_spec/core-dom0.spec.in in a Fedora 41
# container (the dom0 release) that has the qubes-core-dom0 build dependencies.
# Check of the method: rebuilding tag v4.3.53 this way gives the same file digests as the signed
# qubes-core-dom0-4.3.53-1.fc41.noarch.rpm from yum.qubes-os.org (all files except .pyc and docs).
# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves).
before: main e27c86b604addabc59b89ebac42cfe50f3fe2908 (PR merge base)
  qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm  sha256 8623ed01b110203539b56da20956fabe7846731a2933a2593d9c71294c7c23b3
after:  PR head 8b194aea68299f6d2bf55f207056e5f8ec62d998 (old head 221dc04d: qubes-core-dom0-4.4.1-1.l1old1006, sha256 60ce7665c583c1a80a74a6de0e4fbc8eab33e67a2fa7ef58e8201684db14a63d)
  qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm  sha256 fd56fb06000dbe8a8fc9aaaa9f5f5bf896a23eccc332d2cc662f7dab73652c10
restore: qubes-core-dom0-4.3.53-1.fc41.noarch.rpm (signed, yum.qubes-os.org r4.3 current)  sha256 a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6

# install step used in dom0 for each arm (inside the test host's lock):
rpm -Uvh --oldpackage --replacepkgs <rpm>; systemctl restart qubesd
# restore step: the same with the signed stock RPM, then rpm -V qubes-core-dom0

$ cat build-core-dom0.sh
#!/bin/bash
# usage: build-core-dom0.sh <git-ref> <tag>   -> rpms/<tag>/qubes-core-dom0-*.rpm
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/build
REF=$1; TAG=$2
cd $L/qubes-core-admin
VER=$(git show $REF:version)
W=$L/work/$TAG; rm -rf $W; mkdir -p $W/SOURCES $W/SPECS $L/rpms/$TAG
git archive --prefix=qubes-core-dom0-$VER/ -o $W/SOURCES/qubes-core-dom0-$VER.tar.gz $REF
git show $REF:rpm_spec/core-dom0.spec.in | sed -e "s/@VERSION@/$VER/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t1.$TAG%{dist}/" -e "s/@CHANGELOG@//" > $W/SPECS/core-dom0.spec
echo "$REF $(git rev-parse $REF)" > $L/rpms/$TAG/SOURCE_COMMIT
podman run --rm -v $W:/root/rpmbuild:Z localhost/lending-r9-offhost-build-builddeps-core-dom0 \
  rpmbuild -bb -D "dist .fc41" /root/rpmbuild/SPECS/core-dom0.spec > $L/rpms/$TAG/build.log 2>&1 || { tail -30 $L/rpms/$TAG/build.log; exit 1; }
cp $W/RPMS/noarch/*.rpm $L/rpms/$TAG/
rm -rf $W
ls $L/rpms/$TAG
```

</details>

<details><summary>Setup: versions and stock file hashes</summary>

```
[13:56:01] === core-admin#1006 run; lock held by pid 1248717
[13:56:01] boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Base run: qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm</summary>

```
[13:56:01] ##### ARM base: pkgs/rpms/l1e27c86b6/qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
[13:56:01] installing qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[13:56:06] now: qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch; qubesd=active qmemman=active
[13:56:08] qmemman: active pid 1249069; systemstate.py 0ecaffe71a3720ae qmemmand.py fc870b8567198c5b
[13:56:38] running qubes: 13; xen free 297 MiB
[13:56:39] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[13:56:39] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:01:09] [base] core window: window 240 s: memory/target writes=21119 balances(bursts of writes)=1902 domains written=12
[14:01:09] [base] qmemman journal lines in window: 235; tracebacks: 0; 'too small' errors: 233
[14:01:09] [base] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1521 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 0.32 s; target now 3984 MiB
[14:01:27] [base] m4 after raise: holding 1856 MiB MemTotal 3909 MiB pswpout 80117 
[14:01:38] ##### ARM base done
```

</details>

<details><summary>New run: qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm</summary>

```
[14:01:38] ##### ARM new: pkgs/rpms/l1pr1006/qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm
[14:01:38] installing qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1pr1006.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
[14:01:43] now: qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch; qubesd=active qmemman=active
[14:01:45] qmemman: active pid 1251800; systemstate.py 96b85d0166a05b0b qmemmand.py 887b9c8f59649f08
[14:02:15] running qubes: 13; xen free 929 MiB
[14:02:16] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[14:02:16] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:06:46] [new] core window: window 240 s: memory/target writes=581 balances(bursts of writes)=85 domains written=17
[14:06:46] [new] qmemman journal lines in window: 10; tracebacks: 0; 'too small' errors: 10
[14:06:46] [new] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1527 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.13 s; hotplug-max raised at 0.13 s; target above old maxmem at 2.49 s; target now 3984 MiB
[14:07:06] [new] m4 after raise: holding 1856 MiB MemTotal 3924 MiB pswpout 88715 
[14:07:13] ##### ARM new done
```

</details>

<details><summary>Base run: qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm</summary>

```
[14:07:13] ##### ARM base: pkgs/rpms/l1e27c86b6/qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
[14:07:13] installing qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1pr1006.fc41 ########################################
[14:07:18] now: qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch; qubesd=active qmemman=active
[14:07:21] qmemman: active pid 1259667; systemstate.py 0ecaffe71a3720ae qmemmand.py fc870b8567198c5b
[14:07:51] running qubes: 13; xen free 961 MiB
[14:07:52] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[14:07:52] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:12:22] [base] core window: window 240 s: memory/target writes=20243 balances(bursts of writes)=1803 domains written=12
[14:12:22] [base] qmemman journal lines in window: 269; tracebacks: 0; 'too small' errors: 269
[14:12:22] [base] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1536 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 0.39 s; target now 3984 MiB
[14:12:40] [base] m4 after raise: holding 1856 MiB MemTotal 3924 MiB pswpout 83574 
[14:12:50] ##### ARM base done
```

</details>

<details><summary>New run: qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm</summary>

```
[14:12:50] ##### ARM new: pkgs/rpms/l1pr1006/qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm
[14:12:50] installing qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1pr1006.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
[14:12:55] now: qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch; qubesd=active qmemman=active
[14:12:57] qmemman: active pid 1262152; systemstate.py 96b85d0166a05b0b qmemmand.py 887b9c8f59649f08
[14:13:28] running qubes: 13; xen free 949 MiB
[14:13:29] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[14:13:29] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:17:59] [new] core window: window 240 s: memory/target writes=168 balances(bursts of writes)=22 domains written=12
[14:17:59] [new] qmemman journal lines in window: 1; tracebacks: 0; 'too small' errors: 1
[14:17:59] [new] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1540 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 2.28 s; target now 3984 MiB
[14:18:19] [new] m4 after raise: holding 1856 MiB MemTotal 3924 MiB pswpout 101448 
[14:18:28] ##### ARM new done
```

</details>

<details><summary>Old run: qubes-core-dom0-4.4.1-1.l1old1006.fc41.noarch.rpm</summary>

```
[14:18:28] ##### ARM old: pkgs/rpms/l1old1006/qubes-core-dom0-4.4.1-1.l1old1006.fc41.noarch.rpm
[14:18:28] installing qubes-core-dom0-4.4.1-1.l1old1006.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1old1006.fc41########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1pr1006.fc41 ########################################
[14:18:33] now: qubes-core-dom0-4.4.1-1.l1old1006.fc41.noarch; qubesd=active qmemman=active
[14:18:35] qmemman: active pid 1264881; systemstate.py 5cb79bdfb838788d qmemmand.py 887b9c8f59649f08
[14:19:05] running qubes: 13; xen free 929 MiB
[14:19:06] churn processes: e2e-l1-m1=1 e2e-l1-m2=1 e2e-l1-m3=1 
[14:19:06] churn running in m1-m3 (+-85 MiB each second); warm-up 30 s
[14:19:36] [old] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs
      e2e-l1-m4 xid=1546 maxmem 2000 -> 4000; before: target=1984 MiB hotplug-max=2000 MiB
      qvm-prefs returned after 0.14 s; hotplug-max raised at 0.14 s; target above old maxmem at 1.64 s; target now 3984 MiB
[14:19:55] [old] m4 after raise: holding 1856 MiB MemTotal 3924 MiB pswpout 77457 
[14:20:05] ##### ARM old done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[14:20:05] --- restore (trap)
[14:20:06] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1old1006.fc41########################################
[14:20:12] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
[14:20:12] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
[14:20:12] restored: qubes-core-dom0-4.3.53-1.fc41.noarch qubesd=active qmemman=active
[14:20:13] qmemman restarted: active, systemstate.py 2694ab8b837045a0
[14:20:13] boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da; KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

