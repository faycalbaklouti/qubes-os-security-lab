<details><summary>Build: how the tested packages were made</summary>

```
# Packages built the way they ship: rpmbuild of rpm_spec/core-dom0.spec.in in a Fedora 41
# container (the dom0 release) that has the qubes-core-dom0 build dependencies.
# Check of the method: rebuilding tag v4.3.53 this way gives the same file digests as the signed
# qubes-core-dom0-4.3.53-1.fc41.noarch.rpm from yum.qubes-os.org (all files except .pyc and docs).
# main-branch package on a 4.3.2 dom0: qubes.xml round trip main -> 4.3.53 checked offline first (identical saves).
before: main e27c86b604addabc59b89ebac42cfe50f3fe2908 (PR merge base)
  qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm  sha256 8623ed01b110203539b56da20956fabe7846731a2933a2593d9c71294c7c23b3
after:  PR head 5ba01b24ab92f134361ab7dab3862e8048f7c83d
  qubes-core-dom0-4.4.1-1.l1pr1007.fc41.noarch.rpm  sha256 c1045dcf0bb47c17bd8e9b1bcb84a6a89278afa049ee1b711304e1e154d9e022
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
[13:36:14] === core-admin#1007 run; lock held by pid 1224484
[13:36:14] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 
[13:36:14] stock qubes-core-dom0 file hashes (selected):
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

<details><summary>Before run: qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm</summary>

```
[13:36:14] ##### ARM before: pkgs/rpms/l1e27c86b6/qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
[13:36:14] installing qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[13:36:19] now: qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch; qubesd=active qmemman=active
7233f707890a24f4c8817fc7631e60ea1b14790e9a70b45203883854bed9aa5f /usr/lib/python3.13/site-packages/qubes/api/admin.py
59d070d6e06b887c1585e3f9aa8fb514d1696b24e3ede422f2a6db38ebe517ef /usr/lib/python3.13/site-packages/qubes/ext/admin.py
1462ef58e7056a8152a2870041f5fc0c40d2268cd88397efb52e29962baef94a /usr/lib/python3.13/site-packages/qubes/ext/audio.py
16becaf73f4c7e42ded30e32bf082c49aa8b8f4805e9adfb6fa2cc09f12598bf /usr/lib/python3.13/site-packages/qubes/ext/gui.py
0ecaffe71a3720ae87619bd20146a100c8497b22740783da0b78a57ed3ce6411 /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
404d7f77a6586c0f3a621c0ee460a3c4b3a4957423e29bcc5038e8f4aead1e22 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
cbb37854df3913a1b0f29581e94e92464e193fafbb8160d98133ed1cd3cbaacc /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
ee7d4d9554b9e9a4b49b00ae9d04e982b3c930c70ac21382339c5ba0cc3e12d7 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
d7ac6ddb9db677db129980f0003f18e307561aed6df0e2d7a1aabf962e2b9c81 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
fc870b8567198c5b23341660b9ec6a08bf92367577490c7460ea328a22401b49 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
322ab39445196b40e2ddf02b19d11f266353099f059921996cdbc9f65e8e5c58 /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
5bbf91ac57d2353054d88032d9b22a64f45d944d45c439a82b27c2f1985aa138 /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
[13:36:19] [before] qubes.tarwriter: 404d7f77a6586c0f3a621c0ee460a3c4b3a4957423e29bcc5038e8f4aead1e22  /usr/lib/python3.13/site-packages/qubes/tarwriter.py
[13:36:21] [before] tarwriter /dev/qubes_dom0/vm-e2e-l1-a-private run 1: header 1536 bytes (name x/img, realsize 2147483648); after-header sha256 681bba3e036cf5a2b341a1941616aa56a7c0c6da1305ac59c0082734bc4221d1; stream 220632576 bytes; tarwriter 1.55 s wall, 0.67 s user
[13:36:22] [before] tarwriter /dev/qubes_dom0/vm-e2e-l1-a-private run 2: header 1536 bytes (name x/img, realsize 2147483648); after-header sha256 681bba3e036cf5a2b341a1941616aa56a7c0c6da1305ac59c0082734bc4221d1; stream 220632576 bytes; tarwriter 1.52 s wall, 0.67 s user
[13:36:39] [before] tarwriter /dev/qubes_dom0/vm-e2e-l1-ntpl-root-1797071926-back run 1: header 1536 bytes (name x/img, realsize 21474836480); after-header sha256 7474043c130ea536d85b9156cfdcf175e760485515ef6c7750d1175481ed55b4; stream 6086436864 bytes; tarwriter 16.16 s wall, 6.02 s user
[13:36:55] [before] tarwriter /dev/qubes_dom0/vm-e2e-l1-ntpl-root-1797071926-back run 2: header 1536 bytes (name x/img, realsize 21474836480); after-header sha256 7474043c130ea536d85b9156cfdcf175e760485515ef6c7750d1175481ed55b4; stream 6086436864 bytes; tarwriter 16.33 s wall, 6.05 s user
[13:36:55] [before] qvm-backup e2e-l1-a (default compression, encrypted)


