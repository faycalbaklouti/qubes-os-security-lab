Two of the symptoms in this report happen with qubes-desktop-linux-manager 4.3.24, the version reported above, and no longer with 4.3.26, which has been in the stable repository since July. A disposable template drops out of "Attach to new disposable qube" once it has been started and shut down (#10618), and a removed template stays in the list. Both were fixed by QubesOS/qubes-desktop-linux-manager#293, first released in 4.3.25.

| Step | 4.3.24-1 | 4.3.26-1 |
|---|---|---|
| Create a qube, tick "Disposable template" in its Qube Settings, OK | listed | listed |
| Start it once and shut it down | no longer listed | listed |
| Remove a disposable template | still listed | gone |

A new template that never shows up didn't happen on either version: in every run the widget received `property-set:template_for_dispvms` from qubesd and listed the template right away.

This ran twice with the official packages on a nested Qubes OS 4.3.2 system; a script created the qubes and opened the widget menu with real pointer input. The Application Finder symptom from the comments wasn't checked. Logs, scripts and more screenshots: [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md)

<details><summary>The widget menu after the last two steps, 4.3.24 and 4.3.26</summary>

Two templates were created, then `e2e-u14-dvm3` was started and shut down and `e2e-u14-dvm4` was removed; the other entries come from earlier steps of the run. With 4.3.24 the removed `e2e-u14-dvm4` is still offered and `e2e-u14-dvm3` is missing:

![4.3.24: the removed e2e-u14-dvm4 is still offered and e2e-u14-dvm3 is missing](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/shots/rerun-4.3.24-after-start-shutdown-and-removal.png)

With 4.3.26, `e2e-u14-dvm3` is offered and `e2e-u14-dvm4` is gone:

![4.3.26: e2e-u14-dvm3 is offered and e2e-u14-dvm4 is gone](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/shots/rerun-4.3.26-after-start-shutdown-and-removal.png)

</details>

<details><summary>What the widget lists after each step, 4.3.24-1</summary>

```
qubes-desktop-linux-manager-4.3.24-1.fc41.noarch
=== settings-dvm: create a qube, then tick 'Disposable template' in its Qube Settings window (qubes-issues#10754 as written)
$ t03.py settings-dvm    # as user in the XFCE session on :0
      e2e-u14-dvm5: in templates=False in targets=False
  $ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= e2e-u14-dvm5    [exit 0]
  widget state after qvm-create:
      e2e-u14-dvm5: in templates=False in targets=False
  $ python3 t05.py e2e-u14-dvm5    [exit 0]
  widget state after 'Disposable template' was ticked in Qube Settings and OK pressed:
      e2e-u14-dvm5: in templates=True in targets=False
      qubesd events received since last check: ["property-set:template_for_dispvms subject=e2e-u14-dvm5 {'name': 'template_for_dispvms', 'newvalue': 'True', 'oldvalue': 'False'}"]
  $ qvm-remove -f e2e-u14-dvm5    [exit 0]
  widget state after removing it:
      e2e-u14-dvm5: in templates=True in targets=False
=== issue-10754: new disposable template, started once and shut down; a template removed
$ t03.py issue-10754    # as user in the XFCE session on :0
  $ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 e2e-u14-dvm3    [exit 0]
  $ qvm-prefs e2e-u14-dvm3 template_for_dispvms True    [exit 0]
  widget state after creating the template (never started):
      e2e-u14-dvm3: in templates=True in targets=False
      qubesd events received since last check: ["domain-add subject=None {'vm': 'e2e-u14-dvm3'}", "property-set:template_for_dispvms subject=e2e-u14-dvm3 {'name': 'template_for_dispvms', 'newvalue': ' ...
  $ qvm-start e2e-u14-dvm3    [exit 0]
  $ qvm-shutdown --wait e2e-u14-dvm3    [exit 0]
  widget state after starting it once and shutting it down:
      e2e-u14-dvm3: in templates=False in targets=False
  $ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 e2e-u14-dvm4    [exit 0]
  $ qvm-prefs e2e-u14-dvm4 template_for_dispvms True    [exit 0]
  widget state after creating a second template (never started):
      e2e-u14-dvm4: in templates=True in targets=False
      qubesd events received since last check: ["domain-add subject=None {'vm': 'e2e-u14-dvm4'}", "property-set:template_for_dispvms subject=e2e-u14-dvm4 {'name': 'template_for_dispvms', 'newvalue': ' ...
  $ qvm-remove -f e2e-u14-dvm4    [exit 0]
  widget state after removing the second template:
      e2e-u14-dvm4: in templates=True in targets=False
  $ qvm-remove -f e2e-u14-dvm3    [exit 0]
  widget state after removing the first template:
      e2e-u14-dvm3: in templates=False in targets=False
```

</details>

<details><summary>The same steps, 4.3.26-1</summary>

```
qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
=== settings-dvm: create a qube, then tick 'Disposable template' in its Qube Settings window (qubes-issues#10754 as written)
$ t03.py settings-dvm    # as user in the XFCE session on :0
      e2e-u14-dvm5: in templates=False in targets=False
  $ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= e2e-u14-dvm5    [exit 0]
  widget state after qvm-create:
      e2e-u14-dvm5: in templates=False in targets=False
  $ python3 t05.py e2e-u14-dvm5    [exit 0]
  widget state after 'Disposable template' was ticked in Qube Settings and OK pressed:
      e2e-u14-dvm5: in templates=True in targets=False
      qubesd events received since last check: ["property-set:template_for_dispvms subject=e2e-u14-dvm5 {'name': 'template_for_dispvms', 'newvalue': 'True', 'oldvalue': 'False'}"]
  $ qvm-remove -f e2e-u14-dvm5    [exit 0]
  widget state after removing it:
      e2e-u14-dvm5: in templates=False in targets=False
=== issue-10754: new disposable template, started once and shut down; a template removed
$ t03.py issue-10754    # as user in the XFCE session on :0
  $ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 e2e-u14-dvm3    [exit 0]
  $ qvm-prefs e2e-u14-dvm3 template_for_dispvms True    [exit 0]
  widget state after creating the template (never started):
      e2e-u14-dvm3: in templates=True in targets=False
      qubesd events received since last check: ["domain-add subject=None {'vm': 'e2e-u14-dvm3'}", "property-set:template_for_dispvms subject=e2e-u14-dvm3 {'name': 'template_for_dispvms', 'newvalue': ' ...
  $ qvm-start e2e-u14-dvm3    [exit 0]
  $ qvm-shutdown --wait e2e-u14-dvm3    [exit 0]
  widget state after starting it once and shutting it down:
      e2e-u14-dvm3: in templates=True in targets=False
  $ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 e2e-u14-dvm4    [exit 0]
  $ qvm-prefs e2e-u14-dvm4 template_for_dispvms True    [exit 0]
  widget state after creating a second template (never started):
      e2e-u14-dvm4: in templates=True in targets=False
      qubesd events received since last check: ["domain-add subject=None {'vm': 'e2e-u14-dvm4'}", "property-set:template_for_dispvms subject=e2e-u14-dvm4 {'name': 'template_for_dispvms', 'newvalue': ' ...
  $ qvm-remove -f e2e-u14-dvm4    [exit 0]
  widget state after removing the second template:
      e2e-u14-dvm4: in templates=False in targets=False
  $ qvm-remove -f e2e-u14-dvm3    [exit 0]
  widget state after removing the first template:
      e2e-u14-dvm3: in templates=False in targets=False
```

</details>

Written with AI assistance.
