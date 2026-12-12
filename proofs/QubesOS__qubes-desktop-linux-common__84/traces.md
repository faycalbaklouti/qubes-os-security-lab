<details><summary>Build: how the tested packages were made</summary>

```
# Packages built the way they ship: rpmbuild of rpm_spec/desktop-linux-common.spec.in in a Fedora 41
# container (the dom0 release). Check of the method: rebuilding tag v4.3.1 this way gives the same file
# digests as the signed qubes-desktop-linux-common-4.3.1-1.fc41 from yum.qubes-os.org (except .pyc/docs).
# main's spec has no dependency change against 4.3.1, so the main packages install on a 4.3.2 dom0 as is.
before: main 992d022cd39bc4523d67d62d52f2f4374b6ff0e1 (PR merge base)
  qubes-desktop-linux-common-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm  sha256 08b0c52f6a09055f343c1c24e95f73afa9fdba867737611de2c6122f0e4fa764
  qubes-menus-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm                 sha256 0a7192e7c4a96789a625f49891fdd1cb740c99050e253171f7908ab128763ec7
after:  PR head 4f6747816a511fc951525b961ac4b08a62550314
  qubes-desktop-linux-common-4.4.0-1.l1dlcpr84.fc41.noarch.rpm  sha256 2c81c61e373d35622aa1ca727a55e8b2c0270956a2df2a541281cf0b00ddb5fc
  qubes-menus-4.4.0-1.l1dlcpr84.fc41.noarch.rpm                 sha256 e33786b9f52cc79e6f2203eb9d62070b0ccf4f53c09e9ba250d7a8a1add1f155
restore: signed qubes-desktop-linux-common-4.3.1-1.fc41 (sha256 037cfcf6...cc4) and qubes-menus-4.3.1-1.fc41 (sha256 17d7da0b...8ee)
# each arm: rpm -Uvh --oldpackage --replacepkgs <both rpms>; systemctl restart qubesd (loads the appmenus extension)
```

</details>

<details><summary>Setup: versions and stock file hashes</summary>

