<details><summary>Build: how the tested packages were made</summary>

```
# Packages built the way they ship: rpmbuild of rpm_spec/core-dom0.spec.in in a Fedora 41
# container (the dom0 release) that has the qubes-core-dom0 build dependencies.
# Check of the method: rebuilding tag v4.3.53 this way gives the same file digests as the signed
# qubes-core-dom0-4.3.53-1.fc41.noarch.rpm from yum.qubes-os.org (all files except .pyc and docs).
# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves).
before: main d6f47cb426bfe65aff8cc444d37cde7e147d5c3d (PR merge base)
  qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm  sha256 5259699fa245face3a98fab56293ab6a3e8e12e87cc2e8d0c3bc5dcc01c3ee5e
after:  PR head a25d39c9fa886a070e5593074d79a9a38c4cb2cf
  qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch.rpm  sha256 b95880faae7b402feb4483d0c906b3c7e9cebf1c2973d29f2b02f92d53611bf9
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
[09:27:06] === core-admin#1010 run; lock held by pid 434516
[09:27:06] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 
[09:27:06] stock qubes-core-dom0 file hashes (selected):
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
[09:27:06] ##### ARM before: pkgs/rpms/l1d6f47cb4/qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
[09:27:06] installing qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[09:27:10] now: qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch; qubesd=active qmemman=active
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
[09:27:10] policy file /etc/qubes/policy.d/30-e2e-l1.policy: admin.vm.Create.AppVM * e2e-l1-mgmt dom0 allow target=dom0
[09:27:10] [before] e2e-l1-mgmt tag-created-vm-with = 'e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake'
[09:27:12] [before] e2e-l1-mgmt: admin.vm.Create.AppVM+fedora-44-xfce name=e2e-l1-child => rc=0 out=0| err=
[09:27:12] [before] qvm-tags e2e-l1-child: audiovm-dom0 audiovm-e2e-l1-fake created-by-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 guivm-e2e-l1-fake relayvm-e2e-l1-fake 
[09:27:12] [before] qubesd journal:
INFO vm.AppVM.e2e-l1-child[434882]: Creating directory: /var/lib/qubes/appvms/e2e-l1-child
INFO appmenus[434882]: Updating appmenus for 'e2e-l1-child' in 'dom0'
INFO appmenus[434882]: Updating appmenus for 'e2e-l1-child' in 'dom0'
[09:27:14] [before] removed e2e-l1-child: qvm-check: e2e-l1-child: non-existent!
[09:27:14] [before] regression: dom0 creates a qube while dom0 has tag-created-vm-with set
[09:27:14] dom0 tag-created-vm-with before: ''
[09:27:15] [before] qvm-tags e2e-l1-child2 (created by dom0): audiovm-dom0 created-by-dom0 e2e-l1-normal guivm-dom0 relayvm-e2e-l1-fake 
[09:27:18] dom0 tag-created-vm-with after: ''
[09:27:18] policy file removed: ls: cannot access '/etc/qubes/policy.d/30-e2e-l1.policy': No such file or directory
[09:27:18] ##### ARM before done
```

</details>

<details><summary>After run: qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch.rpm</summary>

```
[09:27:18] ##### ARM after: pkgs/rpms/l1pr1010/qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch.rpm
[09:27:18] installing qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1pr1010.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
[09:27:22] now: qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch; qubesd=active qmemman=active
c89eefce7fb2c8b17b323a43a5418d63e96c41fbc88352b3d7237c200b4d1774 /usr/lib/python3.13/site-packages/qubes/api/admin.py
64f763284dcac54934937ca2090593ed967064f7c1b88b31509630722e771afc /usr/lib/python3.13/site-packages/qubes/ext/admin.py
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
[09:27:22] policy file /etc/qubes/policy.d/30-e2e-l1.policy: admin.vm.Create.AppVM * e2e-l1-mgmt dom0 allow target=dom0
[09:27:22] [after] e2e-l1-mgmt tag-created-vm-with = 'e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake'
[09:27:23] [after] e2e-l1-mgmt: admin.vm.Create.AppVM+fedora-44-xfce name=e2e-l1-child => rc=0 out=0| err=
[09:27:24] [after] qvm-tags e2e-l1-child: audiovm-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 
[09:27:24] [after] qubesd journal:
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'created-by-dom0' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'guivm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'audiovm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'relayvm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
INFO vm.AppVM.e2e-l1-child[436553]: Creating directory: /var/lib/qubes/appvms/e2e-l1-child
INFO appmenus[436553]: Updating appmenus for 'e2e-l1-child' in 'dom0'
INFO appmenus[436553]: Updating appmenus for 'e2e-l1-child' in 'dom0'
[09:27:26] [after] removed e2e-l1-child: qvm-check: e2e-l1-child: non-existent!
[09:27:26] [after] regression: dom0 creates a qube while dom0 has tag-created-vm-with set
[09:27:26] dom0 tag-created-vm-with before: ''
[09:27:27] [after] qvm-tags e2e-l1-child2 (created by dom0): audiovm-dom0 created-by-dom0 e2e-l1-normal guivm-dom0 relayvm-e2e-l1-fake 
[09:27:30] dom0 tag-created-vm-with after: ''
[09:27:30] policy file removed: ls: cannot access '/etc/qubes/policy.d/30-e2e-l1.policy': No such file or directory
[09:27:30] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[09:27:30] --- restore (trap)
[09:27:30] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1pr1010.fc41 ########################################
[09:27:35] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
[09:27:35] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
[09:27:35] restored: qubes-core-dom0-4.3.53-1.fc41.noarch qubesd=active qmemman=active
[09:27:35] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

