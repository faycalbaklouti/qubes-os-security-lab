Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `tclip.sh 365`):

<details><summary>Before: official 4.3.26-1 RPM</summary>

```
# e2e-l2-ca: python3 l2e_clip.py src 400 300; xdotool key ctrl+shift+c
# dom0: press the copy button (Tab/space until qubes-clipboard.bin.source changes)
# e2e-l2-cb: python3 l2e_clip.py dst; xdotool key ctrl+shift+v

######## stock
OK   qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
   1) image copied from e2e-l2-ca (Ctrl+Shift+C):
     .source=e2e-l2-ca .bin=0B .image=480000B metadata: { "vmname":"e2e-l2-ca", "xevent_timestamp":181027201, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":480000, "buffer_size":33554432, "data_type":1, "imag
   tool window: Qubes OS Global Config
/root/e2e/L2/shots/365/365-stock-tool.png (1024, 768) colours 6659 black% 1.0
   the copy button was pressed (focus step 1)
/root/e2e/L2/shots/365/365-stock-after-dom0-copy.png (1024, 768) colours 7220 black% 0.8
   after the dom0 copy:
     .source=dom0 .bin=323B .image=480000B metadata: { "vmname":"e2e-l2-ca", "xevent_timestamp":181027201, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":480000, "buffer_size":33554432, "data_type":1, "imag
     text in .bin: Brand: GIGABYTE|Model: MX33-BS1-V1||CPU: Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz|Chipset: Intel Corporation Device [8086:
   3) pasted into e2e-l2-cb (Ctrl+Shift+V); what e2e-l2-cb received:
     DST clipboard now: TEXT None targets=
     DST clipboard now: IMAGE 400x300 targets=image/png
/root/e2e/L2/shots/365/365-stock-paste-result.png (1024, 768) colours 65307 black% 0.0
```

</details>

<details><summary>After: v4.3.26 + this commit, and restore</summary>

```
######## bpdlm365
OK   qubes-desktop-linux-manager-4.3.26-1.bpdlm365.fc41.noarch
   1) image copied from e2e-l2-ca (Ctrl+Shift+C):
     .source=e2e-l2-ca .bin=0B .image=480000B metadata: { "vmname":"e2e-l2-ca", "xevent_timestamp":181078496, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":480000, "buffer_size":33554432, "data_type":1, "imag
   tool window: Qubes OS Global Config
/root/e2e/L2/shots/365/365-bpdlm365-tool.png (1024, 768) colours 6659 black% 1.0
   the copy button was pressed (focus step 1)
/root/e2e/L2/shots/365/365-bpdlm365-after-dom0-copy.png (1024, 768) colours 7220 black% 0.8
   after the dom0 copy:
     .source=dom0 .bin=323B .image=0B metadata: { "vmname":"dom0", "xevent_timestamp":181098144, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":323, "buffer_size":256000, "data_type":0, "image_width":0
     text in .bin: Brand: GIGABYTE|Model: MX33-BS1-V1||CPU: Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz|Chipset: Intel Corporation Device [8086:
   3) pasted into e2e-l2-cb (Ctrl+Shift+V); what e2e-l2-cb received:
     DST clipboard now: IMAGE 400x300 targets=image/png
     DST clipboard now: TEXT 'Brand: GIGABYTE\nModel: MX33-BS1-V1\n\nCPU: Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz\n' targets=STRING,UTF8_STRING
/root/e2e/L2/shots/365/365-bpdlm365-paste-result.png (1024, 768) colours 46914 black% 0.0

######## restore
OK   qubes-desktop-linux-manager-4.3.26-1.fc41.noarch
   rpm -V clean
-- restore stock packages
   OK   qubes-audio-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-audio-dom0-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-4.3.20-1.fc41.x86_64
   OK   qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64
   OK   qubes-gui-dom0-4.3.20-1.fc41.x86_64
   rpm -V qubes-gui-daemon: clean
   rpm -V qubes-audio-daemon: clean
   rpm -V qubes-gui-dom0: clean
shut down after the test: e2e-l2-ca e2e-l2-cb
```

</details>
