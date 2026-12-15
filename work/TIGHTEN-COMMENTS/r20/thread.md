# Thread https://github.com/QubesOS/qubes-issues/issues/10754 as read on 2026-12-14T15:51Z (GitHub API)

Issue "can't attach device to disposable based on newly created disposable template" by GammaSQ, open, created 2026-03-07T09:34:24Z, last update 2026-12-14T07:24:41Z. Labels: C: core, P: default, needs diagnosis, affects-4.3.

## Opening text by GammaSQ

### Qubes OS release

4.3



### Brief summary

newly created disposable templates don't show up in the device-manager-tray-icon as an option to attach device to disposable based on that tmpl.



### Steps to reproduce

create new qube, set it as disposable template in the settings, open device-tray-icon, hover any device, look at list of available disposable templates to start & attach device to



### Expected behavior

newly created disposable template appears there



### Actual behavior

dosen't



### Additional information


related: #10618 





## comment 4016285116 by rustybird, 2026-03-07T11:24:35Z

I can't reproduce this.

## comment 4016571228 by GammaSQ, 2026-03-07T14:00:50Z

Curios. I've checked the steps to reproduce and current state of my system, all seems as described: I can start dispVMs from my new disp-template, but they don't appear in the tray-icon.

My `qubes-desktop-linux-manager` in dom0 is Version 4.3.24, does yours differ by any chance? (`dnf info --installed qubes-desktop-linux-manager` in dom0)

## comment 4016612007 by rustybird, 2026-03-07T14:27:41Z

It's the same version here.

If you restart the widget with `systemctl --user restart qubes-widget@qui-devices` and then add another new disposable template, does it appear in the list?

## comment 4016629138 by rustybird, 2026-03-07T14:39:09Z

Or, before you restart the widget: Have you already tried just adding another new disposable template?

## comment 4016647962 by GammaSQ, 2026-03-07T14:52:02Z

After restarting, the original disp-template showed up.

I've tried creating some new disp-templates and had several problems:
 * They did not show up in the Application Finder (as dvms, starting the template would have been possible here, the original disp-template showed up immediately)
 * They usually did not show up in the device-manager. 
 * However, one did show up and, after deleting the disp-template is *still* showing up (selecting it just does nothing)
 * After this, newly created disps show up in device-manager as expected, but still don't disappear after deleting the disp-template.

I've tried several templates for the app-VM turned disp-template, including the original template (fedora-43-minimal).

Sorry, read the latest comment too late.

## comment 4016669457 by rustybird, 2026-03-07T15:06:52Z, edited 2026-03-07T15:08:52Z

That sounds like `qubesd` events (related to VM creation/deletion and properties being set) are sometimes lost. Is that plausible? @marmarek

Was there anything interesting logged for `journalctl -u qubesd` during your latest round of testing? @GammaSQ 

## comment 4016819602 by GammaSQ, 2026-03-07T16:12:23Z, edited 2026-03-07T16:12:56Z

