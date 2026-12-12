<details><summary>Build: how the tested packages were made</summary>

```
# Packages built the way they ship: rpmbuild of rpm_spec/core-dom0.spec.in in a Fedora 41
# container (the dom0 release) that has the qubes-core-dom0 build dependencies.
# Check of the method: rebuilding tag v4.3.53 this way gives the same file digests as the signed
# qubes-core-dom0-4.3.53-1.fc41.noarch.rpm from yum.qubes-os.org (all files except .pyc and docs).
# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves).
before: main d6f47cb426bfe65aff8cc444d37cde7e147d5c3d (PR merge base)
  qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm  sha256 5259699fa245face3a98fab56293ab6a3e8e12e87cc2e8d0c3bc5dcc01c3ee5e
after:  PR head fc22566c79dda2d4b018a840ba1472f38733bf3f
  qubes-core-dom0-4.4.1-1.l1pr1017.fc41.noarch.rpm  sha256 fa1c8f6cbe47c8a66c374e4346e70b68e13f087899f7f79d09ce0619eba6042d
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
[09:21:37] === core-admin#1017 run; lock held by pid 424080
[09:21:37] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 
[09:21:37] stock qubes-core-dom0 file hashes (selected):
3796312647b8c48af55c6224f731f3dcb5a1967aa66755d010b7a65de9bc9991 /usr/lib/python3.13/site-packages/qubes/api/admin.py
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6 /usr/lib/python3.13/site-packages/qubes/ext/admin.py
e9a1b8970eb0a5bc7db42653f41a345d5e52d6f896cf18143e9b86b207524a82 /usr/lib/python3.13/site-packages/qubes/ext/audio.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315 /usr/lib/python3.13/site-packages/qubes/ext/gui.py
2694ab8b837045a038716bbc3dca8ce84f60a12da1cb95104fecd6f153417d2e /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
d47c52aad5dfdbaab8af66a34d95689f7d9f3d94248464e79e6313b05e59fd62 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
551cd902765ec8ed1a5ab4f63440059190813798c4aae6581dcf78c82eb03452 /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
5d7c84ade3e400baac1966f6695016a14e76bf340bb303acbb68185db0cb9d61 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
b82465d200eecee84fc074f62ffac7cf039403c375c7f07ef6f4e324a01344e8 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
40f62ce8487919270a17f9fb61186e5a146ee2b67332cb2600fc57d0aaf32111 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
fc6901932d999c3d5e36c227a0cb8e74a316ba3550a272884ea587d393248bda /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
```

</details>

<details><summary>Before run: qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm</summary>

```
[09:21:37] ##### ARM before: pkgs/rpms/l1d6f47cb4/qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
[09:21:37] installing qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[09:21:42] now: qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch; qubesd=active qmemman=active
c89eefce7fb2c8b17b323a43a5418d63e96c41fbc88352b3d7237c200b4d1774 /usr/lib/python3.13/site-packages/qubes/api/admin.py
59d070d6e06b887c1585e3f9aa8fb514d1696b24e3ede422f2a6db38ebe517ef /usr/lib/python3.13/site-packages/qubes/ext/admin.py
1462ef58e7056a8152a2870041f5fc0c40d2268cd88397efb52e29962baef94a /usr/lib/python3.13/site-packages/qubes/ext/audio.py
16becaf73f4c7e42ded30e32bf082c49aa8b8f4805e9adfb6fa2cc09f12598bf /usr/lib/python3.13/site-packages/qubes/ext/gui.py
0ecaffe71a3720ae87619bd20146a100c8497b22740783da0b78a57ed3ce6411 /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
404d7f77a6586c0f3a621c0ee460a3c4b3a4957423e29bcc5038e8f4aead1e22 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
cbb37854df3913a1b0f29581e94e92464e193fafbb8160d98133ed1cd3cbaacc /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
ee7d4d9554b9e9a4b49b00ae9d04e982b3c930c70ac21382339c5ba0cc3e12d7 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
bb69e732a4b4f12f7e5867aae5eb2a732d50cfb4016c2745ddbd40852cb610f0 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
fc870b8567198c5b23341660b9ec6a08bf92367577490c7460ea328a22401b49 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
322ab39445196b40e2ddf02b19d11f266353099f059921996cdbc9f65e8e5c58 /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
992401a17c7bb3de8e88e958744e77b24ef91d69df1d1608bc507574dfc09944 /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
[09:21:42] policy file /etc/qubes/policy.d/30-e2e-l1.policy: admin.vm.feature.CheckWithTemplate * e2e-l1-mgmt e2e-l1-a allow target=dom0
[09:21:44] [before] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat => rc=0 out=0|on-vm err=
[09:21:44] [before] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+deferred => rc=0 out=0|on-vm err=
[09:21:44] [before] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+bogus => rc=0 out=0|on-vm err=
[09:21:44] [before] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+deferred+x => rc=0 out=0|on-vm err=
[09:21:45] [before] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+ => rc=0 out=0|on-vm err=
[09:21:45] [before] qubesd journal for these calls:
[09:21:45] [before] regression: dom0 qvm-features e2e-l1-a e2e-l1-feat => on-vm; qvm-ls ok: 26 qubes
[09:21:45] [before] regression: start/stop e2e-l1-a
hello-from-e2e-l1-a
[09:21:55] state: Halted
[09:21:55] policy file removed: ls: cannot access '/etc/qubes/policy.d/30-e2e-l1.policy': No such file or directory
[09:21:55] ##### ARM before done
```

