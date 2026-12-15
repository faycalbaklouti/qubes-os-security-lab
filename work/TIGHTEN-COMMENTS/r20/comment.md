I couldn't reproduce the missing entry, with qubes-desktop-linux-manager 4.3.24 as reported above or with 4.3.26. Each time, the Devices widget received `property-set:template_for_dispvms` from qubesd and listed the new disposable template right away.

With 4.3.24, I saw two other problems in the "Attach to new disposable qube" list. The list keeps a removed disposable template, as described in the comments above. The list also drops a disposable template after you start that template once and shut it down (#10618, which the report links as related). 4.3.26 shows neither. QubesOS/qubes-desktop-linux-manager#293 fixed both, and 4.3.25 is the first version with that fix. On 13 Dec, 4.3.26 was the newest build in the 4.3 current and current-testing repositories.

| Step | 4.3.24-1 | 4.3.26-1 |
|---|---|---|
| Create a qube, tick "Disposable template" in its Qube Settings and press OK | listed | listed |
| Start a newly created disposable template once and shut it down | no longer listed | listed |
| Remove a newly created disposable template | still listed | gone |

I ran these steps twice with the official packages on Qubes OS 4.3.2 in a KVM virtual machine. A script created the qubes and ran the widget with a live connection to qubesd. The fold below shows the lists the widget builds its menu from, taken from the script's output. [The test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md) has screenshots of the real menu, opened with pointer input, and the logs and scripts. I didn't check the Application Finder symptom from the comments.

<details><summary>The lists the widget builds its menu from after each step, 4.3.24 and 4.3.26</summary>

`in templates` means listed under "Attach to new disposable qube", and `in targets` means listed as a running qube. The test qubes are renamed new-dvm, dvm-a and dvm-b, and [...] marks cut lines.

```text
qubes-desktop-linux-manager-4.3.24-1.fc41.noarch
  [...]
  widget state after 'Disposable template' was ticked in Qube Settings and OK pressed:
      new-dvm: in templates=True in targets=False
      qubesd events received since last check: ["property-set:template_for_dispvms subject=new-dvm {'name': 'template_for_dispvms', 'newvalue': 'True', 'oldvalue': 'False'}"]
  [...]
  $ qvm-prefs dvm-a template_for_dispvms True    [exit 0]
  widget state after creating the template (never started):
      dvm-a: in templates=True in targets=False
      qubesd events received since last check: ["domain-add subject=None {'vm': 'dvm-a'}", "property-set:template_for_dispvms subject=dvm-a {'name': 'template_for_dispvms', 'newvalue': ' ...
  $ qvm-start dvm-a    [exit 0]
  $ qvm-shutdown --wait dvm-a    [exit 0]
  widget state after starting it once and shutting it down:
      dvm-a: in templates=False in targets=False
  [...]
  $ qvm-prefs dvm-b template_for_dispvms True    [exit 0]
  widget state after creating a second template (never started):
      dvm-b: in templates=True in targets=False
      qubesd events received since last check: ["domain-add subject=None {'vm': 'dvm-b'}", "property-set:template_for_dispvms subject=dvm-b {'name': 'template_for_dispvms', 'newvalue': ' ...
  $ qvm-remove -f dvm-b    [exit 0]
  widget state after removing the second template:
      dvm-b: in templates=True in targets=False
  [...]

qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
  [...]
  widget state after 'Disposable template' was ticked in Qube Settings and OK pressed:
      new-dvm: in templates=True in targets=False
      qubesd events received since last check: ["property-set:template_for_dispvms subject=new-dvm {'name': 'template_for_dispvms', 'newvalue': 'True', 'oldvalue': 'False'}"]
  [...]
  $ qvm-prefs dvm-a template_for_dispvms True    [exit 0]
  widget state after creating the template (never started):
      dvm-a: in templates=True in targets=False
      qubesd events received since last check: ["domain-add subject=None {'vm': 'dvm-a'}", "property-set:template_for_dispvms subject=dvm-a {'name': 'template_for_dispvms', 'newvalue': ' ...
  $ qvm-start dvm-a    [exit 0]
  $ qvm-shutdown --wait dvm-a    [exit 0]
  widget state after starting it once and shutting it down:
      dvm-a: in templates=True in targets=False
  [...]
  $ qvm-prefs dvm-b template_for_dispvms True    [exit 0]
  widget state after creating a second template (never started):
      dvm-b: in templates=True in targets=False
      qubesd events received since last check: ["domain-add subject=None {'vm': 'dvm-b'}", "property-set:template_for_dispvms subject=dvm-b {'name': 'template_for_dispvms', 'newvalue': ' ...
  $ qvm-remove -f dvm-b    [exit 0]
  widget state after removing the second template:
      dvm-b: in templates=False in targets=False
  [...]
```

</details>

Written with AI assistance (tests and analysis by Claude Opus 5.5, code audit by Gemini 4 Carbon, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2).
