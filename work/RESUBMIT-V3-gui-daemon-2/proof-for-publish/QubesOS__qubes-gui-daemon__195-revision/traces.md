Full traces of the live runs (verbatim console output; the test qubes are called `source` and `target` here, the RPM build tags and branch names are shortened to `main`, `rev190` and `rev195` for this branch and `head195` for the earlier PR head, and xdotool noise is removed).

<details><summary>Before: dom0 install of the official 4.3.20 package and of a build of main (4d8c2519)</summary>

```
== 2026-12-15T15:08:56Z lock taken on dom0, boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.x86_64, KSM run=0
######## #195 before: official qubes-gui-daemon-selinux 4.3.20 reinstalled, so that its %post runs
   Updating / installing...
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   qubes-gui-daemon module in the SELinux store: 0
######## main (main): #190 before, #195 before
-- install main (main)
   Updating / installing...
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   qubes-gui-daemon-4.4.0-1.main.fc41.x86_64 qubes-audio-daemon-4.4.0-1.main.fc41.x86_64 qubes-audio-dom0-4.4.0-1.main.fc41.x86_64 qubes-gui-dom0-4.4.0-1.main.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.main.fc41.x86_64 
   /usr/bin/qubes-guid sha256 8c84f12163df6ab4
   qubes-gui-daemon module in the SELinux store: 0
   qubes-guid of source: pid 1188957, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
   qubes-guid of target: pid 1189117, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
```

</details>

<details><summary>After: dom0 install of a build of this branch, then a text paste with it</summary>

```
== 2026-12-15T16:15:35Z lock taken on dom0, boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.x86_64, KSM run=0
######## revision of #195 (rev195): #195 after
-- install rev195 (revision of #195)
   Updating / installing...
   qubes-gui-daemon-4.4.0-1.rev195.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rev195.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rev195.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rev195.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rev195.fc41.x86_64 
   /usr/bin/qubes-guid sha256 89a19282d71aa958
   qubes-gui-daemon module in the SELinux store: 1
   qubes-guid of source: pid 1256031, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
   qubes-guid of target: pid 1256603, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
-- regression: text paste with this build
   source: SRC text 'hello-from-the-source-qube'
   test windows on dom0's screen:
     0x03600190 L2E-SRC
     0x03e00191 L2E-DST
   window L2E-SRC (56623504) active: 56623504
   after Ctrl+Shift+C in source (dom0 clipboard written):
     -rw-rw---- 26 16:32:06 /var/run/qubes/qubes-clipboard.bin
     -rw-rw---- 0 15:57:09 /var/run/qubes/qubes-clipboard.bin.image
     -rw-rw-r-- 339 16:32:06 /var/run/qubes/qubes-clipboard.bin.metadata
     -rw-rw-r-- 9 16:32:06 /var/run/qubes/qubes-clipboard.bin.source
     -rw-rw-r-- 10 16:32:06 /var/run/qubes/qubes-clipboard.bin.xevent
     metadata: { "vmname":"source", "xevent_timestamp":279012583, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":26, "buffer_size":64000, "data_type":0, "image_width":0, "image_height":0, "protocol_version_xside":65545, "protocol_version_vmside"
   window L2E-DST (65012113) active: 65012113
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1256603) running: yes
   test windows on dom0's screen:
     0x03600190 L2E-SRC
     0x03e00191 L2E-DST
   last lines of /var/log/qubes/guid.target.log:
     Icon size: 128x128
   what the test program in target sees on its clipboard:
     DST clipboard now: TEXT None targets=
     DST clipboard now: TEXT 'hello-from-the-source-qube' targets=
-- module removed at its install priority, so that the next install starts from the same store
   libsemanage.semanage_direct_remove_key: Removing last qubes-gui-daemon module (no other qubes-gui-daemon module exists at another priority).
   qubes-gui-daemon module in the SELinux store: 0
```

</details>

<details><summary>Reverted: module removed, then main installed again; official packages restored</summary>

