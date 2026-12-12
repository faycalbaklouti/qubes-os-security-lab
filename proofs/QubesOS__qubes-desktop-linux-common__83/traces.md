<details><summary>Build: how the tested packages were made</summary>

```
# Packages built the way they ship: rpmbuild of rpm_spec/desktop-linux-common.spec.in in a Fedora 41
# container (the dom0 release). Check of the method: rebuilding tag v4.3.1 this way gives the same file
# digests as the signed qubes-desktop-linux-common-4.3.1-1.fc41 from yum.qubes-os.org (except .pyc/docs).
# main's spec has no dependency change against 4.3.1, so the main packages install on a 4.3.2 dom0 as is.
before: main 992d022cd39bc4523d67d62d52f2f4374b6ff0e1 (PR merge base)
  qubes-desktop-linux-common-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm  sha256 08b0c52f6a09055f343c1c24e95f73afa9fdba867737611de2c6122f0e4fa764
  qubes-menus-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm                 sha256 0a7192e7c4a96789a625f49891fdd1cb740c99050e253171f7908ab128763ec7
after:  PR head 9428ee94454517e6479777f2d3780efd2c2e42fa
  qubes-desktop-linux-common-4.4.0-1.l1dlcpr83.fc41.noarch.rpm  sha256 bb4271071ec9f1ef9b415df4825a4b2dc94f5a17c23b6f148c4ce5df1a287e22
  qubes-menus-4.4.0-1.l1dlcpr83.fc41.noarch.rpm                 sha256 787dbd1b096e27bfb75d4578d5dd5797a882ee2561c69c25d853c0c2c7cfb8c0
restore: signed qubes-desktop-linux-common-4.3.1-1.fc41 (sha256 037cfcf6...cc4) and qubes-menus-4.3.1-1.fc41 (sha256 17d7da0b...8ee)
# each arm: rpm -Uvh --oldpackage --replacepkgs <both rpms>; systemctl restart qubesd (loads the appmenus extension)
```

</details>

<details><summary>Setup: versions and stock file hashes</summary>

```
[11:33:07] === desktop-linux-common#83 run; lock held by pid 907778
[11:33:07] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Before run: l1dlcdlcmain</summary>

```
[11:33:07] ##### ARM before: pkgs/rpms/l1dlcdlcmain
[11:33:07] installing: qubes-desktop-linux-common-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm qubes-menus-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm 
qubes-menus-4.3.1-1.fc41              ########################################
qubes-desktop-linux-common-4.3.1-1.fc4########################################
[11:33:12] now: qubes-desktop-linux-common-4.4.0-1.l1dlcdlcmain.fc41.noarch qubes-menus-4.4.0-1.l1dlcdlcmain.fc41.noarch  qubesd=active
351c926ea1d49dbda729acd9f954ea7221d37da661e35528d31119d6bfa0fea3 /usr/lib/python3.13/site-packages/qubesappmenus/__init__.py
563ecfdd1d08e47a430a6057adc706a3239df38fd7d2ed3fe702b381bc484c76 /usr/lib/python3.13/site-packages/qubesappmenusext/__init__.py
[11:33:12] [before] e2e-l1-dvm menu-items='qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop' default-menu-items of template: 'qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop'
[11:33:12] [before] case 1: unnamed disposable, qvm-run --dispvm=e2e-l1-dvm
[11:33:28] [before] ran in disp3439; qubesd appmenus log lines for it:
      INFO: Updating appmenus for 'disp3439' in 'dom0'
      INFO: Updating appmenus for 'disp3439' in 'dom0'
      INFO: Removing appmenus for 'disp3439' in 'dom0'
[11:33:28] [before] count: 3
[11:33:28] [before] case 2: named disposable e2e-l1-nd83: create, start, stop, remove
      INFO: Updating appmenus for 'e2e-l1-nd83' in 'dom0'
      INFO: Updating appmenus for 'e2e-l1-nd83' in 'dom0'
      INFO: Removing appmenus for 'e2e-l1-nd83' in 'dom0'
[11:33:49] [before] count: 3
[11:33:49] [before] case 3: preloaded disposable (preload-dispvm-max=1 on e2e-l1-dvm)
[11:33:58] [before] preloaded: 'disp2656'
      INFO: Updating appmenus for 'disp2656' in 'dom0'
      INFO: Removing appmenus for 'disp2656' in 'dom0'
      INFO: Updating appmenus for 'disp2656' in 'dom0'
