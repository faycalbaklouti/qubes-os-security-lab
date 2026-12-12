<details><summary>Build: how the tested packages were made</summary>

```
# Packages built the way they ship: rpmbuild of rpm_spec/core-dom0.spec.in in a Fedora 41
# container (the dom0 release) that has the qubes-core-dom0 build dependencies.
# Check of the method: rebuilding tag v4.3.53 this way gives the same file digests as the signed
# qubes-core-dom0-4.3.53-1.fc41.noarch.rpm from yum.qubes-os.org (all files except .pyc and docs).
# release4.3-based PR: built directly from the PR branch; stock = the signed 4.3.53 package.
before: signed qubes-core-dom0-4.3.53-1.fc41 (stock)
  qubes-core-dom0-4.3.53-1.fc41.noarch.rpm  sha256 a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6
after:  PR heads d247461289972cf23bca90ef45eabba0ba09e836 (original) and 5e6c1d25 (current; same tree 8f47b737 as the local build fix1005)
  qubes-core-dom0-4.3.53-1.l1pr1005.fc41 / qubes-core-dom0-4.3.53-1.l1fix1005.fc41  sha256 8f4f97eb883d6ccfcf4779d3b20335fa5fcaa19986dab48b70919a2e3ff1edaf / see SOURCE_COMMIT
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

<details><summary>Setup: versions and stock file hashes (run-1005-origHEAD-d2474612.log)</summary>

```
[10:27:44] === core-admin#1005 run; lock held by pid 681273
[10:27:44] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 
[10:27:44] stock qubes-core-dom0 file hashes (selected):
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

<details><summary>Before run: qubes-core-dom0-4.3.53-1.fc41.noarch.rpm (run-1005-origHEAD-d2474612.log)</summary>

```
[10:27:44] ##### ARM before: pkgs/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
[10:27:44] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[10:36:13] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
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
[10:36:16] [before] e2e-l1-dvmf memory=40000 MiB (host has 32658 MiB): every start must fail
[10:36:16] [before] DispVMs of e2e-l1-dvmf before: []
[10:36:16] [before] case 1: qvm-run --dispvm=e2e-l1-dvmf (unnamed disposable)
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp769'
[10:36:17] [before] qvm-run rc=1
[10:36:20] [before] DispVMs of e2e-l1-dvmf after failed start: [disp769|DispVM|Halted|e2e-l1-dvmf ]
[10:36:20] [before] case 2: named disposable e2e-l1-ndispf, qvm-start
Error: Not enough memory to start domain 'e2e-l1-ndispf'
[10:36:22] [before] qvm-start rc=1
[10:36:24] [before] after failed start: e2e-l1-ndispf|DispVM|Halted
[10:36:24] [before] case 3 (regression): normal unnamed disposable from e2e-l1-dvm
ran-in-disp6950
[10:36:42] [before] DispVMs of e2e-l1-dvm left: []
[10:36:42] [before] case 4 (regression): named disposable from e2e-l1-dvm starts, stops, stays
[10:36:57] [before] e2e-l1-ndisp|DispVM|Halted
[10:36:57] [before] cleanup
  removed disp769
  removed e2e-l1-ndispf
  removed e2e-l1-ndisp
[10:37:06] ##### ARM before done
```

</details>

<details><summary>After run: qubes-core-dom0-4.3.53-1.l1pr1005.fc41.noarch.rpm (run-1005-origHEAD-d2474612.log)</summary>

