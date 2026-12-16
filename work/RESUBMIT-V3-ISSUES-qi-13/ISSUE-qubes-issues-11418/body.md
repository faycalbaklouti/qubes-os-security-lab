### Qubes OS release

R4.4 (development): qubes-core-dom0 4.4.1-1.96, qubes-core-admin-addon-whonix 4.4.0-1.4, qubes-core-admin-addon-kicksecure 4.3.2-1.6

### Brief summary

Changing a running qube's template changes its Whonix or Kicksecure tags, and so the policy that applies to it, immediately. But the old template stays active until reboot.

Switching a running Whonix-Workstation to Fedora removed `anon-vm` and let it read the dom0 clock with qubes.GetDate, normally refused for Whonix-Workstations. The reverse switch gave the running Fedora qube `anon-vm` and `sdwdate-gui-client` before reboot. Policy refused qubes.GetDate but allowed sdwdate-gui.ConnectCheck to sys-whonix. A Debian template with the kicksecure feature does the same with `sdwdate-gui-client`.

### Steps to reproduce

In dom0, with anon-whonix based on whonix-workstation-18:

1. `qvm-start anon-whonix`
2. `qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'` (prints `Request refused`)
3. `qvm-prefs anon-whonix template fedora-44-xfce`
4. `qvm-tags anon-whonix | xargs`
5. `qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'`
6. Repeat step 2.

### Expected behavior

Step 6 prints `Request refused` because the qube keeps `anon-vm` until it boots the new template.

### Actual behavior

The qube loses its Whonix tags while still running Whonix. Step 6 returns the dom0 time:

```
$ qvm-tags anon-whonix | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T09:58:18+00:00
```

### Additional information

I don't think this is a security issue. Only dom0 can change the template, and the qube gets the same policy decisions when it next starts with that template.

A deferred template change "only applies on the next boot" (QubesOS/qubes-core-admin#870). QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the active template. The `property-set:template` handlers of the extensions update the tags before the qube records the old template as `active_template`: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/appvm.py#L61-L76

Workaround: shut down the qube before changing its template.

Only R4.4 is affected. Qubes OS 4.3 refuses to change the template of a running qube: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/appvm.py#L131-L139

Related: #11372 covers a different path for preloaded disposables.

QubesOS/qubes-core-admin#1041 records the old template before the extensions update the tags. The review proposes delaying tag updates in the Whonix and Kicksecure extensions instead.

Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md
Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/arm-1-stock.sh.log

<details><summary>Tag events during the change, and the reverse case</summary>

```
--- A2. the change
$ qvm-prefs anon-whonix template fedora-44-xfce
events seen by an Admin API client:
  anon-whonix domain-tag-delete:sdwdate-gui-client tag=sdwdate-gui-client
  anon-whonix domain-tag-delete:anon-vm tag=anon-vm
  anon-whonix property-set:active_template newvalue=whonix-workstation-18 oldvalue=fedora-44-xfce
  anon-whonix property-set:template newvalue=fedora-44-xfce oldvalue=whonix-workstation-18
[...]
--- B2. the change
$ qvm-prefs work template whonix-workstation-18
[...]
$ qvm-tags work | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
[...]
$ qvm-run --pass-io --no-gui work 'grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template'
ID=fedora
fedora-44-xfce
[...]
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
y
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm @default qubes.GetDate'
Request refused
```

</details>

cc @ben-grande

Written with AI assistance: AI models found this bug, ran the steps on a Qubes OS 4.4 development install and wrote this text, and nothing was checked by hand.
