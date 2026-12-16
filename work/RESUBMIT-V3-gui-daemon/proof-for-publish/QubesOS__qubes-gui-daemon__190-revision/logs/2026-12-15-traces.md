Full traces of the live runs (verbatim console output; the test qubes are called `source` and `target` here, the RPM build tags and branch names are shortened to `main`, `rev190` and `rev195` for this branch and `head195` for the earlier PR head, and xdotool noise is removed).

<details><summary>Before: dom0 packages built from main (4d8c2519)</summary>

```
== 2026-12-15T15:08:56Z lock taken on dom0, boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.x86_64, KSM run=0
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
-- 2560x1600 image (16,384,000 bytes of RGBA)
   source: SRC image 2560x1600 rgb_sha=accfe16f1ccde617
   test windows on dom0's screen:
     0x03600190 L2E-SRC
     0x03e00191 L2E-DST
   window L2E-SRC (56623504) active: 56623504
   after Ctrl+Shift+C in source (dom0 clipboard written):
     -rw-rw---- 0 14:53:37 /var/run/qubes/qubes-clipboard.bin
     -rw-rw---- 16384000 15:13:42 /var/run/qubes/qubes-clipboard.bin.image
     -rw-rw-r-- 354 15:13:42 /var/run/qubes/qubes-clipboard.bin.metadata
     -rw-rw-r-- 9 15:13:42 /var/run/qubes/qubes-clipboard.bin.source
     -rw-rw-r-- 10 15:13:42 /var/run/qubes/qubes-clipboard.bin.xevent
     metadata: { "vmname":"source", "xevent_timestamp":274295612, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":16384000, "buffer_size":33554432, "data_type":1, "image_width":2560, "image_height":1600, "protocol_version_xside":65545, "protocol_
   window L2E-DST (65012113) active: 65012113
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1189117) running: NO
   test windows on dom0's screen:
     0x03600190 L2E-SRC
   last lines of /var/log/qubes/guid.target.log:
     Icon size: 128x128
     double_buffer_append: req_size=16384000
     sh: line 1: /usr/bin/xmessage: No such file or directory
   what the test program in target sees on its clipboard:
     DST clipboard now: TEXT None targets=
```

</details>

<details><summary>After: dom0 packages built from this branch (87e1d5c1)</summary>

