<details><summary>Build: how the tested packages were made</summary>

```
# The PR targets main (python3-qubesadmin 4.4.3), which needs qubes-core-dom0 >= 4.4.1. All packages were built
# from git the way they ship (rpmbuild of the repo specs in a Fedora 41 container):
dom0 (both arms): qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm (main d6f47cb4)  sha256 5259699fa245face3a98fab56293ab6a3e8e12e87cc2e8d0c3bc5dcc01c3ee5e
before: main 9bd168a0688eb48ff711a45994b393adcb1d9945 (PR merge base)
  python3-qubesadmin-4.4.3-1.l1main541base.fc41.noarch.rpm       sha256 c57795f477eb3cfcb30168de9d27b4f7dbd6db4714cb92c43abfac55ef2f09c0
  qubes-core-admin-client-4.4.3-1.l1main541base.fc41.noarch.rpm  sha256 791729ac92c9c8d275cd423dd0909df80990e835af14c38c66ca09fcddc8b0ec
after:  PR head 873d64a6ba3499640297913fd9977a3a45a88e28
  python3-qubesadmin-4.4.3-1.l1pr541.fc41.noarch.rpm             sha256 2be3ed63ea2c62c0bad934119afb6a81af324d83ef3933aa68ab5e4e8c781665
  qubes-core-admin-client-4.4.3-1.l1pr541.fc41.noarch.rpm        sha256 4d863fb3578a23f72555fe90bacf6980dd3fb4d5b713765d1a1344c1d40a6de6
# client packages installed with rpm -Uvh --oldpackage --nodeps (main's qubes-core-admin-client asks for
# qubes-core-qrexec >= 4.4.2; dom0 has 4.3.15, which the tools used here do not need)
# qubesd ran with a runtime drop-in: Environment=QUBES_LOG_DOM0_CALL=1, ExecStart=/usr/bin/qubesd --verbose
# restore: signed qubes-core-dom0-4.3.53, python3-qubesadmin/qubes-core-admin-client 4.3.36; drop-in removed
```

</details>

<details><summary>Setup: versions and stock file hashes</summary>

```
[11:57:15] === core-admin-client#541 run; lock held by pid 966958
[11:57:15] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64 
[11:57:16] qubesd drop-in /run/systemd/system/qubesd.service.d/e2e-l1-541.conf: [Service] Environment=QUBES_LOG_DOM0_CALL=1 ExecStart= ExecStart=/usr/bin/qubesd --verbose 
[11:57:16] installing qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[11:57:21] now: qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch; qubesd=active qmemman=active
```

</details>

<details><summary>Before run: l1main541base</summary>

```
[11:57:21] ##### ARM before: pkgs/rpms/l1main541base
python3-qubesadmin-4.3.36-1.fc41      ########################################
[11:57:22] client now: python3-qubesadmin-4.4.3-1.l1main541base.fc41.noarch qubes-core-admin-client-4.4.3-1.l1main541base.fc41.noarch 
e813f5c19b241ebcf86b605df8c62e9289676b8b2d325228014f45d199003851 /usr/lib/python3.13/site-packages/qubesadmin/app.py
[11:57:32] user tools: 967466 /usr/bin/python3 /usr/bin/qui-domains;967526 /usr/bin/python3 -sP /usr/bin/qvm-start-daemon --all --watch;
[11:58:05] [before] dom0 Admin API calls in the 30 s after 'systemctl restart qubesd' (qubesd --log-dom0-call):
          401 received call b'admin.vm.property.Get'
          127 received call b'admin.vm.CurrentState'
           75 received call b'admin.vm.feature.Get'
           74 received call b'admin.vm.property.GetAll'
           59 received call b'admin.vm.feature.CheckWithTemplate'
           43 received call b'admin.vm.List'
           35 received call b'admin.vm.volume.Info'
           18 received call b'admin.vm.property.Set'
           16 received call b'admin.vm.feature.List'
           11 received call b'admin.vm.Start'
            6 received call b'admin.Events'
            4 received call b'admin.vm.feature.Set'
            4 received call b'admin.label.Get'
            3 received call b'admin.vm.volume.List'
            3 received call b'admin.label.List'
            2 received call b'admin.vm.Create.AppVM'
            1 received call b'admin.vm.Stats'
            1 received call b'admin.vm.Create.StandaloneVM'
[11:58:05] [before] admin.vm.CurrentState calls: 127; all calls: 883
[11:58:05] [before] regression: qvm-ls states, then start/stop e2e-l1-a while qui-domains runs
      dom0|Running
      e2e-l1-a|Halted
      e2e-l1-mgmt|Halted
[11:58:15] [before] e2e-l1-a: Running
[11:58:21] [before] e2e-l1-a: Halted
[11:58:21] [before] qui-domains / qvm-start-daemon still running: qui-domains yes start-daemon yes
      user journal: AttributeError: 'VirtualDevice' object has no attribute 'interfaces'
      user journal: Traceback (most recent call last):
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
      user journal: Traceback (most recent call last):
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
```

</details>

<details><summary>After run: l1pr541</summary>

```
[11:58:21] ##### ARM after: pkgs/rpms/l1pr541
python3-qubesadmin-4.4.3-1.l1main541ba########################################
[11:58:22] client now: python3-qubesadmin-4.4.3-1.l1pr541.fc41.noarch qubes-core-admin-client-4.4.3-1.l1pr541.fc41.noarch 
85eae584b2e3888cf32d91deb4300ee7a4d8d658f50420ea191e495ee415d3cb /usr/lib/python3.13/site-packages/qubesadmin/app.py
[11:58:32] user tools: 969700 /usr/bin/python3 /usr/bin/qui-domains;969712 /usr/bin/python3 -sP /usr/bin/qvm-start-daemon --all --watch;
[11:59:04] [after] dom0 Admin API calls in the 30 s after 'systemctl restart qubesd' (qubesd --log-dom0-call):
           69 received call b'admin.vm.property.GetAll'
           38 received call b'admin.vm.feature.CheckWithTemplate'
           18 received call b'admin.vm.feature.Get'
           12 received call b'admin.vm.List'
            9 received call b'admin.vm.property.Set'
            6 received call b'admin.Events'
            1 received call b'admin.vm.Stats'
[11:59:04] [after] admin.vm.CurrentState calls: 0; all calls: 153
[11:59:04] [after] regression: qvm-ls states, then start/stop e2e-l1-a while qui-domains runs
      dom0|Running
      e2e-l1-a|Halted
      e2e-l1-mgmt|Halted
[11:59:15] [after] e2e-l1-a: Running
[11:59:18] [after] e2e-l1-a: Halted
[11:59:18] [after] qui-domains / qvm-start-daemon still running: qui-domains yes start-daemon yes
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
      user journal: Traceback (most recent call last):
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
      user journal: Traceback (most recent call last):
      user journal: qubesadmin.exc.ProtocolError: no such method: 'admin.vm.device.webcam.Attached'
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[11:59:18] --- restore (trap)
python3-qubesadmin-4.4.3-1.l1pr541.fc4########################################
[11:59:20] client now: python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch 
[11:59:20] installing qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
[11:59:27] now: qubes-core-dom0-4.3.53-1.fc41.noarch; qubesd=active qmemman=active
[11:59:27] rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)
[11:59:27] restored: qubes-core-dom0-4.3.53-1.fc41.noarch qubesd=active qmemman=active
[11:59:37] user tools: 970867 /usr/bin/python3 /usr/bin/qui-domains;970918 /usr/bin/python3 /usr/bin/qvm-start-daemon --all --watch;
[11:59:37] rpm -V client: clean
[11:59:37] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