[11:33:58] [before] count while preloaded: 3
[11:34:06] [before] after unsetting preload-dispvm-max: qvm-check: disp2656: non-existent!
[11:34:06] [before] regression: disposable entries for e2e-l1-dvm in the dom0 menu: 5 files, e.g. org.qubes-os.qubes-vm-settings._e2e_dl1_ddvmf.desktop org.qubes-os.vm._e2e_dl1_ddvmf.org.mozilla.firefox.desktop 
[11:34:06] ##### ARM before done
```

</details>

<details><summary>After run: l1dlcpr83</summary>

```
[11:34:06] ##### ARM after: pkgs/rpms/l1dlcpr83
[11:34:06] installing: qubes-desktop-linux-common-4.4.0-1.l1dlcpr83.fc41.noarch.rpm qubes-menus-4.4.0-1.l1dlcpr83.fc41.noarch.rpm 
qubes-menus-4.4.0-1.l1dlcdlcmain.fc41 ########################################
qubes-desktop-linux-common-4.4.0-1.l1d########################################
[11:34:10] now: qubes-desktop-linux-common-4.4.0-1.l1dlcpr83.fc41.noarch qubes-menus-4.4.0-1.l1dlcpr83.fc41.noarch  qubesd=active
351c926ea1d49dbda729acd9f954ea7221d37da661e35528d31119d6bfa0fea3 /usr/lib/python3.13/site-packages/qubesappmenus/__init__.py
82c875eb9169e06f9ec108dbc0e4e6fcd5b7ace330a80d8ee4b0f6aa7b5bcfbc /usr/lib/python3.13/site-packages/qubesappmenusext/__init__.py
[11:34:11] [after] e2e-l1-dvm menu-items='qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop' default-menu-items of template: 'qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop'
[11:34:11] [after] case 1: unnamed disposable, qvm-run --dispvm=e2e-l1-dvm
[11:34:25] [after] ran in disp5617; qubesd appmenus log lines for it:
      INFO: Removing appmenus for 'disp5617' in 'dom0'
[11:34:25] [after] count: 1
[11:34:25] [after] case 2: named disposable e2e-l1-nd83: create, start, stop, remove
      INFO: Updating appmenus for 'e2e-l1-nd83' in 'dom0'
      INFO: Updating appmenus for 'e2e-l1-nd83' in 'dom0'
      INFO: Removing appmenus for 'e2e-l1-nd83' in 'dom0'
[11:34:42] [after] count: 3
[11:34:42] [after] case 3: preloaded disposable (preload-dispvm-max=1 on e2e-l1-dvm)
[11:34:51] [after] preloaded: 'disp9849'
      INFO: Removing appmenus for 'disp9849' in 'dom0'
[11:34:51] [after] count while preloaded: 1
[11:35:00] [after] after unsetting preload-dispvm-max: qvm-check: disp9849: non-existent!
[11:35:00] [after] regression: disposable entries for e2e-l1-dvm in the dom0 menu: 5 files, e.g. org.qubes-os.qubes-vm-settings._e2e_dl1_ddvmf.desktop org.qubes-os.vm._e2e_dl1_ddvmf.org.mozilla.firefox.desktop 
[11:35:00] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[11:35:00] --- restore (trap)
[11:35:00] installing: qubes-desktop-linux-common-4.3.1-1.fc41.noarch.rpm qubes-menus-4.3.1-1.fc41.noarch.rpm 
qubes-menus-4.4.0-1.l1dlcpr83.fc41    ########################################
qubes-desktop-linux-common-4.4.0-1.l1d########################################
[11:35:04] now: qubes-desktop-linux-common-4.3.1-1.fc41.noarch qubes-menus-4.3.1-1.fc41.noarch  qubesd=active
f5aa9126edda97b34728a5a77c2c134866bd40069aaed41bcff58a0c753e011f /usr/lib/python3.13/site-packages/qubesappmenus/__init__.py
43514622494ae967230165cf2bc256ecfbfcc3612ebac8b7bcf506b88bbfbbf5 /usr/lib/python3.13/site-packages/qubesappmenusext/__init__.py
[11:35:04] rpm -V qubes-desktop-linux-common qubes-menus: clean
[11:35:04] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

