Title: Whonix and Kicksecure tags change before a new template takes effect

### Qubes OS release

R4.4 (development): qubes-core-dom0 4.4.1-1.96, qubes-core-admin-addon-whonix 4.4.0-1.4, qubes-core-admin-addon-kicksecure 4.3.2-1.6

### Brief summary

If you change the template of a running qube, its Whonix or Kicksecure tags change immediately. The qube keeps running its old template until it boots again. Policy rules that match those tags therefore take effect while the old template is still running.

This happens in both directions. I switched a running Whonix-Workstation to a Fedora template. It lost `anon-vm` and could then read the dom0 clock with qubes.GetDate, which policy refuses for Whonix-Workstations. I also switched a running Fedora qube to the Whonix-Workstation template. It got `anon-vm` and `sdwdate-gui-client` while still running Fedora. Its qubes.GetDate calls were refused, and its sdwdate-gui.ConnectCheck call to sys-whonix was allowed. A Debian template with the kicksecure feature does the same with `sdwdate-gui-client`.

This affects administrators who switch a running qube between a Whonix or Kicksecure template and another template.

### Steps to reproduce

In dom0, with anon-whonix based on whonix-workstation-18:

1. `qvm-start anon-whonix`
2. `qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'` (prints `Request refused`)
3. `qvm-prefs anon-whonix template fedora-44-xfce`
4. `qvm-tags anon-whonix | xargs`
5. `qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'`
6. Run the command from step 2 again.

### Expected behavior

Step 6 prints `Request refused` like step 2, because the qube keeps `anon-vm` until it boots the new template.

### Actual behavior

The qube loses its Whonix tags while it still runs Whonix, and step 6 gets the dom0 time:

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

A deferred template change "only applies on the next boot" (QubesOS/qubes-core-admin#870). QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the template that is in use. The extensions probably update the tags in their `property-set:template` handlers, which run before the qube records the old template as `active_template`: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/appvm.py#L61-L76

Workaround: shut the qube down before you change its template.

Only R4.4 is affected. Qubes OS 4.3 refuses to change the template of a running qube: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/appvm.py#L131-L139

Related: #11372 covers the same problem in a different code path (preloaded disposables).

Fix discussion: QubesOS/qubes-core-admin#1041

Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md
Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/arm-1-stock.sh.log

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
$ qvm-tags work | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui work 'grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template'
ID=fedora
fedora-44-xfce
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
y
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm @default qubes.GetDate'
Request refused
```

</details>

cc @ben-grande, since this is about deferred template changes.

AI models found this bug, ran the steps on a Qubes OS 4.4 development install and wrote this text, and none of it was checked by hand.
