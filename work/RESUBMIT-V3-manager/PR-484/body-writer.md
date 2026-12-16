After a qube copies an image to the global clipboard, "Copy to global clipboard" in Log Viewer doesn't replace it: the next paste into a qube delivers the old image instead of the log text. copy_text_to_qubes_clipboard() writes only qubes-clipboard.bin and .source, and qubes-guid reads the type of the clipboard contents from qubes-clipboard.bin.metadata, which still describes the image. This needs the image clipboard, so qubes-gui-daemon and qubes-gui-agent from main (GUI protocol 1.9); the released 4.3 GUI packages copy only text, so stock 4.3 doesn't show it.

Log Viewer can also copy up to 1 MiB of log, and with QubesOS/qubes-gui-agent-linux#278 a qube's GUI agent exits when it receives more than 256000 bytes of text.

Three commits, tests in their own:

- Refuse text longer than 256000 bytes in UTF-8 with a warning, before taking the clipboard lock, as QubesOS/qubes-desktop-linux-manager#361 does for qui-clipboard's copy from dom0.
- Write .metadata for the text copied in dom0, in the layout qubes-guid writes (as qui-clipboard's own dom0 copy does), empty the image file, and write .source last. An empty copy is recorded as cleared, as qubes-guid records an empty copy from a qube. The timestamp is CLOCK_MONOTONIC in milliseconds, the clock of Xorg's event times, so qubes-guid can order it against later copies and pastes.
- Tests.

The record is one module constant; no ctypes and no new helper.

Related: QubesOS/qubes-desktop-linux-manager#361, QubesOS/qubes-gui-agent-linux#278.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with qubes-manager 4.3.25 rebuilt from release4.3 with the three commits (its clipboard.py is byte-identical to this branch; the package of main needs 4.4 packages), and qubes-gui-daemon and qubes-gui-agent built from main for the image clipboard. With the official 4.3.25-1 package, after a qube copied a 400x300 image, Log Viewer's copy wrote .bin and .source but left .image and the image's metadata, and the paste into another qube delivered the image; with the change the same steps leave .image at 0 bytes and the metadata of the 471-byte text copy, and the paste delivers the log text. With the 4.3 GUI packages, a Log Viewer copy pastes the text, a qube's text copy after it pastes normally, copies of 65000 and 256000 bytes go through, and 300000 bytes are refused with the warning and the clipboard files unchanged. Unit tests as .gitlab-ci.yml runs them: 427 passed, 1 skipped, pylint 10.00/10; with the change reverted, 4 of the 5 new tests fail. I didn't test the agent exit itself (#278 isn't merged) or the package of main on a live system.

Full logs: PROOF_URL

Official 4.3.25-1, after the paste:

![Official 4.3.25-1: the destination shows IMAGE 400x300](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__484-v3/shots/stock-paste.png)

With the change, after the paste:

![With the change: the destination shows the log text](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__484-v3/shots/patched-paste.png)

The window titles are the lab's source and destination qubes. The qrexec prompt in the middle of both screenshots belongs to another test on the same machine.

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
