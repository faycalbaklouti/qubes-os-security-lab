Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output, xdotool usage noise removed):

<details><summary>Before: merge base 9d1dc96 RPM</summary>

```
# source qube: python3 l2e_clip.py src 2560 1600   target qube: python3 l2e_clip.py dst
# dom0: xdotool windowactivate L2E-SRC; xdotool key ctrl+shift+c; xdotool windowactivate L2E-DST; xdotool key ctrl+shift+v

######## build gdmb9d1
-- install gdmb9d1
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gdmb9d1.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gdmb9d1.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gdmb9d1.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gdmb9d1.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gdmb9d1.fc41.x86_64
   sha256 /usr/bin/qubes-guid 2f1c12d9f3a0f13d  /usr/bin/pacat-simple-vchan f4675a78c9db8c83
   guid e2e-l2-ca pid 1146193
   guid e2e-l2-cb pid 1146209
-- 2560x1600 image (16,384,000 bytes RGBA, under the 32 MiB default max_clipboard_image_size)
   source: SRC image 2560x1600 rgb_sha=accfe16f1ccde617
   after Ctrl+Shift+C in e2e-l2-ca:
    -rw-rw---- 0 /var/run/qubes/qubes-clipboard.bin
    -rw-rw---- 16384000 /var/run/qubes/qubes-clipboard.bin.image
    -rw-rw-r-- 354 /var/run/qubes/qubes-clipboard.bin.metadata
    -rw-rw-r-- 9 /var/run/qubes/qubes-clipboard.bin.source
    -rw-rw-r-- 10 /var/run/qubes/qubes-clipboard.bin.xevent
    metadata: { "vmname":"e2e-l2-ca", "xevent_timestamp":178010213, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":16384000, "buffer_size":33554432, "data_type":1, "image_width":2560, "image_height":1600, "protocol_ve
   after Ctrl+Shift+V in e2e-l2-cb: guid of e2e-l2-cb (pid 1146209) alive: NO
   e2e-l2-cb clipboard log:
     DST clipboard now: TEXT None targets=
/root/e2e/L2/shots/190/190-gdmb9d1-2560x1600.png (1024, 768) colours 24659 black% 0.1
```

</details>

<details><summary>After: this branch (f1487285) RPM</summary>

```
######## build gd190
-- install gd190
   Updating / installing...
   installed: qubes-gui-daemon-4.4.0-1.gd190.fc41.x86_64
   installed: qubes-audio-daemon-4.4.0-1.gd190.fc41.x86_64
   installed: qubes-audio-dom0-4.4.0-1.gd190.fc41.x86_64
   installed: qubes-gui-dom0-4.4.0-1.gd190.fc41.x86_64
   installed: qubes-gui-daemon-selinux-4.4.0-1.gd190.fc41.x86_64
   sha256 /usr/bin/qubes-guid f28e3c16cdac1848  /usr/bin/pacat-simple-vchan 853714953b04b13c
   guid e2e-l2-ca pid 1147159
   guid e2e-l2-cb pid 1147175
-- 2560x1600 image (16,384,000 bytes RGBA, under the 32 MiB default max_clipboard_image_size)
   source: SRC image 2560x1600 rgb_sha=accfe16f1ccde617
   after Ctrl+Shift+C in e2e-l2-ca:
    -rw-rw---- 0 /var/run/qubes/qubes-clipboard.bin
    -rw-rw---- 16384000 /var/run/qubes/qubes-clipboard.bin.image
    -rw-rw-r-- 354 /var/run/qubes/qubes-clipboard.bin.metadata
    -rw-rw-r-- 9 /var/run/qubes/qubes-clipboard.bin.source
    -rw-rw-r-- 10 /var/run/qubes/qubes-clipboard.bin.xevent
    metadata: { "vmname":"e2e-l2-ca", "xevent_timestamp":178074947, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":16384000, "buffer_size":33554432, "data_type":1, "image_width":2560, "image_height":1600, "protocol_ve
   after Ctrl+Shift+V in e2e-l2-cb: guid of e2e-l2-cb (pid 1147175) alive: yes
   e2e-l2-cb clipboard log:
     DST clipboard now: TEXT None targets=
     DST clipboard now: IMAGE 2560x1600 targets=image/png
/root/e2e/L2/shots/190/190-gd190-2560x1600.png (1024, 768) colours 60736 black% 0.2
```

</details>

<details><summary>Regression: 400x300 image and text</summary>

```
######## regression with gd190: small image and text
   guid e2e-l2-ca pid 1150513
   guid e2e-l2-cb pid 1150563
-- 400x300 image
   source: SRC image 400x300 rgb_sha=91af0198c255fd56
   after Ctrl+Shift+C in e2e-l2-ca:
    -rw-rw---- 0 /var/run/qubes/qubes-clipboard.bin
    -rw-rw---- 480000 /var/run/qubes/qubes-clipboard.bin.image
    -rw-rw-r-- 350 /var/run/qubes/qubes-clipboard.bin.metadata
    -rw-rw-r-- 9 /var/run/qubes/qubes-clipboard.bin.source
    -rw-rw-r-- 10 /var/run/qubes/qubes-clipboard.bin.xevent
    metadata: { "vmname":"e2e-l2-ca", "xevent_timestamp":178132775, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":480000, "buffer_size":33554432, "data_type":1, "image_width":400, "image_height":300, "protocol_versio
   after Ctrl+Shift+V in e2e-l2-cb: guid of e2e-l2-cb (pid 1150563) alive: yes
   e2e-l2-cb clipboard log:
     DST clipboard now: TEXT None targets=
     DST clipboard now: IMAGE 400x300 targets=image/png
/root/e2e/L2/shots/190/190-gd190-regress-400x300.png (1024, 768) colours 55269 black% 0.2
-- text
   source: SRC text 'hello'
   after Ctrl+Shift+C in e2e-l2-ca:
    -rw-rw---- 5 /var/run/qubes/qubes-clipboard.bin
    -rw-rw---- 0 /var/run/qubes/qubes-clipboard.bin.image
    -rw-rw-r-- 338 /var/run/qubes/qubes-clipboard.bin.metadata
    -rw-rw-r-- 9 /var/run/qubes/qubes-clipboard.bin.source
    -rw-rw-r-- 10 /var/run/qubes/qubes-clipboard.bin.xevent
    metadata: { "vmname":"e2e-l2-ca", "xevent_timestamp":178158362, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":5, "buffer_size":64000, "data_type":0, "image_width":0, "image_height":0, "protocol_version_xside":655
   after Ctrl+Shift+V in e2e-l2-cb: guid of e2e-l2-cb (pid 1150563) alive: yes
   e2e-l2-cb clipboard log:
     DST clipboard now: IMAGE 400x300 targets=image/png
     DST clipboard now: TEXT 'hello' targets=STRING,UTF8_STRING
/root/e2e/L2/shots/190/190-gd190-regress-text.png (1024, 768) colours 3985 black% 0.2
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-gui-dom0: clean
   guid e2e-l2-ca pid 1152460
   guid e2e-l2-cb pid 1152481
shut down after the test: e2e-l2-ca e2e-l2-cb
```

</details>