```
[10:37:06] ##### ARM after: pkgs/rpms/l1pr1005/qubes-core-dom0-4.3.53-1.l1pr1005.fc41.noarch.rpm
[10:37:06] installing qubes-core-dom0-4.3.53-1.l1pr1005.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.l1pr1005.fc41########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[10:37:18] now: qubes-core-dom0-4.3.53-1.l1pr1005.fc41.noarch; qubesd=active qmemman=active
af6cd7723a1842d30a8fb86a4fb0c78e5b1da3f7f524ed5907709dcd254b6f7a /usr/lib/python3.13/site-packages/qubes/api/admin.py
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6 /usr/lib/python3.13/site-packages/qubes/ext/admin.py
e9a1b8970eb0a5bc7db42653f41a345d5e52d6f896cf18143e9b86b207524a82 /usr/lib/python3.13/site-packages/qubes/ext/audio.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315 /usr/lib/python3.13/site-packages/qubes/ext/gui.py
2694ab8b837045a038716bbc3dca8ce84f60a12da1cb95104fecd6f153417d2e /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
d47c52aad5dfdbaab8af66a34d95689f7d9f3d94248464e79e6313b05e59fd62 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
551cd902765ec8ed1a5ab4f63440059190813798c4aae6581dcf78c82eb03452 /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
d81d52492329e47a8348621ca286f855826ece2c0f32ac294a7a75e6675e3a79 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
b82465d200eecee84fc074f62ffac7cf039403c375c7f07ef6f4e324a01344e8 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
40f62ce8487919270a17f9fb61186e5a146ee2b67332cb2600fc57d0aaf32111 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
f7dba2da305a243f4a8dd8369e2d13731994e13a37211e795866c8b98934526f /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
6b0adf3bec36d7f36122eac6de11bbc95240c35c9ac1e3c22a356ad0e6435440 /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
[10:37:18] [after] e2e-l1-dvmf memory=40000 MiB (host has 32658 MiB): every start must fail
[10:37:20] [after] DispVMs of e2e-l1-dvmf before: []
[10:37:20] [after] case 1: qvm-run --dispvm=e2e-l1-dvmf (unnamed disposable)
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotFoundError: No such domain: 'disp2696'
[10:37:24] [after] qvm-run rc=1
[10:37:28] [after] DispVMs of e2e-l1-dvmf after failed start: []
[10:37:28] [after] case 2: named disposable e2e-l1-ndispf, qvm-start
Error: Not enough memory to start domain 'e2e-l1-ndispf'
[10:37:29] [after] qvm-start rc=1
[10:37:31] [after] after failed start: e2e-l1-ndispf|DispVM|Halted
[10:37:31] [after] case 3 (regression): normal unnamed disposable from e2e-l1-dvm
ran-in-disp257
[10:43:48] [after] DispVMs of e2e-l1-dvm left: [disp257|DispVM|e2e-l1-dvm ]
[10:43:48] [after] case 4 (regression): named disposable from e2e-l1-dvm starts, stops, stays
[10:44:01] [after] e2e-l1-ndisp|DispVM|Halted
[10:44:01] [after] cleanup
  removed e2e-l1-ndispf
  removed e2e-l1-ndisp
[10:44:09] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check (run-1005-origHEAD-d2474612.log)</summary>

```
[10:44:09] --- restore (trap)
[10:44:09] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.l1pr1005.fc41########################################
[10:44:30] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
[10:44:31] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
[10:44:31] restored: qubes-core-dom0-4.3.53-1.fc41.noarch qubesd=active qmemman=active
[10:44:31] uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Setup: versions and stock file hashes (run-1005fix.log)</summary>

