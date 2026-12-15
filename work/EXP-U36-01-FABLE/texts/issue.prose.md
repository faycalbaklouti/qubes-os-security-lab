### Qubes OS release

Qubes OS 4.4 (development), `qubes-core-dom0` 4.4.1-1.96

### Brief summary

The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down. So a compromised qube can call qrexec services that dom0 refused before the change. I reproduced it on Qubes OS 4.4.1 (development). Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations.

### Steps to reproduce

1. Start `anon-whonix`, which is based on `whonix-workstation-18`.
2. In dom0, run `qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'`.
3. Run `qvm-prefs anon-whonix template fedora-44-xfce`.
4. Run `qvm-tags anon-whonix | xargs`.
5. Run `qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'`.
6. Run the command from step 2 again.

### Expected behavior

Step 6 prints `Request refused`, as step 2 does. The qube keeps its `anon-vm` tag while it runs. Its tags follow the new template when it shuts down, and it boots the new template on its next start. A deferred template change "only applies on the next boot" (QubesOS/qubes-core-admin#870), and QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the template in use.

### Actual behavior

The tag is gone and the call succeeds, while the qube still runs Whonix. From the trace below, with `[...]` for left-out lines:

```
$ qvm-tags anon-whonix | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
[...]
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T09:58:18+00:00
```

### Additional information

The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template` ([appvm.py](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/appvm.py#L61-L76)). The trace below also shows the reverse change and the Kicksecure tag.

Workaround: shut the qube down before changing its template. Qubes OS 4.3 refuses to change the template of a running qube, so it isn't affected. The test showed no Tor bypass, IP address leak or code execution.

QubesOS/qubes-issues#11372 is related but covers another code path (preloaded disposables). cc @ben-grande, since this is about deferred template changes.

@@FOLD issue-stock@@

@@MODELS@@
Written with AI assistance.