```
[10:59:59] === desktop-linux-common#84 run; lock held by pid 786204
[10:59:59] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

<details><summary>Before run: l1dlcdlcmain</summary>

```
[10:59:59] ##### ARM before: pkgs/rpms/l1dlcdlcmain
[10:59:59] installing: qubes-desktop-linux-common-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm qubes-menus-4.4.0-1.l1dlcdlcmain.fc41.noarch.rpm 
qubes-menus-4.3.1-1.fc41              ########################################
qubes-desktop-linux-common-4.3.1-1.fc4########################################
[11:00:10] now: qubes-desktop-linux-common-4.4.0-1.l1dlcdlcmain.fc41.noarch qubes-menus-4.4.0-1.l1dlcdlcmain.fc41.noarch  qubesd=active
351c926ea1d49dbda729acd9f954ea7221d37da661e35528d31119d6bfa0fea3 /usr/lib/python3.13/site-packages/qubesappmenus/__init__.py
563ecfdd1d08e47a430a6057adc706a3239df38fd7d2ed3fe702b381bc484c76 /usr/lib/python3.13/site-packages/qubesappmenusext/__init__.py
[11:00:12] [before] victim icon (label blue) /home/user/.local/share/qubes-appmenus/e2e-l1-mgmt/apps.icons/org.mozilla.firefox.png: df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255)
[11:00:13] [before] dom0 sets e2e-l1-a menu-items = 'thunar.desktop ../../e2e-l1-mgmt/apps.icons/org.mozilla.firefox.desktop'; e2e-l1-a label=red
e2e-l1-a: Removing appmenu '/home/user/.local/share/qubes-appmenus/e2e-l1-a/apps/org.qubes-os.vm._e2e_dl1_da.pidgin.desktop'
e2e-l1-a: Removing appmenu '/home/user/.local/share/qubes-appmenus/e2e-l1-a/apps/org.qubes-os.vm._e2e_dl1_da.xarchiver.desktop'
[11:00:14] [before] qvm-appmenus --update e2e-l1-a exit=0
[11:00:14] [before] victim icon after: 6e9b1ec20c2f1c44 pixel(128,128)=(250, 51, 51, 255) OVERWRITTEN
[11:00:19] [before] full-screen capture: Thunar showing /home/user/.local/share/qubes-appmenus/e2e-l1-mgmt/apps.icons
[11:00:21] [before] e2e-l1-a icons: thunar.png 
[11:00:21] [before] regression: normal menu-items still get icons
[11:00:21] [before] e2e-l1-a icons: org.mozilla.firefox.png thunar.png xfce-settings-manager.png ; menu entries: 0
[11:00:22] [before] victim icon regenerated: df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255)
[11:00:22] ##### ARM before done
```

</details>

<details><summary>After run: l1dlcpr84</summary>

```
[11:00:22] ##### ARM after: pkgs/rpms/l1dlcpr84
[11:00:22] installing: qubes-desktop-linux-common-4.4.0-1.l1dlcpr84.fc41.noarch.rpm qubes-menus-4.4.0-1.l1dlcpr84.fc41.noarch.rpm 
qubes-menus-4.4.0-1.l1dlcdlcmain.fc41 ########################################
qubes-desktop-linux-common-4.4.0-1.l1d########################################
[11:00:28] now: qubes-desktop-linux-common-4.4.0-1.l1dlcpr84.fc41.noarch qubes-menus-4.4.0-1.l1dlcpr84.fc41.noarch  qubesd=active
1cac3b0f613306b09279aca2868216315bd2c23009cf1a1154675e0c0e1bc712 /usr/lib/python3.13/site-packages/qubesappmenus/__init__.py
563ecfdd1d08e47a430a6057adc706a3239df38fd7d2ed3fe702b381bc484c76 /usr/lib/python3.13/site-packages/qubesappmenusext/__init__.py
[11:00:30] [after] victim icon (label blue) /home/user/.local/share/qubes-appmenus/e2e-l1-mgmt/apps.icons/org.mozilla.firefox.png: df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255)
[11:00:31] [after] dom0 sets e2e-l1-a menu-items = 'thunar.desktop ../../e2e-l1-mgmt/apps.icons/org.mozilla.firefox.desktop'; e2e-l1-a label=red
e2e-l1-a: Removing appmenu '/home/user/.local/share/qubes-appmenus/e2e-l1-a/apps/org.qubes-os.vm._e2e_dl1_da.xfce4-clipman-settings.desktop'
e2e-l1-a: Removing appmenu '/home/user/.local/share/qubes-appmenus/e2e-l1-a/apps/org.qubes-os.vm._e2e_dl1_da.xfce4-settings-editor.desktop'
[11:00:32] [after] qvm-appmenus --update e2e-l1-a exit=0
[11:00:32] [after] victim icon after: df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255) UNCHANGED
[11:00:37] [after] full-screen capture: Thunar showing /home/user/.local/share/qubes-appmenus/e2e-l1-mgmt/apps.icons
[11:00:39] [after] e2e-l1-a icons: thunar.png 
[11:00:39] [after] regression: normal menu-items still get icons
[11:00:39] [after] e2e-l1-a icons: org.mozilla.firefox.png thunar.png xfce-settings-manager.png ; menu entries: 0
[11:00:41] [after] victim icon regenerated: df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255)
[11:00:41] ##### ARM after done
```

</details>

<details><summary>Restore of the stock packages and final check</summary>

```
[11:00:41] --- restore (trap)
[11:00:41] installing: qubes-desktop-linux-common-4.3.1-1.fc41.noarch.rpm qubes-menus-4.3.1-1.fc41.noarch.rpm 
qubes-menus-4.4.0-1.l1dlcpr84.fc41    ########################################
qubes-desktop-linux-common-4.4.0-1.l1d########################################
[11:00:47] now: qubes-desktop-linux-common-4.3.1-1.fc41.noarch qubes-menus-4.3.1-1.fc41.noarch  qubesd=active
f5aa9126edda97b34728a5a77c2c134866bd40069aaed41bcff58a0c753e011f /usr/lib/python3.13/site-packages/qubesappmenus/__init__.py
43514622494ae967230165cf2bc256ecfbfcc3612ebac8b7bcf506b88bbfbbf5 /usr/lib/python3.13/site-packages/qubesappmenusext/__init__.py
[11:00:47] rpm -V qubes-desktop-linux-common qubes-menus: clean
[11:00:47] KSM in dom0: run=0 (Xen guests: no page sharing); uname -r: 6.18.64-1.qubes.fc41.x86_64; xen: 4.19.6; Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-client-4.3.36-1.fc41.noarch qubes-desktop-linux-common-4.3.1-1.fc41.noarch xen-4.19.6-7.fc41.x86_64 libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64
```

</details>