```
######## main again (main): #195 reverted
-- install main (main again for #195)
   Updating / installing...
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   qubes-gui-daemon-4.4.0-1.main.fc41.x86_64 qubes-audio-daemon-4.4.0-1.main.fc41.x86_64 qubes-audio-dom0-4.4.0-1.main.fc41.x86_64 qubes-gui-dom0-4.4.0-1.main.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.main.fc41.x86_64 
   /usr/bin/qubes-guid sha256 8c84f12163df6ab4
   qubes-gui-daemon module in the SELinux store: 0
######## restore
-- install the official 4.3.20 RPMs
   Updating / installing...
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   qubes-gui-daemon module in the SELinux store: 0
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-audio-dom0: clean
   rpm -V qubes-gui-dom0: clean
   rpm -V qubes-gui-daemon-selinux: clean
run-DONE
```

</details>

<details><summary>Policy built from main, the old PR head (987b810b) and this branch, loaded into a Fedora 41 policy store with and without qubes-misc</summary>

```
== 2026-12-15T14:18:07Z policy check for qubes-gui-daemon#195 in Fedora release 41 (Forty One), selinux-policy-targeted-41.47-1.fc41.noarch selinux-policy-devel-41.47-1.fc41.noarch policycoreutils-3.7-8.fc41.x86_64 
setools: setools-console-4.5.1-6.fc41.x86_64
-- main 4d8c251: module.cil ed45d94d9adebec7, 23 lines
-- head195 987b810: module.cil 153b6ebf89a64b6f, 25 lines
-- rev195 0f9fd4c: module.cil 153b6ebf89a64b6f, 25 lines
-- CIL diff PR head (head195) vs revision (rev195):
   identical
-- CIL diff main vs revision (rev195):
5d4
< (typeattributeset cil_gen_require qubes_var_run_t)
8,12d6
< (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
< (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
< (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
< (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
< (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
16,20c10,22
< (typetransition xserver_t qubes_var_run_t file "shm.id.4" qubes_gui_shmid_t)
< (typetransition xserver_t qubes_var_run_t file "shm.id.3" qubes_gui_shmid_t)
< (typetransition xserver_t qubes_var_run_t file "shm.id.2" qubes_gui_shmid_t)
< (typetransition xserver_t qubes_var_run_t file "shm.id.1" qubes_gui_shmid_t)
< (typetransition xserver_t qubes_var_run_t file "shm.id.0" qubes_gui_shmid_t)
---
> (optional qubes_gui_daemon_optional_2
>     (typeattributeset cil_gen_require qubes_var_run_t)
>     (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
>     (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
>     (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
>     (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
>     (allow xserver_t qubes_var_run_t (dir (ioctl read write getattr lock open add_name remove_name search)))
>     (typetransition xserver_t qubes_var_run_t file "shm.id.4" qubes_gui_shmid_t)
>     (typetransition xserver_t qubes_var_run_t file "shm.id.3" qubes_gui_shmid_t)
>     (typetransition xserver_t qubes_var_run_t file "shm.id.2" qubes_gui_shmid_t)
>     (typetransition xserver_t qubes_var_run_t file "shm.id.1" qubes_gui_shmid_t)
>     (typetransition xserver_t qubes_var_run_t file "shm.id.0" qubes_gui_shmid_t)
> )
== store without qubes-misc (as in dom0)
-- semodule -i main: exit 1 | Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5 Failed to resolve AST semodule:  Failed! 
   module in store: no
-- semodule -i head195: exit 0 | libsemanage.semanage_rename: WARNING: rename(/var/lib/selinux/targeted/active, /var/lib/selinux/targeted/previous) failed: Invalid cross-device link, fall back to non-atomic semanage_copy_dir_flags() 
   module in store: yes
-- semodule -i rev195: exit 0 
   module in store: yes
== store with qubes-misc (as in a qube or GUI domain)
-- qubes-misc installed
-- semodule -i main: exit 0 
   module in store: 1, xserver_t -> qubes_gui_shmid_t type transitions in qubes_var_run_t: 5
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.0;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.1;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.2;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.3;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.4;
-- semodule -i head195: exit 0 
   module in store: 1, xserver_t -> qubes_gui_shmid_t type transitions in qubes_var_run_t: 5
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.0;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.1;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.2;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.3;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.4;
-- semodule -i rev195: exit 0 
   module in store: 1, xserver_t -> qubes_gui_shmid_t type transitions in qubes_var_run_t: 5
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.0;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.1;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.2;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.3;
     type_transition xserver_t qubes_var_run_t:file qubes_gui_shmid_t shm.id.4;
-- binary policy with qubes-misc: main vs revision: identical; PR head vs revision: identical
```

</details>
