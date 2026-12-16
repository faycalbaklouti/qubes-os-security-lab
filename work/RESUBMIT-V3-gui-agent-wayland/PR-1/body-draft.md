When a Wayland app's write to the clipboard pipe pauses just after the compositor has grown its buffer, Ctrl+Shift+C can fail in two ways. It can put bytes the app never wrote into the Qubes clipboard. It can also abort the compositor, which closes all of the qube's windows.

wl_array_add() grows the array and also adds the new space to its size. If read() then fails with EAGAIN, the handler returns with that space counted as data, and the next call appends after it. The unwritten bytes then go to the GUI daemon as part of the clipboard. If the inflated size is over MAX_CLIPBOARD_MESSAGE_SIZE, the assertion at the next call aborts the compositor.

This change sets the size back after growing the array, so it only counts what read() returned.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in a Fedora 44 qube. I stopped its X11 agent, ran the compositor from a meson build in its place with --xwayland=false, and used a small LD_PRELOAD shim to make a GTK 3 app pause its clipboard write for 500 ms at the moment the buffer filled. Without the change, a 20,000-byte copy reached dom0 as 20,767 bytes, 650 of them NUL, and a pause at 32,756 bytes aborted the compositor. With the change, both copies matched the source text byte for byte, and normal 30,000- and 60,000-byte copies were identical on every build. I did not test XWayland apps. The full log, scripts and screenshots are on the proof page: PROOF_URL

</details>

<details><summary>Decisive lines from the log</summary>

```
######## compositor wlbase, text of 20000 bytes, writer pauses 500 ms after 500 bytes
   dom0 Qubes clipboard after Ctrl+Shift+C: source=<qube> size=20767 sha256=e356178079fd054c14cab2c63ed87288b7554f28f318cce3318e06b38c379f26
   NUL bytes: 650; cmp with the text generated in the qube: expected /var/run/qubes/qubes-clipboard.bin differ: byte 501, line 15
######## compositor wlfix, text of 20000 bytes, writer pauses 500 ms after 500 bytes
   dom0 Qubes clipboard after Ctrl+Shift+C: source=<qube> size=20000 sha256=4f8568058734ca460d7b3a5f75075f0713af6480d6d5fe7138d0a9b887a9e029
   NUL bytes: 0; cmp with the text generated in the qube: 
######## compositor wlbase, text of 40000 bytes, writer pauses 500 ms after 32756 bytes
   dom0 Qubes clipboard after Ctrl+Shift+C: source= size=0 sha256=e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855
   compositor alive: 0; compositor log tail:
     rv3-comp-wlbase-40000.service: Main process exited, code=dumped, status=6/ABRT
######## compositor wlfix, text of 40000 bytes, writer pauses 500 ms after 32756 bytes
   dom0 Qubes clipboard after Ctrl+Shift+C: source=<qube> size=40000 sha256=45baf52d0c56845763edf00dab543e3b32951ed6c5a0ab0320121b991a633377
   NUL bytes: 0; cmp with the text generated in the qube: 
   compositor alive: 1; compositor log tail:
```

An empty cmp result means the files are identical.

</details>

Fixes QubesOS/qubes-issues#11388