```
== 2026-12-15T15:08:56Z lock taken on dom0, boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.x86_64, KSM run=0
######## revision of #190 (rev190)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   source: SRC image 2560x1600 rgb_sha=accfe16f1ccde617
   test windows on dom0's screen:
     0x03600190 L2E-SRC
     0x03e00192 L2E-DST
   window L2E-SRC (56623504) active: 56623504
   after Ctrl+Shift+C in source (dom0 clipboard written):
     -rw-rw---- 0 14:53:37 /var/run/qubes/qubes-clipboard.bin
     -rw-rw---- 16384000 15:17:21 /var/run/qubes/qubes-clipboard.bin.image
     -rw-rw-r-- 354 15:17:21 /var/run/qubes/qubes-clipboard.bin.metadata
     -rw-rw-r-- 9 15:17:21 /var/run/qubes/qubes-clipboard.bin.source
     -rw-rw-r-- 10 15:17:21 /var/run/qubes/qubes-clipboard.bin.xevent
     metadata: { "vmname":"source", "xevent_timestamp":274521191, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":16384000, "buffer_size":33554432, "data_type":1, "image_width":2560, "image_height":1600, "protocol_version_xside":65545, "protocol_
   window L2E-DST (65012114) active: 65012114
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1194638) running: yes
   test windows on dom0's screen:
     0x03600190 L2E-SRC
     0x03e00192 L2E-DST
   last lines of /var/log/qubes/guid.target.log:
     Icon size: 128x128
   what the test program in target sees on its clipboard:
     DST clipboard now: TEXT None targets=
     DST clipboard now: IMAGE 2560x1600 targets=image/png
-- regression: text
   source: SRC text 'hello-from-the-source-qube'
   test windows on dom0's screen:
     0x036001b8 L2E-SRC
     0x03e001a7 L2E-DST
   window L2E-SRC (56623544) active: 56623544
   after Ctrl+Shift+C in source (dom0 clipboard written):
     -rw-rw---- 26 15:18:22 /var/run/qubes/qubes-clipboard.bin
     -rw-rw---- 0 15:18:09 /var/run/qubes/qubes-clipboard.bin.image
     -rw-rw-r-- 339 15:18:22 /var/run/qubes/qubes-clipboard.bin.metadata
     -rw-rw-r-- 9 15:18:22 /var/run/qubes/qubes-clipboard.bin.source
     -rw-rw-r-- 10 15:18:22 /var/run/qubes/qubes-clipboard.bin.xevent
     metadata: { "vmname":"source", "xevent_timestamp":274590202, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":26, "buffer_size":64000, "data_type":0, "image_width":0, "image_height":0, "protocol_version_xside":65545, "protocol_version_vmside"
   window L2E-DST (65012135) active: 65012135
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1194638) running: yes
   test windows on dom0's screen:
     0x036001b8 L2E-SRC
     0x03e001a7 L2E-DST
   last lines of /var/log/qubes/guid.target.log:
     Icon size: 128x128
   what the test program in target sees on its clipboard:
     DST clipboard now: IMAGE 400x300 targets=image/png
     DST clipboard now: TEXT 'hello-from-the-source-qube' targets=STRING,UTF8_STRING

== 2026-12-15T15:45:40Z lock taken on dom0, boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.x86_64, KSM run=0
######## revision of #190 (rev190), follow-up
-- install rev190 (revision of #190, follow-up)
   Updating / installing...
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   qubes-gui-daemon-4.4.0-1.rev190.fc41.x86_64 qubes-audio-daemon-4.4.0-1.rev190.fc41.x86_64 qubes-audio-dom0-4.4.0-1.rev190.fc41.x86_64 qubes-gui-dom0-4.4.0-1.rev190.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.rev190.fc41.x86_64 
   /usr/bin/qubes-guid sha256 5bde148c7bb52326
   qubes-gui-daemon module in the SELinux store: 0
   qubes-guid of source: pid 1229852, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
   qubes-guid of target: pid 1230114, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
-- 3840x2160 image (33,177,600 bytes of RGBA, under the default 32 MiB limit)
   source: SRC image 3840x2160 rgb_sha=80d583c1000f7332
   test windows on dom0's screen:
     0x03e00192 L2E-DST
     0x03600190 L2E-SRC
   window L2E-SRC (56623504) active: 56623504
   after Ctrl+Shift+C in source (dom0 clipboard written):
     -rw-rw---- 0 15:18:23 /var/run/qubes/qubes-clipboard.bin
     -rw-rw---- 33177600 15:49:35 /var/run/qubes/qubes-clipboard.bin.image
     -rw-rw-r-- 354 15:49:35 /var/run/qubes/qubes-clipboard.bin.metadata
     -rw-rw-r-- 9 15:49:35 /var/run/qubes/qubes-clipboard.bin.source
     -rw-rw-r-- 10 15:49:35 /var/run/qubes/qubes-clipboard.bin.xevent
     metadata: { "vmname":"source", "xevent_timestamp":276430312, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":33177600, "buffer_size":33554432, "data_type":1, "image_width":3840, "image_height":2160, "protocol_version_xside":65545, "protocol_
   window L2E-DST (65012114) active: 65012114
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1230114) running: yes
   test windows on dom0's screen:
     0x03e00192 L2E-DST
     0x03600190 L2E-SRC
   last lines of /var/log/qubes/guid.target.log:
     Icon size: 128x128
   what the test program in target sees on its clipboard:
     DST clipboard now: TEXT None targets=
     DST clipboard now: IMAGE 3840x2160 targets=image/png
   qubes-guid of source: pid 1234418, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
   qubes-guid of target: pid 1234627, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
-- regression: 400x300 image
   source: SRC image 400x300 rgb_sha=91af0198c255fd56
   test windows on dom0's screen:
     0x03e00192 L2E-DST
     0x03600190 L2E-SRC
   window L2E-SRC (56623504) active: 56623504
   after Ctrl+Shift+C in source (dom0 clipboard written):
     -rw-rw---- 0 15:18:23 /var/run/qubes/qubes-clipboard.bin
     -rw-rw---- 480000 15:53:18 /var/run/qubes/qubes-clipboard.bin.image
     -rw-rw-r-- 350 15:53:18 /var/run/qubes/qubes-clipboard.bin.metadata
     -rw-rw-r-- 9 15:53:18 /var/run/qubes/qubes-clipboard.bin.source
     -rw-rw-r-- 10 15:53:18 /var/run/qubes/qubes-clipboard.bin.xevent
     metadata: { "vmname":"source", "xevent_timestamp":276686431, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":480000, "buffer_size":33554432, "data_type":1, "image_width":400, "image_height":300, "protocol_version_xside":65545, "protocol_vers
   window L2E-DST (65012114) active: 65012114
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1234627) running: yes
   test windows on dom0's screen:
     0x03e00192 L2E-DST
     0x03600190 L2E-SRC
   last lines of /var/log/qubes/guid.target.log:
     Icon size: 128x128
   what the test program in target sees on its clipboard:
     DST clipboard now: TEXT None targets=
     DST clipboard now: IMAGE 400x300 targets=image/png
-- 2560x1600 image again (16,384,000 bytes of RGBA)
   source: SRC image 2560x1600 rgb_sha=accfe16f1ccde617
   test windows on dom0's screen:
     0x03e0019a L2E-DST
     0x03600197 L2E-SRC
   window L2E-SRC (56623511) active: 56623511
   after Ctrl+Shift+C in source (dom0 clipboard written):
     -rw-rw---- 0 15:18:23 /var/run/qubes/qubes-clipboard.bin
     -rw-rw---- 16384000 15:53:36 /var/run/qubes/qubes-clipboard.bin.image
     -rw-rw-r-- 354 15:53:36 /var/run/qubes/qubes-clipboard.bin.metadata
     -rw-rw-r-- 9 15:53:36 /var/run/qubes/qubes-clipboard.bin.source
     -rw-rw-r-- 10 15:53:36 /var/run/qubes/qubes-clipboard.bin.xevent
     metadata: { "vmname":"source", "xevent_timestamp":276699605, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":16384000, "buffer_size":33554432, "data_type":1, "image_width":2560, "image_height":1600, "protocol_version_xside":65545, "protocol_
   window L2E-DST (65012122) active: 65012122
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1234627) running: yes
   test windows on dom0's screen:
     0x03e0019a L2E-DST
     0x03600197 L2E-SRC
   last lines of /var/log/qubes/guid.target.log:
     Icon size: 128x128
   what the test program in target sees on its clipboard:
     DST clipboard now: IMAGE 400x300 targets=image/png
     DST clipboard now: IMAGE 2560x1600 targets=image/png
```