[13:37:07] [before] qvm-backup rc done in 11.6071 s: 175411200 /var/tmp/e2e-l1-1007/bk-before/qubes-2026-12-12T133658

qubesadmin.backup: -> Done.
[13:37:16] [before] verify-only rc=0
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[13:37:36] [before] restore rc=0
[13:37:36] [before] restored as: e2e-l1-a-1
[13:37:40] [before] private volume sha256: original cb37b49e0d011943a790b02d52e2b919885c5d64bcd2e064ec2baf33f51302d3 restored cb37b49e0d011943a790b02d52e2b919885c5d64bcd2e064ec2baf33f51302d3 IDENTICAL
[13:37:49] [before] restored qube files: 541e4b27e93af277 0ce111bc3149d5cf 6ed5e85372e48880 
[13:37:52] [before] (files written into e2e-l1-a before the runs: blob-mixed 541e4b27e93af277, blob-random 0ce111bc3149d5cf, blob-zero 6ed5e85372e48880; e2e-l1-a is not started during the runs)
[13:37:56] [before] cleanup: qvm-check: e2e-l1-a-1: non-existent!
[13:37:56] ##### ARM before done
```

</details>

<details><summary>After run: qubes-core-dom0-4.4.1-1.l1pr1007.fc41.noarch.rpm</summary>

```
[13:37:56] ##### ARM after: pkgs/rpms/l1pr1007/qubes-core-dom0-4.4.1-1.l1pr1007.fc41.noarch.rpm
[13:37:56] installing qubes-core-dom0-4.4.1-1.l1pr1007.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1pr1007.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1e27c86b6.fc4########################################
[13:38:01] now: qubes-core-dom0-4.4.1-1.l1pr1007.fc41.noarch; qubesd=active qmemman=active
7233f707890a24f4c8817fc7631e60ea1b14790e9a70b45203883854bed9aa5f /usr/lib/python3.13/site-packages/qubes/api/admin.py
59d070d6e06b887c1585e3f9aa8fb514d1696b24e3ede422f2a6db38ebe517ef /usr/lib/python3.13/site-packages/qubes/ext/admin.py
1462ef58e7056a8152a2870041f5fc0c40d2268cd88397efb52e29962baef94a /usr/lib/python3.13/site-packages/qubes/ext/audio.py
16becaf73f4c7e42ded30e32bf082c49aa8b8f4805e9adfb6fa2cc09f12598bf /usr/lib/python3.13/site-packages/qubes/ext/gui.py
0ecaffe71a3720ae87619bd20146a100c8497b22740783da0b78a57ed3ce6411 /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
6d653d80ece04d767a83db33e29c9ecc736517c3ac7416b524ad1b0c2a24f780 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
d0884d2f0d7b3c709fbd0142630e9cd493bb4b1f2e2064eb94938272d918906a /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
ee7d4d9554b9e9a4b49b00ae9d04e982b3c930c70ac21382339c5ba0cc3e12d7 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
d7ac6ddb9db677db129980f0003f18e307561aed6df0e2d7a1aabf962e2b9c81 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
fc870b8567198c5b23341660b9ec6a08bf92367577490c7460ea328a22401b49 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
322ab39445196b40e2ddf02b19d11f266353099f059921996cdbc9f65e8e5c58 /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
5bbf91ac57d2353054d88032d9b22a64f45d944d45c439a82b27c2f1985aa138 /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
[13:38:01] [after] qubes.tarwriter: 6d653d80ece04d767a83db33e29c9ecc736517c3ac7416b524ad1b0c2a24f780  /usr/lib/python3.13/site-packages/qubes/tarwriter.py
[13:38:02] [after] tarwriter /dev/qubes_dom0/vm-e2e-l1-a-private run 1: header 1536 bytes (name x/img, realsize 2147483648); after-header sha256 681bba3e036cf5a2b341a1941616aa56a7c0c6da1305ac59c0082734bc4221d1; stream 220632576 bytes; tarwriter 1.16 s wall, 0.26 s user
[13:38:04] [after] tarwriter /dev/qubes_dom0/vm-e2e-l1-a-private run 2: header 1536 bytes (name x/img, realsize 2147483648); after-header sha256 681bba3e036cf5a2b341a1941616aa56a7c0c6da1305ac59c0082734bc4221d1; stream 220632576 bytes; tarwriter 1.21 s wall, 0.28 s user
[13:38:17] [after] tarwriter /dev/qubes_dom0/vm-e2e-l1-ntpl-root-1797071926-back run 1: header 1536 bytes (name x/img, realsize 21474836480); after-header sha256 7474043c130ea536d85b9156cfdcf175e760485515ef6c7750d1175481ed55b4; stream 6086436864 bytes; tarwriter 13.09 s wall, 2.93 s user
[13:38:30] [after] tarwriter /dev/qubes_dom0/vm-e2e-l1-ntpl-root-1797071926-back run 2: header 1536 bytes (name x/img, realsize 21474836480); after-header sha256 7474043c130ea536d85b9156cfdcf175e760485515ef6c7750d1175481ed55b4; stream 6086436864 bytes; tarwriter 13.15 s wall, 2.87 s user
[13:38:30] [after] qvm-backup e2e-l1-a (default compression, encrypted)