```
[12:08:44] === core-admin#1005 run; lock held by pid 994587
[12:08:44] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 
[12:08:44] stock qubes-core-dom0 file hashes (selected):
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

<details><summary>Before run: qubes-core-dom0-4.3.53-1.fc41.noarch.rpm (run-1005fix.log)</summary>

```
[12:08:44] ##### ARM before: pkgs/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
[12:08:44] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[12:08:55] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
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
[12:08:56] [before] e2e-l1-dvmf memory=40000 MiB (host has 32658 MiB): every start must fail
[12:08:57] [before] DispVMs of e2e-l1-dvmf before: []
[12:08:57] [before] case 1: qvm-run --dispvm=e2e-l1-dvmf (unnamed disposable)
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp3358'
[12:08:57] [before] qvm-run rc=1
[12:09:01] [before] DispVMs of e2e-l1-dvmf after failed start: [disp3358|DispVM|Halted|e2e-l1-dvmf ]
[12:09:01] [before] case 2: named disposable e2e-l1-ndispf, qvm-start
Error: Not enough memory to start domain 'e2e-l1-ndispf'
[12:09:02] [before] qvm-start rc=1
[12:09:04] [before] after failed start: e2e-l1-ndispf|DispVM|Halted
[12:09:04] [before] case 3 (regression): normal unnamed disposable from e2e-l1-dvm
qubesadmin.exc.QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
[12:09:18] [before] DispVMs of e2e-l1-dvm left: [disp7031|DispVM|e2e-l1-dvm ]
[12:09:18] [before] case 4 (regression): named disposable from e2e-l1-dvm starts, stops, stays
Error creating VM: Got empty response from qubesd. See journalctl in dom0 for details.
[12:09:18] [before] e2e-l1-ndisp|DispVM|Halted
[12:09:18] [before] cleanup
[12:09:19] ##### ARM before done
```

</details>

<details><summary>After run: qubes-core-dom0-4.3.53-1.l1fix1005.fc41.noarch.rpm (run-1005fix.log)</summary>

```
[12:09:19] ##### ARM after: pkgs/rpms/l1fix1005/qubes-core-dom0-4.3.53-1.l1fix1005.fc41.noarch.rpm
[12:09:19] installing qubes-core-dom0-4.3.53-1.l1fix1005.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.l1fix1005.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[12:09:28] now: qubes-core-dom0-4.3.53-1.l1fix1005.fc41.noarch; qubesd=active qmemman=active
af6cd7723a1842d30a8fb86a4fb0c78e5b1da3f7f524ed5907709dcd254b6f7a /usr/lib/python3.13/site-packages/qubes/api/admin.py
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6 /usr/lib/python3.13/site-packages/qubes/ext/admin.py
e9a1b8970eb0a5bc7db42653f41a345d5e52d6f896cf18143e9b86b207524a82 /usr/lib/python3.13/site-packages/qubes/ext/audio.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315 /usr/lib/python3.13/site-packages/qubes/ext/gui.py
2694ab8b837045a038716bbc3dca8ce84f60a12da1cb95104fecd6f153417d2e /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
d47c52aad5dfdbaab8af66a34d95689f7d9f3d94248464e79e6313b05e59fd62 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
551cd902765ec8ed1a5ab4f63440059190813798c4aae6581dcf78c82eb03452 /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
6543f3122b474395a83f74d2c0efa783c9b1fea4c77e62252eaac0ffcee31968 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
b82465d200eecee84fc074f62ffac7cf039403c375c7f07ef6f4e324a01344e8 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
40f62ce8487919270a17f9fb61186e5a146ee2b67332cb2600fc57d0aaf32111 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
4f2c57d03b29e71fe2c1b693e8a3f01f3c81c014795a623c5836067e0d49ead8 /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
6b0adf3bec36d7f36122eac6de11bbc95240c35c9ac1e3c22a356ad0e6435440 /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
[12:09:28] [after] e2e-l1-dvmf memory=40000 MiB (host has 32658 MiB): every start must fail
[12:09:29] [after] DispVMs of e2e-l1-dvmf before: [disp3358|DispVM|Halted|e2e-l1-dvmf e2e-l1-ndispf|DispVM|Halted|e2e-l1-dvmf ]
[12:09:29] [after] case 1: qvm-run --dispvm=e2e-l1-dvmf (unnamed disposable)
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotFoundError: No such domain: 'disp7739'
[12:09:30] [after] qvm-run rc=1
[12:09:33] [after] DispVMs of e2e-l1-dvmf after failed start: [disp3358|DispVM|Halted|e2e-l1-dvmf e2e-l1-ndispf|DispVM|Halted|e2e-l1-dvmf ]
[12:09:33] [after] case 2: named disposable e2e-l1-ndispf, qvm-start
Error creating VM: VM e2e-l1-ndispf already exists
Error: Not enough memory to start domain 'e2e-l1-ndispf'
[12:09:33] [after] qvm-start rc=1
[12:09:35] [after] after failed start: e2e-l1-ndispf|DispVM|Halted
[12:09:35] [after] case 3 (regression): normal unnamed disposable from e2e-l1-dvm
ran-in-disp2698
[12:09:49] [after] DispVMs of e2e-l1-dvm left: [disp7031|DispVM|e2e-l1-dvm e2e-l1-ndisp|DispVM|e2e-l1-dvm ]
[12:09:49] [after] case 4 (regression): named disposable from e2e-l1-dvm starts, stops, stays
Error creating VM: VM e2e-l1-ndisp already exists
[12:09:50] [after] e2e-l1-ndisp|DispVM|Halted
[12:09:50] [after] cleanup
  removed disp3358
  removed e2e-l1-ndispf
  removed e2e-l1-ndisp
[12:09:55] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check (run-1005fix.log)</summary>

```
[12:09:56] --- restore (trap)
[12:09:56] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.l1fix1005.fc4########################################
[12:10:08] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
[12:10:09] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
[12:10:09] restored: qubes-core-dom0-4.3.53-1.fc41.noarch qubesd=active qmemman=active
[12:10:09] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Unit test: original code with the new test_028 (fails: deadlock -> TimeoutError)</summary>

```
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/usr/lib64/python3.13/unittest/mock.py", line 1426, in patched
    return func(*newargs, **newkeywargs)
  File "/t/mix/qubes/tests/vm/dispvm.py", line 920, in test_028_start_failure_already_removed_or_pending_stop
    self.loop.run_until_complete(
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~^
        asyncio.wait_for(dispvm2.cleanup(), 10)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 725, in run_until_complete
    return future.result()
           ~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/asyncio/tasks.py", line 506, in wait_for
    async with timeouts.timeout(timeout):
               ~~~~~~~~~~~~~~~~^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/timeouts.py", line 116, in __aexit__
    raise TimeoutError from exc_val
TimeoutError

----------------------------------------------------------------------
Ran 22 tests in 11.279s

FAILED (errors=1, skipped=1)
```

</details>

<details><summary>Unit test: current head, qubes.tests.vm.dispvm</summary>

```
libvirt: XML-RPC error : Failed to connect socket to '/var/run/libvirt/virtxend-sock-ro': No such file or directory
/t/fix/qubes/tests/__init__.py:512: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
.Can't create more preloaded disposable as limit has been met
......s.('Cannot change template_for_dispvms to False while there are some disposables based on this disposable template',): test-dispvm
.............
----------------------------------------------------------------------
Ran 22 tests in 1.474s

OK (skipped=1)
```

</details>

