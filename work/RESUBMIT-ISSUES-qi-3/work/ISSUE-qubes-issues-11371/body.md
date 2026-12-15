### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53-1)

### Brief summary

A new disposable keeps the tags for the default interface qube and audio qube, even when its disposable template uses other qubes for them, or none. The `guivm` and `audiovm` properties of the disposable follow the template, so only the tags are wrong. qrexec policy uses these tags to say which qubes an interface or audio qube may query. With the wrong tag, policy lets the default one query a disposable that it doesn't serve.

### Steps to reproduce

In dom0, on a system whose default interface qube and audio qube are dom0. Any template can take the place of `fedora-44-xfce`.

1. Create a disposable template without an interface or audio qube:

   ```sh
   qvm-create --class AppVM --template fedora-44-xfce --label red --property template_for_dispvms=True tags-dvm
   qvm-prefs tags-dvm guivm ''
   qvm-prefs tags-dvm audiovm ''
   ```

2. Create a named disposable from it:

   ```sh
   qvm-create --class DispVM --template tags-dvm --label red tags-disp
   ```

3. Print the two properties of the disposable and list its tags:

   ```sh
   qvm-prefs tags-disp guivm
   qvm-prefs tags-disp audiovm
   qvm-tags tags-disp list
   ```

### Expected behavior

The disposable should have no interface or audio tag, like its disposable template.

### Actual behavior

Both properties are empty, and the disposable has the interface tag and the audio tag for dom0:

```text
$ qvm-prefs tags-disp guivm
$ qvm-prefs tags-disp audiovm
$ qvm-tags tags-disp list
audiovm-dom0
created-by-dom0
guivm-dom0
```

### Additional information

When the disposable template uses another qube for both, the disposable gets the tags for dom0 in addition to the right ones (case 2 in the fold).

qubesd tags a new disposable for the default interface qube when it creates it ([`gui.py` at v4.3.53](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/ext/gui.py#L61-L65)), and `audio.py` does the same for the audio qube. It then copies the properties of the disposable template without the event that replaces these tags, and adds the tags of the template ([`dispvm.py`](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/dispvm.py#L393-L405)).

The policy that the `sys-audio` formula installs shows how these tags are used ([rules](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/sys-audio.sls#L52-L59)). I tested only named disposables, on a system whose defaults are dom0, and I made no qrexec call through one of these tags.

Proposed fix: QubesOS/qubes-core-admin#1014. Its run without the fix shows the same tags on an unnamed disposable.

[Test record](PROOF_URL). The fold is its run log. The last command counts the qubes left over: it prints 0, and `grep -c` then exits with status 1.

<details><summary>Run log: Qubes OS 4.3.2, qubes-core-dom0 4.3.53-1, two named disposables of one disposable template with different settings</summary>

```text
# 2026-12-14T20:23:28Z boot_id bc0c5942-3438-4f30-a797-90a308f0e0b7
$ cat /etc/qubes-release
Qubes release 4.3.2 (R4.3)
$ rpm -q qubes-core-dom0 qubes-core-admin-client
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
$ qubes-prefs default_guivm; qubes-prefs default_audiovm
dom0
dom0

# Case 1: disposable template without a GUI or audio qube
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property template_for_dispvms=True tags-dvm
$ qvm-prefs tags-dvm guivm ''
$ qvm-prefs tags-dvm audiovm ''
$ qvm-tags tags-dvm list
created-by-dom0
$ qvm-create --class DispVM --template tags-dvm --label red tags-disp
$ qvm-prefs tags-disp guivm
$ qvm-prefs tags-disp audiovm
$ qvm-tags tags-disp list
audiovm-dom0
created-by-dom0
guivm-dom0

# Case 2: disposable template whose GUI and audio qube is another qube
$ qvm-create --class AppVM --template fedora-44-xfce --label red tags-gui
$ qvm-prefs tags-dvm guivm tags-gui
$ qvm-prefs tags-dvm audiovm tags-gui
$ qvm-tags tags-dvm list
audiovm-tags-gui
created-by-dom0
guivm-tags-gui
$ qvm-create --class DispVM --template tags-dvm --label red tags-disp2
$ qvm-prefs tags-disp2 guivm
tags-gui
$ qvm-prefs tags-disp2 audiovm
tags-gui
$ qvm-tags tags-disp2 list
audiovm-dom0
audiovm-tags-gui
created-by-dom0
guivm-dom0
guivm-tags-gui

# Clean-up
$ qvm-remove -q -f tags-disp tags-disp2
$ qvm-remove -q -f tags-dvm
$ qvm-remove -q -f tags-gui
$ qvm-ls --raw-list | grep -c '^tags-'
0
[rc=1]
# 2026-12-14T20:23:44Z end
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title by Gemini 4 Neon.

Written with AI assistance.