sure:
<details><summary>end of journalctl -u qubesd</summary>
<pre>
Mar 07 15:48:45 dom0 qubesd[4128]: INFO: Updating appmenus for 'entrylefle' in 'dom0'
Mar 07 15:48:45 dom0 runuser[106075]: pam_unix(runuser:session): session opened for user pink(uid=1000) by (uid=0)
Mar 07 15:48:45 dom0 runuser[105877]: pam_unix(runuser:session): session closed for user pink
Mar 07 15:48:45 dom0 runuser[106075]: pam_unix(runuser:session): session closed for user pink
Mar 07 15:49:17 dom0 qubesd[4128]: INFO: Removing appmenus for 'entrylefle' in 'dom0'
Mar 07 15:49:17 dom0 runuser[106244]: pam_unix(runuser:session): session opened for user pink(uid=1000) by (uid=0)
Mar 07 15:49:18 dom0 runuser[106244]: pam_unix(runuser:session): session closed for user pink
Mar 07 15:49:18 dom0 qubesd[4128]: INFO: vm.entrylefle: Removing volume root: qubes_dom0/vm-entrylefle-root
Mar 07 15:49:18 dom0 qubesd[4128]: INFO: vm.entrylefle: Removing volume private: qubes_dom0/vm-entrylefle-private
Mar 07 15:49:18 dom0 qubesd[4128]: INFO: vm.entrylefle: Removing volume volatile: qubes_dom0/vm-entrylefle-volatile
Mar 07 15:49:18 dom0 qubesd[4128]: INFO: vm.entrylefle: Removing volume kernel: 6.12.64-1.fc41
Mar 07 15:49:34 dom0 qubesd[4128]: WARNING: qrexec: target 'insttest' does not exist, using @default instead
Mar 07 15:49:34 dom0 qubesd[4128]: WARNING: qrexec: target 'insttest' does not exist, using @default instead
Mar 07 15:49:34 dom0 qubesd[4128]: INFO: vm.insttest: Creating directory: /var/lib/qubes/appvms/insttest
Mar 07 15:49:35 dom0 qubesd[4128]: INFO: Updating appmenus for 'insttest' in 'dom0'
Mar 07 15:49:35 dom0 runuser[106581]: pam_unix(runuser:session): session opened for user pink(uid=1000) by (uid=0)
Mar 07 15:49:35 dom0 qubesd[4128]: INFO: Updating appmenus for 'insttest' in 'dom0'
Mar 07 15:49:35 dom0 runuser[106630]: pam_unix(runuser:session): session opened for user pink(uid=1000) by (uid=0)
Mar 07 15:49:35 dom0 runuser[106581]: pam_unix(runuser:session): session closed for user pink
Mar 07 15:49:36 dom0 qubesd[4128]: INFO: Updating appmenus for 'insttest' in 'dom0'
Mar 07 15:49:36 dom0 runuser[106844]: pam_unix(runuser:session): session opened for user pink(uid=1000) by (uid=0)
Mar 07 15:49:36 dom0 runuser[106630]: pam_unix(runuser:session): session closed for user pink
Mar 07 15:49:36 dom0 runuser[106844]: pam_unix(runuser:session): session closed for user pink
</pre>
</details> 

`insttest` and `entrylefle` were the names of the last test-VMs.

## comment 4019190977 by rustybird, 2026-03-08T14:51:33Z

I was "hoping" for `qubesd` exceptions or errors like that, but it doesn't look like it. No idea what's causing your problem, sorry.

## comment 7690929767 by faycalbaklouti (ours), 2026-12-14T07:24:41Z

Two of the symptoms in this report happen with qubes-desktop-linux-manager 4.3.24, the version reported above, and no longer with 4.3.26, which has been in the stable repository since July. A disposable template drops out of "Attach to new disposable qube" once it has been started and shut down (#10618), and a removed template stays in the list. Both were fixed by QubesOS/qubes-desktop-linux-manager#293, first released in 4.3.25.

| Step | 4.3.24-1 | 4.3.26-1 |
|---|---|---|
| Create a qube, tick "Disposable template" in its Qube Settings, OK | listed | listed |
| Start it once and shut it down | no longer listed | listed |
| Remove a disposable template | still listed | gone |

A new template that never shows up didn't happen on either version: in every run the widget received `property-set:template_for_dispvms` from qubesd and listed the template right away.

This ran twice with the official packages on a nested Qubes OS 4.3.2 system; a script created the qubes and opened the widget menu with real pointer input. The Application Finder symptom from the comments wasn't checked. Logs, scripts and more screenshots: [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f6adc3bc93887fbf534cd75bd009f12bdb7ac54/proofs/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md)

[[FOLD: The widget menu after the last two steps, 4.3.24 and 4.3.26 | 943 chars, 11 lines]]

[[FOLD: What the widget lists after each step, 4.3.24-1 | 2796 chars, 42 lines]]

[[FOLD: The same steps, 4.3.26-1 | 2797 chars, 42 lines]]

Written with AI assistance.

