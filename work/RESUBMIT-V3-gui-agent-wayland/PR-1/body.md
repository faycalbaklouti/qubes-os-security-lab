When a Wayland app's write to the clipboard pipe pauses just after the compositor has grown its buffer, Ctrl+Shift+C can put bytes the app never wrote into the Qubes clipboard or abort the compositor, closing all the qube's windows.

`wl_array_add()` counts the newly allocated space in the array's size. On `EAGAIN` from `read()`, the handler returns with that space counted as data. The next call appends after it. The GUI daemon receives the unwritten bytes as clipboard data. If the inflated size is over `MAX_CLIPBOARD_MESSAGE_SIZE`, the assertion at the next call aborts the compositor.

After growing the array, restore the size to the number of bytes read so far.

<details><summary><strong>Testing and verification</strong></summary>

Tested on bare-metal Qubes OS 4.3.2 in a Fedora 44 qube, with a Meson-built compositor replacing the stopped X11 agent (`--xwayland=false`). An `LD_PRELOAD` shim paused a GTK 3 app's clipboard write for 500 ms when the buffer filled. On the base and with the change reverted, a 20,000-byte copy reached dom0 as 20,767 bytes, 650 of them NUL, and a pause at 32,756 bytes aborted the compositor. Both copies matched the source byte for byte with the fix. Normal 30,000- and 60,000-byte copies matched on every build. XWayland apps were not tested. Full log, scripts and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-gui-agent-wayland__1-rev2/README.md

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

No `cmp` output means identical files.

</details>

Fixes QubesOS/qubes-issues#11388

Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the tests on bare-metal Qubes OS, with no step done by hand.