[13:38:41] [after] qvm-backup rc done in 11.2218 s: 175411200 /var/tmp/e2e-l1-1007/bk-after/qubes-2026-12-12T133833

qubesadmin.backup: -> Done.
[13:38:50] [after] verify-only rc=0
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[13:39:11] [after] restore rc=0
[13:39:11] [after] restored as: e2e-l1-a-1
[13:39:15] [after] private volume sha256: original cb37b49e0d011943a790b02d52e2b919885c5d64bcd2e064ec2baf33f51302d3 restored cb37b49e0d011943a790b02d52e2b919885c5d64bcd2e064ec2baf33f51302d3 IDENTICAL
[13:39:24] [after] restored qube files: 541e4b27e93af277 0ce111bc3149d5cf 6ed5e85372e48880 
[13:39:28] [after] (files written into e2e-l1-a before the runs: blob-mixed 541e4b27e93af277, blob-random 0ce111bc3149d5cf, blob-zero 6ed5e85372e48880; e2e-l1-a is not started during the runs)
[13:39:33] [after] cleanup: qvm-check: e2e-l1-a-1: non-existent!
[13:39:33] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[13:39:33] --- restore (trap)
[13:39:33] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1pr1007.fc41 ########################################
[13:39:39] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
[13:39:40] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
[13:39:40] restored: qubes-core-dom0-4.3.53-1.fc41.noarch qubesd=active qmemman=active
[13:39:40] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