</details>

<details><summary>After run: qubes-core-dom0-4.4.1-1.l1pr1017.fc41.noarch.rpm</summary>

```
[09:21:55] ##### ARM after: pkgs/rpms/l1pr1017/qubes-core-dom0-4.4.1-1.l1pr1017.fc41.noarch.rpm
[09:21:55] installing qubes-core-dom0-4.4.1-1.l1pr1017.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1pr1017.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
[09:22:00] now: qubes-core-dom0-4.4.1-1.l1pr1017.fc41.noarch; qubesd=active qmemman=active
f960bdf5069d509e0027ac0cebaf603e2d93265e364187f9aca5dd5c3d278623 /usr/lib/python3.13/site-packages/qubes/api/admin.py
59d070d6e06b887c1585e3f9aa8fb514d1696b24e3ede422f2a6db38ebe517ef /usr/lib/python3.13/site-packages/qubes/ext/admin.py
1462ef58e7056a8152a2870041f5fc0c40d2268cd88397efb52e29962baef94a /usr/lib/python3.13/site-packages/qubes/ext/audio.py
16becaf73f4c7e42ded30e32bf082c49aa8b8f4805e9adfb6fa2cc09f12598bf /usr/lib/python3.13/site-packages/qubes/ext/gui.py
0ecaffe71a3720ae87619bd20146a100c8497b22740783da0b78a57ed3ce6411 /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
404d7f77a6586c0f3a621c0ee460a3c4b3a4957423e29bcc5038e8f4aead1e22 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
cbb37854df3913a1b0f29581e94e92464e193fafbb8160d98133ed1cd3cbaacc /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
ee7d4d9554b9e9a4b49b00ae9d04e982b3c930c70ac21382339c5ba0cc3e12d7 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
bb69e732a4b4f12f7e5867aae5eb2a732d50cfb4016c2745ddbd40852cb610f0 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
fc870b8567198c5b23341660b9ec6a08bf92367577490c7460ea328a22401b49 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
322ab39445196b40e2ddf02b19d11f266353099f059921996cdbc9f65e8e5c58 /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
992401a17c7bb3de8e88e958744e77b24ef91d69df1d1608bc507574dfc09944 /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
[09:22:00] policy file /etc/qubes/policy.d/30-e2e-l1.policy: admin.vm.feature.CheckWithTemplate * e2e-l1-mgmt e2e-l1-a allow target=dom0
[09:22:02] [after] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat => rc=0 out=0|on-vm err=
[09:22:02] [after] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+deferred => rc=0 out=0|on-vm err=
[09:22:03] [after] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+bogus => rc=0 out=2|ProtocolError||Invalid feature option| err=
[09:22:03] [after] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+deferred+x => rc=0 out=2|ProtocolError||Invalid feature option| err=
[09:22:03] [after] e2e-l1-mgmt -> e2e-l1-a admin.vm.feature.CheckWithTemplate+e2e-l1-feat+ => rc=0 out=2|ProtocolError||Invalid feature option| err=
[09:22:03] [after] qubesd journal for these calls:
WARNING app[425182]: failed call b'admin.vm.feature.CheckWithTemplate'+b'e2e-l1-feat+deferred+x' (b'e2e-l1-mgmt' → b'e2e-l1-a') with payload of 0 bytes due to ProtocolError('Invalid feature option')
  File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 1449, in vm_feature_checkwithtemplate
    raise qubes.exc.ProtocolError("Invalid feature option")
qubes.exc.ProtocolError: Invalid feature option
WARNING app[425182]: failed call b'admin.vm.feature.CheckWithTemplate'+b'e2e-l1-feat+' (b'e2e-l1-mgmt' → b'e2e-l1-a') with payload of 0 bytes due to ProtocolError('Invalid feature option')
  File "/usr/lib/python3.13/site-packages/qubes/api/admin.py", line 1449, in vm_feature_checkwithtemplate
    raise qubes.exc.ProtocolError("Invalid feature option")
qubes.exc.ProtocolError: Invalid feature option
[09:22:03] [after] regression: dom0 qvm-features e2e-l1-a e2e-l1-feat => on-vm; qvm-ls ok: 26 qubes
[09:22:03] [after] regression: start/stop e2e-l1-a
hello-from-e2e-l1-a
[09:22:13] state: Halted
[09:22:13] policy file removed: ls: cannot access '/etc/qubes/policy.d/30-e2e-l1.policy': No such file or directory
[09:22:13] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[09:22:13] --- restore (trap)
[09:22:13] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1pr1017.fc41 ########################################
[09:22:19] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
[09:22:19] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
[09:22:19] restored: qubes-core-dom0-4.3.53-1.fc41.noarch qubesd=active qmemman=active
[09:22:19] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