</details>

<details><summary>Reverted: dom0 packages built from main again</summary>

```
== 2026-12-15T15:45:40Z lock taken on dom0, boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, Qubes release 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.x86_64, KSM run=0
######## main again (main): #190 reverted
-- install main (main again)
   Updating / installing...
   Failed to resolve typeattributeset statement at /var/lib/selinux/targeted/tmp/modules/200/qubes-gui-daemon/cil:5
   Failed to resolve AST
   semodule:  Failed!
   qubes-gui-daemon-4.4.0-1.main.fc41.x86_64 qubes-audio-daemon-4.4.0-1.main.fc41.x86_64 qubes-audio-dom0-4.4.0-1.main.fc41.x86_64 qubes-gui-dom0-4.4.0-1.main.fc41.x86_64 qubes-gui-daemon-selinux-4.4.0-1.main.fc41.x86_64 
   /usr/bin/qubes-guid sha256 8c84f12163df6ab4
   qubes-gui-daemon module in the SELinux store: 0
   qubes-guid of source: pid 1238832, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
   qubes-guid of target: pid 1238986, qubes-gui-agent-4.4.2-1.gamain.fc44.x86_64
-- 2560x1600 image (16,384,000 bytes of RGBA)
   source: SRC image 2560x1600 rgb_sha=accfe16f1ccde617
   test windows on dom0's screen:
     0x03e00192 L2E-DST
     0x03600190 L2E-SRC
   window L2E-SRC (56623504) active: 56623504
   after Ctrl+Shift+C in source (dom0 clipboard written):
     -rw-rw---- 0 15:18:23 /var/run/qubes/qubes-clipboard.bin
     -rw-rw---- 16384000 15:57:09 /var/run/qubes/qubes-clipboard.bin.image
     -rw-rw-r-- 354 15:57:09 /var/run/qubes/qubes-clipboard.bin.metadata
     -rw-rw-r-- 9 15:57:09 /var/run/qubes/qubes-clipboard.bin.source
     -rw-rw-r-- 10 15:57:09 /var/run/qubes/qubes-clipboard.bin.xevent
     metadata: { "vmname":"source", "xevent_timestamp":276910333, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":16384000, "buffer_size":33554432, "data_type":1, "image_width":2560, "image_height":1600, "protocol_version_xside":65545, "protocol_
   window L2E-DST (65012114) active: 65012114
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1238986) running: NO
   test windows on dom0's screen:
     0x03600190 L2E-SRC
   last lines of /var/log/qubes/guid.target.log:
     Icon size: 128x128
     double_buffer_append: req_size=16384000
     sh: line 1: /usr/bin/xmessage: No such file or directory
   what the test program in target sees on its clipboard:
     DST clipboard now: TEXT None targets=
```

</details>
