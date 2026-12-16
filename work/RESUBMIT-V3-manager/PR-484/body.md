"Copy to global clipboard" in Log Viewer leaves a previously copied qube image on the clipboard. The next paste into a qube delivers the image instead of the log text. Log Viewer writes only qubes-clipboard.bin and .source. qubes-guid reads the type from .metadata, which still describes the image. This requires qubes-gui-daemon and qubes-gui-agent from main (GUI protocol 1.9). The released 4.3 GUI packages support only text.

Log Viewer can copy up to 1 MiB. With QubesOS/qubes-gui-agent-linux#278, a qube's GUI agent exits on receiving more than 256000 bytes of text.

- Warn and refuse copies over 256000 UTF-8 bytes before taking the clipboard lock, as in QubesOS/qubes-desktop-linux-manager#361.
- Write .metadata for dom0 text in qubes-guid's format, empty the image file, and write .source last. Record an empty copy as cleared, as qubes-guid does. Use CLOCK_MONOTONIC in milliseconds to match Xorg event times so qubes-guid can order later copies and pastes.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with qubes-manager 4.3.25 rebuilt from release4.3 with the three commits (its clipboard.py is byte-identical to this branch; the package of main needs 4.4 packages), and qubes-gui-daemon and qubes-gui-agent built from main for the image clipboard. After a qube copied a 400x300 image, Log Viewer on 4.3.25-1 updated .bin and .source but left the image and its metadata. Another qube pasted the image. With the fix, .image was empty, the metadata described the 471-byte text copy, and the other qube pasted the log text. With the 4.3 GUI packages, Log Viewer's text pasted normally. With the image clipboard, a qube's text copy after it pasted normally, copies of 65000 and 256000 bytes succeeded, and a 300000-byte copy triggered the warning and left the clipboard files unchanged. Unit tests as .gitlab-ci.yml runs them: 427 passed, 1 skipped, pylint 10.00/10; with the change reverted, 4 of the 5 new tests fail. I didn't test the agent exit itself (#278 isn't merged) or the package of main on a live system.

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-manager__484-v3/README.md

Official 4.3.25-1, after the paste:

![Official 4.3.25-1: the destination shows IMAGE 400x300](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-manager__484-v3/shots/stock-paste.png)

With the change, after the paste:

![With the change: the destination shows the log text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-manager__484-v3/shots/patched-paste.png)

Window titles identify the source and destination qubes. The qrexec prompt in both screenshots belongs to another test on the same machine.

</details>

<details><summary>Decisive lines</summary>

Official 4.3.25-1, after Log Viewer's copy, then the paste:

```
bytes 471 source dom0
image size 480000
{ "vmname":"source-qube", ... "sent_size":480000, ... "data_type":1, "image_width":400, "image_height":300, ... }
DST clipboard now: IMAGE 400x300 targets=image/png
```

With the change, after Log Viewer's copy, then the paste:

```
bytes 471 source dom0
image size 0
{ "vmname":"dom0", ... "cleared":0, ... "sent_size":471, "buffer_size":256000, "data_type":0, ... }
DST clipboard now: TEXT 'l2e log line 1\nl2e log line 2\nl2e log line 3\nl2e log line 4\nl2e log line 5\nl2e l' targets=STRING,UTF8_STRING
```

Normal use with the change:

```
DST clipboard now: TEXT 'source-normal' targets=STRING,UTF8_STRING
bytes 256000 source dom0
300000 bytes refused; clipboard files unchanged
```

Unit tests with the change reverted:

```
FAILED qubesmanager/tests/test_clipboard.py::test_00_copy_after_image
FAILED qubesmanager/tests/test_clipboard.py::test_01_size_limit[256001-bytes]
FAILED qubesmanager/tests/test_clipboard.py::test_01_size_limit[256002-bytes-utf8]
FAILED qubesmanager/tests/test_clipboard.py::test_02_copy_empty
4 failed, 1 passed
```

</details>

Related: QubesOS/qubes-desktop-linux-manager#361, QubesOS/qubes-gui-agent-linux#278.

Written with AI assistance: AI models found the bug, wrote the fix, tests and text and tested it in CI and on a Qubes OS 4.3.2 machine, without manual checks.
